// Unit test: requant vs reference  clamp((acc*M + 2^(S-1)) >>> S, 0, 255)
`timescale 1ns/1ps
module tb_requant;
    localparam ACC_W = 25;
    reg clk = 0;
    always #5 clk = ~clk;

    reg                    in_valid = 0;
    reg  signed [ACC_W-1:0] acc;
    reg         [15:0]      m;
    reg         [5:0]       s;
    reg         [2:0]       tag;
    wire                    out_valid;
    wire        [7:0]       y;
    wire        [2:0]       out_tag;

    requant #(.ACC_W(ACC_W)) dut (.clk(clk), .in_valid(in_valid), .acc(acc), .m(m), .s(s),
        .in_tag(tag), .out_valid(out_valid), .y(y), .out_tag(out_tag));

    function automatic int ref_y(longint a, longint mm, int ss);
        longint v = (a * mm + (64'sd1 <<< (ss - 1))) >>> ss;
        if (v < 0) return 0;
        if (v > 255) return 255;
        return int'(v);
    endfunction

    int errors = 0, n = 0;
    int exp_q[$];

    // check outputs as they come back (latency 2)
    always @(posedge clk) if (out_valid) begin
        automatic int e = exp_q.pop_front();
        if (y !== e[7:0]) begin
            errors++;
            if (errors < 10) $display("MISMATCH got %0d exp %0d", y, e);
        end
        n++;
    end

    task automatic send(longint a, int mm, int ss);
        @(negedge clk);
        in_valid = 1; acc = a; m = mm; s = ss; tag = n[2:0];
        exp_q.push_back(ref_y(a, mm, ss));
    endtask

    initial begin
        // layer constants and edge cases: 0, +-1, around rounding, saturation, extremes
        automatic int ms[3] = '{34269, 62835, 58857};
        automatic int ss[3] = '{22, 24, 24};
        automatic longint edges[15] = '{0, 1, -1, 122, 123, 124, 255, 256, -8388608, 8388607,
                                        8388607 >> 1, -(64'sd1 <<< 23), 69692, -69692, 4683097 >>> 1};
        for (int k = 0; k < 3; k++) begin
            foreach (edges[i]) send(edges[i], ms[k], ss[k]);
            for (int i = 0; i < 3000; i++)
                send($signed($urandom_range(0, (1 << 25) - 1)) - (1 << 24), ms[k], ss[k]);
            for (int i = 0; i < 1000; i++)        // values that land in 0..255 after scaling
                send($urandom_range(0, 30000) - 2000, ms[k], ss[k]);
        end
        @(negedge clk) in_valid = 0;
        repeat (5) @(posedge clk);
        if (errors == 0 && exp_q.size() == 0) $display("TB_REQUANT PASS (%0d vectors)", n);
        else $display("TB_REQUANT FAIL errors=%0d pending=%0d", errors, exp_q.size());
        $finish;
    end
endmodule
