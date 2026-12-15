// V3: DSP-mapped MAC lane with two pipeline stages (DSP48E1 A/B input regs + M product reg).
//   stage 1: w_r, a_r <= w, a        stage 2: prod_r <= w_r * a_r        stage 3: acc += prod_r
// The BRAM-output -> multiply -> accumulate path is cut into three short paths.
// Latency from en to acc update: 3 cycles (was 1). conv_engine waits for pipe_busy to clear.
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
    output reg  signed [ACC_W-1:0] acc,
    output wire                    pipe_busy
);
    reg  signed [7:0]  w_r;
    reg         [7:0]  a_r;
    reg  signed [16:0] prod_r;
    reg                en1, en2;

    always @(posedge clk) begin
        w_r    <= w;
        a_r    <= a;
        en1    <= en;
        prod_r <= w_r * $signed({1'b0, a_r});
        en2    <= en1;
        if (load)
            acc <= bias;
        else if (en2)
            acc <= acc + prod_r;
    end

    assign pipe_busy = en1 | en2;
endmodule
