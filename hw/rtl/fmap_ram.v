// Feature-map buffer: 2048 x 8, one write port + one synchronous read port (1-cycle latency).
// Infers a single RAMB18 (simple dual port).
module fmap_ram #(
    parameter DEPTH = 2048,
    parameter AW    = 11
) (
    input  wire          clk,
    input  wire          we,
    input  wire [AW-1:0] waddr,
    input  wire [7:0]    wdata,
    input  wire [AW-1:0] raddr,
    output reg  [7:0]    rdata
);
    reg [7:0] mem [0:DEPTH-1];

    always @(posedge clk) begin
        if (we)
            mem[waddr] <= wdata;
        rdata <= mem[raddr];
    end
endmodule
