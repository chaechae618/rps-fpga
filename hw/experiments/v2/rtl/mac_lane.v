// V2: multiplier + accumulator mapped to DSP48E1 (use_dsp).
// One MAC lane: acc <= bias (load) or acc <= acc + w * a (en).
// w: int8 weight, a: uint8 activation (zero-extended), acc: signed ACC_W.
(* use_dsp = "yes" *)
module mac_lane #(
    parameter ACC_W = 25
) (
    input  wire                    clk,
    input  wire                    load,
    input  wire signed [ACC_W-1:0] bias,
    input  wire                    en,
    input  wire signed [7:0]       w,
    input  wire        [7:0]       a,
    output reg  signed [ACC_W-1:0] acc
);
    wire signed [8:0]  a_s  = {1'b0, a};
    wire signed [16:0] prod = w * a_s;

    always @(posedge clk) begin
        if (load)
            acc <= bias;
        else if (en)
            acc <= acc + prod;
    end
endmodule
