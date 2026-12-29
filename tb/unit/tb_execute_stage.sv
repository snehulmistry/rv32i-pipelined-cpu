
module tb_execute_stage;

    logic [31:0] ex_rs1_data, ex_rs2_data;
    logic [31:0] ex_pc, ex_immediate;

    logic ex_src_a_pc, ex_alu_src;
    logic [3:0] ex_alu_control;

    logic [31:0] alu_result;
    logic zero;

    int passed = 0;
    int failed = 0;

    execute_stage dut (.*);

    task automatic check_result(
        input logic [31:0] expected,
        input string test_name
    );
        #1;
        if (alu_result === expected) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | Expected=%h Actual=%h",
                     test_name, expected, alu_result);
            failed++;
        end
    endtask

    initial begin
        ex_rs1_data = 10;
        ex_rs2_data = 20;
        ex_pc = 'h100;
        ex_immediate = 8;
        ex_src_a_pc = 0;
        ex_alu_src = 0;

        // ADD
        ex_alu_control = 4'd0;
        check_result(30, "ADD");

        // SUB
        ex_alu_control = 4'd1;
        check_result(32'hFFFFFFF6, "SUB");

        // AND
        ex_rs1_data = 32'hA;
        ex_rs2_data = 32'hC;
        ex_alu_control = 4'd2;
        check_result(32'h8, "AND");

        // OR
        ex_alu_control = 4'd3;
        check_result(32'hE, "OR");

        // XOR
        ex_alu_control = 4'd4;
        check_result(32'h6, "XOR");

        // SLL
        ex_rs1_data = 1;
        ex_rs2_data = 2;
        ex_alu_control = 4'd5;
        check_result(4, "SLL");

        // SLT: -5 < 1
        ex_rs1_data = -32'sd5;
        ex_rs2_data = 1;
        ex_alu_control = 4'd8;
        check_result(1, "SLT signed comparison");

        // ADDI: 10 + 8
        ex_rs1_data = 10;
        ex_alu_src = 1;
        ex_alu_control = 4'd0;
        check_result(18, "ADDI operand selection");

        // AUIPC: PC + immediate
        ex_src_a_pc = 1;
        ex_alu_control = 4'd0;
        check_result('h108, "AUIPC operand selection");

        // Zero flag
        ex_src_a_pc = 0;
        ex_alu_src = 0;
        ex_rs1_data = 10;
        ex_rs2_data = 10;
        ex_alu_control = 4'd1;
        #1;
        if (zero === 1'b1) begin
            $display("PASS: Zero flag");
            passed++;
        end else begin
            $display("FAIL: Zero flag");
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
