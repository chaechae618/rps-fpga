// Synchronous ROM initialised from a $readmemh file (weights: 697 x 64b, biases: 44 x 32b).
// Unused words beyond the file read as 0.
module rom_sync #(
    parameter WIDTH     = 64,
    parameter DEPTH     = 1024,
    parameter AW        = 10,
    parameter INIT_FILE = "wrom.mem"
) (
    input  wire             clk,
    input  wire [AW-1:0]    addr,
    output reg  [WIDTH-1:0] dout
);
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = {WIDTH{1'b0}};
        $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk)
        dout <= mem[addr];
endmodule
