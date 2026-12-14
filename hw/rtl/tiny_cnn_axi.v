// AXI4-Lite slave wrapper (ARCHITECTURE.md section 5)
//   0x000 CTRL   W  bit0 START, bit1 SOFT_RESET
//   0x004 STATUS R  bit0 BUSY, bit1 DONE
//   0x008 CLASS  R  0 rock, 1 paper, 2 scissors, 3 none
//   0x010..0x01C LOGIT0..3 R (sign-extended int32)
//   0x020 CYCLES R  cycles of the last inference
//   0x1000..0x1FFC IMG[0..1023] W  one pixel per word (bits 7:0), only while not busy
module tiny_cnn_axi #(
    parameter ACC_W     = 25,
    parameter WROM_FILE = "wrom.mem",
    parameter BROM_FILE = "brom.mem"
) (
    input  wire        s_axi_aclk,
    input  wire        s_axi_aresetn,
    input  wire [12:0] s_axi_awaddr,
    input  wire [2:0]  s_axi_awprot,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [12:0] s_axi_araddr,
    input  wire [2:0]  s_axi_arprot,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output reg  [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready
);
    wire clk = s_axi_aclk;

    // ---------------------------------------------------------------- core
    reg         soft_rst;
    wire        rst = ~s_axi_aresetn | soft_rst;
    reg         start;
    reg         img_we;
    reg  [9:0]  img_addr;
    reg  [7:0]  img_data;
    wire        busy, done;
    wire [1:0]  cls;
    wire [4*ACC_W-1:0] logits;
    wire [31:0] cycles;

    tiny_cnn_core #(.ACC_W(ACC_W), .WROM_FILE(WROM_FILE), .BROM_FILE(BROM_FILE)) u_core (
        .clk(clk), .rst(rst), .start(start), .busy(busy), .done(done),
        .img_we(img_we), .img_addr(img_addr), .img_data(img_data),
        .cls(cls), .logits(logits), .cycles(cycles), .layer(), .layer_done()
    );

    // ---------------------------------------------------------------- write channel
    // Address and data are accepted together (ready depends on both valids), one beat at a time.
    wire wr_fire = s_axi_awvalid & s_axi_wvalid & ~s_axi_bvalid;
    assign s_axi_awready = wr_fire;
    assign s_axi_wready  = wr_fire;
    assign s_axi_bresp   = 2'b00;

    always @(posedge clk) begin
        if (!s_axi_aresetn) begin
            s_axi_bvalid <= 1'b0;
            start        <= 1'b0;
            soft_rst     <= 1'b0;
            img_we       <= 1'b0;
        end else begin
            start    <= 1'b0;
            soft_rst <= 1'b0;
            img_we   <= 1'b0;
            if (s_axi_bvalid && s_axi_bready)
                s_axi_bvalid <= 1'b0;
            if (wr_fire) begin
                s_axi_bvalid <= 1'b1;
                if (s_axi_awaddr[12]) begin                       // image region
                    img_we   <= ~busy & s_axi_wstrb[0];
                    img_addr <= s_axi_awaddr[11:2];
                    img_data <= s_axi_wdata[7:0];
                end else if (s_axi_awaddr[11:2] == 10'h000) begin // CTRL
                    start    <= s_axi_wdata[0] & ~busy;
                    soft_rst <= s_axi_wdata[1];
                end
            end
        end
    end

    // ---------------------------------------------------------------- read channel
    assign s_axi_arready = s_axi_arvalid & ~s_axi_rvalid;
    assign s_axi_rresp   = 2'b00;

    function [31:0] sext;
        input [ACC_W-1:0] v;
        sext = {{(32-ACC_W){v[ACC_W-1]}}, v};
    endfunction

    always @(posedge clk) begin
        if (!s_axi_aresetn) begin
            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= 32'd0;
        end else begin
            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 1'b0;
            if (s_axi_arready) begin
                s_axi_rvalid <= 1'b1;
                case (s_axi_araddr[12:2])
                11'h001: s_axi_rdata <= {30'd0, done, busy};
                11'h002: s_axi_rdata <= {30'd0, cls};
                11'h004: s_axi_rdata <= sext(logits[0*ACC_W +: ACC_W]);
                11'h005: s_axi_rdata <= sext(logits[1*ACC_W +: ACC_W]);
                11'h006: s_axi_rdata <= sext(logits[2*ACC_W +: ACC_W]);
                11'h007: s_axi_rdata <= sext(logits[3*ACC_W +: ACC_W]);
                11'h008: s_axi_rdata <= cycles;
                default: s_axi_rdata <= 32'd0;
                endcase
            end
        end
    end
endmodule
