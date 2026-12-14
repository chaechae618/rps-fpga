// AXI4-Lite wrapper test: drive the bus like the ARM driver will (write 1024 pixels, START,
// poll STATUS, read CLASS/LOGITs/CYCLES) and compare with the golden logits.
`timescale 1ns/1ps
module tb_axi;
    localparam N_IMG = 4;
    localparam string VEC = "../../export/vectors";

    reg clk = 0;
    always #5 clk = ~clk;
    reg aresetn = 0;

    reg  [12:0] awaddr;  reg awvalid = 0;  wire awready;
    reg  [31:0] wdata;   reg wvalid = 0;   wire wready;
    wire [1:0]  bresp;   wire bvalid;      reg bready = 0;
    reg  [12:0] araddr;  reg arvalid = 0;  wire arready;
    wire [31:0] rdata;   wire [1:0] rresp; wire rvalid; reg rready = 0;

    tiny_cnn_axi dut (
        .s_axi_aclk(clk), .s_axi_aresetn(aresetn),
        .s_axi_awaddr(awaddr), .s_axi_awprot(3'b0), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(4'hF), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arprot(3'b0), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp), .s_axi_rvalid(rvalid), .s_axi_rready(rready));

    task automatic axi_write(input [12:0] a, input [31:0] d);
        @(negedge clk);
        awaddr = a; awvalid = 1; wdata = d; wvalid = 1; bready = 1;
        @(posedge clk iff (awready && wready));
        @(negedge clk) begin awvalid = 0; wvalid = 0; end
        while (!bvalid) @(negedge clk);
        @(negedge clk) bready = 0;
    endtask

    task automatic axi_read(input [12:0] a, output [31:0] d);
        @(negedge clk);
        araddr = a; arvalid = 1; rready = 1;
        @(posedge clk iff arready);
        @(negedge clk) arvalid = 0;
        while (!rvalid) @(negedge clk);
        d = rdata;
        @(negedge clk) rready = 0;
    endtask

    reg [7:0]  img [0:1023];
    reg [31:0] lg  [0:3];
    int errors = 0;

    initial begin
        reg [31:0] v, c, cyc;
        repeat (5) @(posedge clk);
        aresetn = 1;
        for (int n = 0; n < N_IMG; n++) begin
            int exp_cls = 0, best;
            $readmemh($sformatf("%s/img%02d/in.mem", VEC, n), img);
            $readmemh($sformatf("%s/img%02d/logits.mem", VEC, n), lg);
            for (int i = 0; i < 1024; i++) axi_write(13'h1000 + 4 * i, img[i]);
            axi_write(13'h000, 32'h1);                              // START
            do axi_read(13'h004, v); while (!v[1]);                 // wait DONE
            axi_read(13'h008, c);
            axi_read(13'h020, cyc);
            best = $signed(lg[0]);
            for (int k = 0; k < 4; k++) begin
                axi_read(13'h010 + 4 * k, v);
                if (v !== lg[k]) begin errors++; $display("  logit%0d got %0d exp %0d", k, $signed(v), $signed(lg[k])); end
                if ($signed(lg[k]) > best) begin best = $signed(lg[k]); exp_cls = k; end
            end
            if (c !== exp_cls) errors++;
            $display("img%02d via AXI: class %0d (golden %0d) cycles %0d", n, c, exp_cls, cyc);
        end
        if (errors == 0) $display("TB_AXI PASS (%0d images)", N_IMG);
        else $display("TB_AXI FAIL (%0d errors)", errors);
        $finish;
    end

    initial begin
        #50ms $display("TB_AXI TIMEOUT"); $finish;
    end
endmodule
