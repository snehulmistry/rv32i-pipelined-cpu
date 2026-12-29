
module tb_writeback_stage;

    logic [31:0] wb_alu_result;
    logic [31:0] wb_read_data;
    logic [31:0] wb_pc_plus4;
    logic [31:0] wb_immediate;
    logic [1:0] wb_result_src;
    logic [31:0] wb_data;

    int passed = 0;
    int failed = 0;

    writeback_stage dut (.*);

    task automatic check(
        input logic [31:0] expected,
        input string test_name
    );
        #1;
        if (wb_data === expected) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | Expected=%h Actual=%h",
                     test_name, expected, wb_data);
            failed++;
        end
    endtask

    initial begin
        wb_alu_result = 32'h12345678;
        wb_read_data = 32'hAABBCCDD;
        wb_pc_plus4 = 32'h00000104;
        wb_immediate = 32'h12345000;

        wb_result_src = 2'b00;
        check(32'h12345678, "ALU result selection");

        wb_result_src = 2'b01;
        check(32'hAABBCCDD, "Memory result selection");

        wb_result_src = 2'b10;
        check(32'h00000104, "PC+4 result selection");

        wb_result_src = 2'b11;
        check(32'h12345000, "Immediate result selection (LUI)");

        // Verify selector changes combinationally
        wb_alu_result = 32'hDEADBEEF;
        wb_result_src = 2'b00;
        check(32'hDEADBEEF, "Combinational input update");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
