// Full-network test: every exported vector, every layer compared bit-exactly with the golden
// model (hw/tiny_cnn.py golden_forward). Run from hw/sim/work (vectors at ../../export/vectors).
`timescale 1ns/1ps
module tb_core;
    localparam ACC_W = 25;
    localparam N_IMG = 20;
    localparam string VEC = "../../export/vectors";

    reg clk = 0;
    always #5 clk = ~clk;                       // 100 MHz
    reg rst = 1;

    reg        start = 0;
    reg        img_we = 0;
    reg  [9:0] img_addr;
    reg  [7:0] img_data;
    wire       busy, done, layer_done;
    wire [1:0] cls, layer;
    wire [4*ACC_W-1:0] logits;
    wire [31:0] cycles;

    tiny_cnn_core #(.ACC_W(ACC_W)) dut (
        .clk(clk), .rst(rst), .start(start), .busy(busy), .done(done),
        .img_we(img_we), .img_addr(img_addr), .img_data(img_data),
        .cls(cls), .logits(logits), .cycles(cycles), .layer(layer), .layer_done(layer_done));

    reg [7:0]  img   [0:1023];
    reg [7:0]  pool1 [0:2047];
    reg [7:0]  pool2 [0:1023];
    reg [7:0]  pool3 [0:255];
    reg [31:0] lg    [0:3];

    int errors = 0, total_err = 0;

    function automatic string path(int n, string f);
        return $sformatf("%s/img%02d/%s", VEC, n, f);
    endfunction

    // compare the destination buffer right after each layer finishes
    task automatic check_layer(int l);
        int bad = 0;
        case (l)
        0: for (int i = 0; i < 2048; i++) if (dut.u_buf_b.mem[i] !== pool1[i]) bad++;
        1: for (int i = 0; i < 1024; i++) if (dut.u_buf_a.mem[i] !== pool2[i]) bad++;
        2: for (int i = 0; i < 256;  i++) if (dut.u_buf_b.mem[i] !== pool3[i]) bad++;
        endcase
        if (bad) $display("    layer %0d: %0d mismatching bytes", l + 1, bad);
        errors += bad;
    endtask

    initial begin
        repeat (4) @(posedge clk);
        rst = 0;
        for (int n = 0; n < N_IMG; n++) begin
            int exp_cls, best;
            $readmemh(path(n, "in.mem"), img);
            $readmemh(path(n, "pool1.mem"), pool1);
            $readmemh(path(n, "pool2.mem"), pool2);
            $readmemh(path(n, "pool3.mem"), pool3);
            $readmemh(path(n, "logits.mem"), lg);
            errors = 0;

            for (int i = 0; i < 1024; i++) begin            // load image into buffer A
                @(negedge clk);
                img_we = 1; img_addr = i; img_data = img[i];
            end
            @(negedge clk) img_we = 0;
            start = 1;
            @(negedge clk) start = 0;

            for (int l = 0; l < 3; l++) begin
                @(posedge clk iff layer_done);
                @(posedge clk);                                // last write landed
                check_layer(l);
            end
            @(posedge clk iff (done && !busy));

            exp_cls = 0; best = $signed(lg[0]);
            for (int k = 0; k < 4; k++) begin
                if ($signed(logits[k*ACC_W +: ACC_W]) !== $signed(lg[k][ACC_W-1:0])) begin
                    errors++;
                    $display("    logit%0d got %0d exp %0d", k, $signed(logits[k*ACC_W +: ACC_W]), $signed(lg[k]));
                end
                if ($signed(lg[k]) > best) begin best = $signed(lg[k]); exp_cls = k; end
            end
            if (cls !== exp_cls) begin errors++; $display("    class got %0d exp %0d", cls, exp_cls); end

            $display("img%02d  class %0d  %s  cycles %0d", n, cls, errors ? "FAIL" : "BIT-EXACT", cycles);
            total_err += errors;
        end
        if (total_err == 0) $display("TB_CORE PASS (%0d images, all layers bit-exact)", N_IMG);
        else $display("TB_CORE FAIL (%0d errors)", total_err);
        $finish;
    end

    initial begin
        #50ms $display("TB_CORE TIMEOUT"); $finish;
    end
endmodule
