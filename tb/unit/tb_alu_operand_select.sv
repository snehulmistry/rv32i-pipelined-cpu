
module tb_alu_operand_select;

    logic [31:0] rs1_data, rs2_data;
    logic [31:0] pc, immediate;
    logic src_a_pc, alu_src;

    logic [31:0] operand_a, operand_b;

    int passed = 0;
    int failed = 0;

    alu_operand_select dut (.*);

    task automatic check(
        input logic [31:0] expected_a,
        input logic [31:0] expected_b,
        input string test_name
    );
        #1;
        if (operand_a === expected_a &&
            operand_b === expected_b) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | A=%h B=%h",
                     test_name, operand_a, operand_b);
            failed++;
        end
    endtask

    initial begin
        rs1_data = 32'd10;
        rs2_data = 32'd20;
        pc = 32'h100;
        immediate = 32'd8;

        src_a_pc = 0;
        alu_src = 0;
        check(10, 20, "Register-register operands");

        src_a_pc = 0;
        alu_src = 1;
        check(10, 8, "Register-immediate operands");

        src_a_pc = 1;
        alu_src = 0;
        check('h100, 20, "PC-register operands");

        src_a_pc = 1;
        alu_src = 1;
        check('h100, 8, "PC-immediate operands");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
