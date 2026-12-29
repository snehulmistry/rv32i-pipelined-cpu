
module tb_program_counter;

    logic clk = 0;
    logic rst;
    logic stall;
    logic redirect;
    logic [31:0] redirect_target;
    logic [31:0] pc;
    logic [31:0] pc_plus4;

    int passed = 0;
    int failed = 0;

    program_counter dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .redirect(redirect),
        .redirect_target(redirect_target),
        .pc(pc),
        .pc_plus4(pc_plus4)
    );

    always #5 clk = ~clk;

    task automatic check_pc(
        input logic [31:0] expected,
        input string test_name
    );
        if (pc === expected) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | Expected=%h Actual=%h",
                     test_name, expected, pc);
            failed++;
        end
    endtask

    initial begin
        rst = 1;
        stall = 0;
        redirect = 0;
        redirect_target = 0;

        @(posedge clk);
        #1;
        check_pc(32'h00000000, "Reset");

        rst = 0;

        @(posedge clk);
        #1;
        check_pc(32'h00000004, "PC increment");

        @(posedge clk);
        #1;
        check_pc(32'h00000008, "Second increment");

        stall = 1;
        @(posedge clk);
        #1;
        check_pc(32'h00000008, "Stall holds PC");

        stall = 0;
        redirect = 1;
        redirect_target = 32'h00000100;

        @(posedge clk);
        #1;
        check_pc(32'h00000100, "Redirect loads target");

        redirect = 0;
        @(posedge clk);
        #1;
        check_pc(32'h00000104, "Increment after redirect");

        // Redirect has priority over a simultaneous load-use stall.
        stall = 1;
        redirect = 1;
        redirect_target = 32'h00000200;

        @(posedge clk);
        #1;
        check_pc(32'h00000200, "Redirect overrides stall");

        // Reset has highest priority.
        rst = 1;
        @(posedge clk);
        #1;
        check_pc(32'h00000000, "Reset overrides all controls");

        if (pc_plus4 === 32'h00000004) begin
            $display("PASS: PC + 4 output");
            passed++;
        end else begin
            $display("FAIL: PC + 4 output");
            failed++;
        end

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
