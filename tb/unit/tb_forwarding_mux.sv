
module tb_forwarding_mux;

    logic [31:0] rs1_data, rs2_data;
    logic [31:0] ex_mem_result, mem_wb_result;

    logic [1:0] forward_a, forward_b;

    logic [31:0] forwarded_a, forwarded_b;

    int passed = 0;
    int failed = 0;

    forwarding_mux dut (.*);

    task automatic check(
        input logic [31:0] expected_a,
        input logic [31:0] expected_b,
        input string test_name
    );
        #1;
        if (forwarded_a === expected_a &&
            forwarded_b === expected_b) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | A=%h B=%h",
                     test_name, forwarded_a, forwarded_b);
            failed++;
        end
    endtask

    initial begin
        rs1_data = 10;
        rs2_data = 20;
        ex_mem_result = 100;
        mem_wb_result = 200;

        // No forwarding
        forward_a = 0;
        forward_b = 0;
        check(10, 20, "Original register values");

        // Forward EX/MEM to A
        forward_a = 2'b10;
        forward_b = 0;
        check(100, 20, "EX/MEM forwarding to A");

        // Forward MEM/WB to B
        forward_a = 0;
        forward_b = 2'b01;
        check(10, 200, "MEM/WB forwarding to B");

        // Forward both from EX/MEM
        forward_a = 2'b10;
        forward_b = 2'b10;
        check(100, 100, "Both from EX/MEM");

        // Forward both from MEM/WB
        forward_a = 2'b01;
        forward_b = 2'b01;
        check(200, 200, "Both from MEM/WB");

        // Forward from different stages
        forward_a = 2'b10;
        forward_b = 2'b01;
        check(100, 200, "Mixed forwarding sources");

        // Invalid selector defaults to original data
        forward_a = 2'b11;
        forward_b = 2'b11;
        check(10, 20, "Invalid selector fallback");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
