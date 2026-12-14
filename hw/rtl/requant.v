// Requantization (shared by the 8 lanes, one value per cycle):
//   y = clamp( (acc * M + 2^(S-1)) >>> S , 0, 255 )
// Two register stages: [1] product (DSP48E1), [2] round + shift + clamp. Latency 2.
// A tag (lane index) travels with the data.
module requant #(
    parameter ACC_W = 25,
    parameter M_W   = 16,
    parameter TAG_W = 3
) (
    input  wire                    clk,
    input  wire                    in_valid,
    input  wire signed [ACC_W-1:0] acc,
    input  wire        [M_W-1:0]   m,
    input  wire        [5:0]       s,
    input  wire        [TAG_W-1:0] in_tag,
    output reg                     out_valid,
    output reg         [7:0]       y,
    output reg         [TAG_W-1:0] out_tag
);
    localparam P_W = ACC_W + M_W + 1;

    // stage 1: multiply
    reg signed [P_W-1:0] prod;
    reg                  v1;
    reg [TAG_W-1:0]      t1;
    reg [5:0]            s1;
    wire signed [M_W:0]  m_s = {1'b0, m};

    always @(posedge clk) begin
        prod <= acc * m_s;
        v1   <= in_valid;
        t1   <= in_tag;
        s1   <= s;
    end

    // stage 2: round, arithmetic shift, ReLU + saturate
    wire signed [P_W:0] rounded = prod + ($signed({{P_W{1'b0}}, 1'b1}) <<< (s1 - 1));
    wire signed [P_W:0] shifted = rounded >>> s1;

    always @(posedge clk) begin
        out_valid <= v1;
        out_tag   <= t1;
        if (shifted < 0)
            y <= 8'd0;
        else if (shifted > 255)
            y <= 8'd255;
        else
            y <= shifted[7:0];
    end
endmodule
