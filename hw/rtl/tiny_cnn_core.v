// Tiny CNN accelerator core: feature buffers A/B, weight/bias ROMs, one layer engine and the
// layer sequencer  L1 (A->B) -> L2 (B->A) -> L3 (A->B) -> FC (B) -> argmax.
// The input image (1024 bytes) is written into buffer A through the img_* port while idle.
module tiny_cnn_core #(
    parameter ACC_W     = 25,
    parameter WROM_FILE = "wrom.mem",
    parameter BROM_FILE = "brom.mem"
) (
    input  wire              clk,
    input  wire              rst,
    // control
    input  wire              start,
    output reg               busy,
    output reg               done,          // sticky until next start
    // image load (only while !busy)
    input  wire              img_we,
    input  wire [9:0]        img_addr,
    input  wire [7:0]        img_data,
    // results
    output reg  [1:0]        cls,
    output wire [4*ACC_W-1:0] logits,
    output reg  [31:0]       cycles,
    // debug / verification
    output reg  [1:0]        layer,         // current layer 0..3 (3 = FC)
    output wire              layer_done
);
    `include "tiny_cnn_params.vh"

    // ---------------------------------------------------------------- layer table
    reg        cfg_fc;
    reg [4:0]  cfg_c;
    reg [1:0]  cfg_og;
    reg [2:0]  cfg_log2h;
    reg [9:0]  cfg_wbase;
    reg [5:0]  cfg_bbase;
    reg [15:0] cfg_m;
    reg [5:0]  cfg_s;
    reg        src_is_b;                    // source buffer: 0 = A, 1 = B (dest = the other)

    always @(*) begin
        case (layer)
        2'd0: begin cfg_fc = 1'b0; cfg_c = 5'd1;  cfg_og = 2'd1; cfg_log2h = 3'd5; cfg_wbase = 10'd0;
                    cfg_bbase = 6'd0;  cfg_m = L1_M; cfg_s = L1_S; src_is_b = 1'b0; end
        2'd1: begin cfg_fc = 1'b0; cfg_c = 5'd8;  cfg_og = 2'd2; cfg_log2h = 3'd4; cfg_wbase = 10'd9;
                    cfg_bbase = 6'd8;  cfg_m = L2_M; cfg_s = L2_S; src_is_b = 1'b1; end
        2'd2: begin cfg_fc = 1'b0; cfg_c = 5'd16; cfg_og = 2'd2; cfg_log2h = 3'd3; cfg_wbase = 10'd153;
                    cfg_bbase = 6'd24; cfg_m = L3_M; cfg_s = L3_S; src_is_b = 1'b0; end
        default: begin cfg_fc = 1'b1; cfg_c = 5'd0; cfg_og = 2'd1; cfg_log2h = 3'd3; cfg_wbase = 10'd441;
                    cfg_bbase = 6'd40; cfg_m = 16'd0; cfg_s = 6'd1; src_is_b = 1'b1; end
        endcase
    end

    // ---------------------------------------------------------------- memories
    wire [10:0] src_addr, dst_addr;
    wire [7:0]  dst_data;
    wire        dst_we;
    wire [7:0]  a_rdata, b_rdata;
    wire [9:0]  w_addr;
    wire [63:0] w_data;
    wire [5:0]  b_addr;
    wire [31:0] b_data;

    // buffer A: written by the image port (idle) or by the engine when it is the destination
    wire        a_we    = busy ? (dst_we & src_is_b) : img_we;
    wire [10:0] a_waddr = busy ? dst_addr : {1'b0, img_addr};
    wire [7:0]  a_wdata = busy ? dst_data : img_data;

    fmap_ram u_buf_a (.clk(clk), .we(a_we), .waddr(a_waddr), .wdata(a_wdata),
                      .raddr(src_addr), .rdata(a_rdata));
    fmap_ram u_buf_b (.clk(clk), .we(dst_we & ~src_is_b), .waddr(dst_addr), .wdata(dst_data),
                      .raddr(src_addr), .rdata(b_rdata));

    rom_sync #(.WIDTH(64), .DEPTH(1024), .AW(10), .INIT_FILE(WROM_FILE))
        u_wrom (.clk(clk), .addr(w_addr), .dout(w_data));
    rom_sync #(.WIDTH(32), .DEPTH(64), .AW(6), .INIT_FILE(BROM_FILE))
        u_brom (.clk(clk), .addr(b_addr), .dout(b_data));

    // ---------------------------------------------------------------- engine
    reg  eng_start;
    wire eng_done;

    conv_engine #(.ACC_W(ACC_W)) u_engine (
        .clk(clk), .rst(rst), .start(eng_start),
        .cfg_fc(cfg_fc), .cfg_c(cfg_c), .cfg_og(cfg_og), .cfg_log2h(cfg_log2h),
        .cfg_wbase(cfg_wbase), .cfg_bbase(cfg_bbase), .cfg_m(cfg_m), .cfg_s(cfg_s),
        .src_addr(src_addr), .src_data(src_is_b ? b_rdata : a_rdata),
        .dst_we(dst_we), .dst_addr(dst_addr), .dst_data(dst_data),
        .w_addr(w_addr), .w_data(w_data), .b_addr(b_addr), .b_data(b_data),
        .done(eng_done), .logits(logits)
    );

    assign layer_done = eng_done;

    // ---------------------------------------------------------------- argmax (first max wins)
    wire signed [ACC_W-1:0] l0 = logits[0*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] l1 = logits[1*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] l2 = logits[2*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] l3 = logits[3*ACC_W +: ACC_W];
    wire        [1:0]       i01 = (l1 > l0) ? 2'd1 : 2'd0;
    wire signed [ACC_W-1:0] m01 = (l1 > l0) ? l1 : l0;
    wire        [1:0]       i23 = (l3 > l2) ? 2'd3 : 2'd2;
    wire signed [ACC_W-1:0] m23 = (l3 > l2) ? l3 : l2;
    wire        [1:0]       amax = (m23 > m01) ? i23 : i01;

    // ---------------------------------------------------------------- sequencer
    always @(posedge clk) begin
        if (rst) begin
            busy      <= 1'b0;
            done      <= 1'b0;
            layer     <= 2'd0;
            eng_start <= 1'b0;
            cls       <= 2'd0;
            cycles    <= 32'd0;
        end else begin
            eng_start <= 1'b0;
            if (busy)
                cycles <= cycles + 32'd1;

            if (!busy) begin
                if (start) begin
                    busy      <= 1'b1;
                    done      <= 1'b0;
                    layer     <= 2'd0;
                    cycles    <= 32'd0;
                    eng_start <= 1'b1;
                end
            end else if (eng_done) begin
                if (layer == 2'd3) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                    cls  <= amax;
                end else begin
                    layer     <= layer + 2'd1;
                    eng_start <= 1'b1;
                end
            end
        end
    end
endmodule
