// Layer engine: runs one conv3x3+ReLU+maxpool2 layer, or the final FC layer, on 8 MAC lanes.
//
// Conv loop order (ARCHITECTURE.md): og > py > px > sub(2x2) > ic > ky > kx
//   BIAS : load 8 biases of the output-channel group (sequential ROM reads)
//   PIX  : acc <= bias
//   MAC  : one (ic,ky,kx) per cycle -> fmap addr + weight word issued, data used next cycle
//   TAIL : last product accumulates
//   REQ  : 8 accs through the shared requant unit, running 2x2 max per lane
//   WR   : after sub==3 write the 8 pooled bytes to the destination buffer
// FC: acc[0..3] <= bias, 256 MAC cycles over the source buffer, logits <= acc[0..3].
//
// Feature maps are CHW with power-of-two sizes, so every address is shifts and ORs.
module conv_engine #(
    parameter ACC_W = 25
) (
    input  wire              clk,
    input  wire              rst,
    input  wire              start,
    // layer configuration (stable while busy)
    input  wire              cfg_fc,      // 1 = FC layer
    input  wire [4:0]        cfg_c,       // input channels (1, 8, 16)
    input  wire [1:0]        cfg_og,      // output-channel groups of 8 (1, 2)
    input  wire [2:0]        cfg_log2h,   // log2 of input width (5, 4, 3)
    input  wire [9:0]        cfg_wbase,   // weight ROM base word
    input  wire [5:0]        cfg_bbase,   // bias ROM base
    input  wire [15:0]       cfg_m,       // requant multiplier
    input  wire [5:0]        cfg_s,       // requant shift
    // source feature buffer (read)
    output reg  [10:0]       src_addr,
    input  wire [7:0]        src_data,
    // destination feature buffer (write)
    output reg               dst_we,
    output reg  [10:0]       dst_addr,
    output reg  [7:0]        dst_data,
    // weight / bias ROMs
    output reg  [9:0]        w_addr,
    input  wire [63:0]       w_data,
    output reg  [5:0]        b_addr,
    input  wire [31:0]       b_data,
    // results
    output reg               done,
    output wire [4*ACC_W-1:0] logits    // {logit3, logit2, logit1, logit0}
);
    localparam S_IDLE = 4'd0, S_BIAS = 4'd1, S_PIX = 4'd2, S_MAC = 4'd3, S_TAIL = 4'd4,
               S_REQ  = 4'd5, S_WR   = 4'd6, S_FCOUT = 4'd7, S_DONE = 4'd8;

    reg [3:0] state;

    // loop counters
    reg [1:0] og;
    reg [3:0] py, px;
    reg [1:0] sub;
    reg [3:0] ic;
    reg [1:0] ky, kx;
    reg [7:0] fi;                 // FC input index
    reg [3:0] cnt;                // bias / requant / write lane counter
    reg [3:0] rcv;                // requant results received
    reg [9:0] w_og_base;          // weight base of current og
    reg [9:0] wcnt;               // running weight address

    wire [5:0] hmax  = 6'd1 << cfg_log2h;           // H
    wire [2:0] log2p = cfg_log2h - 3'd1;
    wire [4:0] pdim  = 5'd1 << log2p;               // P = H / 2
    wire [3:0] pmax_i = pdim - 5'd1;                // P - 1
    wire [8:0] c9    = {cfg_c, 3'b000} + cfg_c;     // C * 9

    // ---------------------------------------------------------------- lanes
    reg  signed [ACC_W-1:0] bias_r [0:7];
    wire signed [ACC_W-1:0] acc    [0:7];
    wire [7:0]  lane_busy;                          // V3: MAC lane pipelines still draining
    reg         mac_load;
    // Tap pipeline: cycle 0 issue (addresses registered) -> cycle 1 BRAM/ROM read ->
    // cycle 2 data valid, MAC accumulates. valid/pad travel two stages to stay aligned.
    reg         iss_valid, iss_pad;                 // stage 1 (address on the RAM/ROM inputs)
    reg         d_valid,   d_pad;                   // stage 2 (data on the RAM/ROM outputs)
    reg         d_valid_q;                          // V3: d_valid seen by the lanes' input register
    wire [7:0]  act = d_pad ? 8'd0 : src_data;

    genvar l;
    generate
        for (l = 0; l < 8; l = l + 1) begin : g_lane
            mac_lane #(.ACC_W(ACC_W)) u_lane (
                .clk (clk),
                .load(mac_load),
                .bias(bias_r[l]),
                .en  (d_valid),
                .w   (w_data[8*l +: 8]),
                .a   (act),
                .acc (acc[l]),
                .pipe_busy(lane_busy[l])
            );
        end
    endgenerate

    // ---------------------------------------------------------------- requant
    reg         rq_valid;
    reg  [2:0]  rq_lane;
    wire        rq_out_valid;
    wire [7:0]  rq_y;
    wire [2:0]  rq_out_lane;
    reg  [7:0]  pmax [0:7];

    requant #(.ACC_W(ACC_W)) u_requant (
        .clk(clk), .in_valid(rq_valid), .acc(acc[rq_lane]), .m(cfg_m), .s(cfg_s),
        .in_tag(rq_lane), .out_valid(rq_out_valid), .y(rq_y), .out_tag(rq_out_lane)
    );

    reg signed [ACC_W-1:0] logit_r [0:3];
    assign logits = {logit_r[3], logit_r[2], logit_r[1], logit_r[0]};

    // ---------------------------------------------------------------- address of the current tap
    wire [4:0] y_pix = {py, sub[1]};
    wire [4:0] x_pix = {px, sub[0]};
    wire [5:0] yk    = y_pix + ky;                  // row + 1 (padding offset)
    wire [5:0] xk    = x_pix + kx;
    wire       pad   = (yk == 6'd0) || (yk > hmax) || (xk == 6'd0) || (xk > hmax);
    wire [5:0] row   = yk - 6'd1;
    wire [5:0] col   = xk - 6'd1;
    wire [10:0] tap_addr = ({7'd0, ic} << (2 * cfg_log2h)) | ({5'd0, row} << cfg_log2h) | {5'd0, col};

    wire last_tap = (ic == cfg_c - 5'd1) && (ky == 2'd2) && (kx == 2'd2);

    integer i;

    always @(posedge clk) begin
        if (rst) begin
            state     <= S_IDLE;
            done      <= 1'b0;
            dst_we    <= 1'b0;
            iss_valid <= 1'b0;
            d_valid   <= 1'b0;
            d_valid_q <= 1'b0;
            mac_load  <= 1'b0;
            rq_valid  <= 1'b0;
        end else begin
            done      <= 1'b0;
            dst_we    <= 1'b0;
            iss_valid <= 1'b0;
            iss_pad   <= 1'b0;
            mac_load  <= 1'b0;
            rq_valid  <= 1'b0;
            d_valid   <= iss_valid;
            d_valid_q <= d_valid;
            d_pad     <= iss_pad;

            // requant results -> running 2x2 max (independent of state)
            if (rq_out_valid) begin
                pmax[rq_out_lane] <= (sub == 2'd0 || rq_y > pmax[rq_out_lane]) ? rq_y : pmax[rq_out_lane];
                rcv <= rcv + 4'd1;
            end

            case (state)
            S_IDLE: if (start) begin
                og <= 2'd0; py <= 4'd0; px <= 4'd0; sub <= 2'd0;
                w_og_base <= cfg_wbase;
                cnt <= 4'd0;
                state <= S_BIAS;
            end

            // ---- 8 biases: address cnt, data valid one cycle later
            S_BIAS: begin
                if (cnt < 4'd8)
                    b_addr <= cfg_bbase + {og, 3'b000} + cnt[2:0];
                if (cnt >= 4'd2)
                    bias_r[cnt - 4'd2] <= b_data[ACC_W-1:0];
                cnt <= cnt + 4'd1;
                if (cnt == 4'd9)
                    state <= S_PIX;
            end

            S_PIX: begin
                mac_load <= 1'b1;
                ic <= 4'd0; ky <= 2'd0; kx <= 2'd0; fi <= 8'd0;
                wcnt <= cfg_fc ? cfg_wbase : w_og_base;
                state <= S_MAC;
            end

            // ---- one tap per cycle
            S_MAC: begin
                iss_valid <= 1'b1;
                w_addr    <= wcnt;
                wcnt      <= wcnt + 10'd1;
                if (cfg_fc) begin
                    src_addr <= {3'd0, fi};
                    fi <= fi + 8'd1;
                    if (fi == 8'd255)
                        state <= S_TAIL;
                end else begin
                    src_addr <= tap_addr;
                    iss_pad  <= pad;
                    if (kx != 2'd2) kx <= kx + 2'd1;
                    else begin
                        kx <= 2'd0;
                        if (ky != 2'd2) ky <= ky + 2'd1;
                        else begin
                            ky <= 2'd0;
                            ic <= ic + 4'd1;
                        end
                    end
                    if (last_tap)
                        state <= S_TAIL;
                end
            end

            // ---- wait until the last tap has left both pipeline stages (acc final)
            S_TAIL: begin
                cnt <= 4'd0;
                rcv <= 4'd0;
                if (!iss_valid && !d_valid && !d_valid_q && lane_busy == 8'd0)
                    state <= cfg_fc ? S_FCOUT : S_REQ;
            end

            S_REQ: begin
                if (cnt < 4'd8) begin
                    rq_valid <= 1'b1;
                    rq_lane  <= cnt[2:0];
                    cnt      <= cnt + 4'd1;
                end
                if (rcv == 4'd8 || (rcv == 4'd7 && rq_out_valid)) begin
                    cnt <= 4'd0;
                    if (sub != 2'd3) begin
                        sub   <= sub + 2'd1;
                        state <= S_PIX;
                    end else
                        state <= S_WR;
                end
            end

            S_WR: begin
                dst_we   <= 1'b1;
                dst_addr <= ({6'd0, og, cnt[2:0]} << (2 * log2p)) | ({7'd0, py} << log2p) | {7'd0, px};
                dst_data <= pmax[cnt[2:0]];
                cnt      <= cnt + 4'd1;
                if (cnt == 4'd7) begin
                    cnt <= 4'd0;
                    sub <= 2'd0;
                    if (px != pmax_i) begin
                        px <= px + 4'd1;
                        state <= S_PIX;
                    end else begin
                        px <= 4'd0;
                        if (py != pmax_i) begin
                            py <= py + 4'd1;
                            state <= S_PIX;
                        end else begin
                            py <= 4'd0;
                            if (og != cfg_og - 2'd1) begin
                                og <= og + 2'd1;
                                w_og_base <= w_og_base + c9;
                                state <= S_BIAS;
                            end else
                                state <= S_DONE;
                        end
                    end
                end
            end

            S_FCOUT: begin
                for (i = 0; i < 4; i = i + 1)
                    logit_r[i] <= acc[i];
                state <= S_DONE;
            end

            S_DONE: begin
                done  <= 1'b1;
                state <= S_IDLE;
            end

            default: state <= S_IDLE;
            endcase
        end
    end
endmodule
