
module tb_execute_stage_forwarded;

    logic [31:0] ex_rs1_data, ex_rs2_data;
    logic [31:0] ex_pc, ex_immediate;

    logic ex_src_a_pc, ex_alu_src;
    logic [3:0] ex_alu_control;

    logic [1:0] forward_a, forward_b;

    logic [31:0] ex_mem_forward_data;
    logic [31:0] mem_wb_forward_data;

    logic [31:0] alu_result;
    logic [31:0] forwarded_rs1, forwarded_rs2;
    logic zero;

    int passed = 0;
    int failed = 0;

    execute_stage_forwarded dut (.*);

    task automatic check(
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
        ex_alu_control = 0;

        ex_mem_forward_data = 100;
        mem_wb_forward_data = 200;

        forward_a = 0;
        forward_b = 0;
        check(30, "Normal register operands");

        forward_a = 2'b10;
        check(120, "Forward operand A from EX/MEM");

        forward_a = 2'b01;
        check(220, "Forward operand A from MEM/WB");

        forward_a = 0;
        forward_b = 2'b10;
        check(110, "Forward operand B from EX/MEM");
        #1;
        if (forwarded_rs2 === 32'd100) begin
            $display("PASS: Forwarded store-data operand is exposed");
            passed++;
        end else begin
            $display("FAIL: Forwarded store-data operand is exposed");
            failed++;
        end

        forward_b = 2'b01;
        check(210, "Forward operand B from MEM/WB");

        forward_a = 2'b10;
        forward_b = 2'b01;
        check(300, "Forward both operands");

        // ADDI: forwarding B must not override immediate
        forward_a = 0;
        forward_b = 2'b10;
        ex_alu_src = 1;
        check(18, "Immediate overrides forwarded B");

        // AUIPC: PC must override forwarded A
        forward_a = 2'b10;
        ex_src_a_pc = 1;
        ex_alu_src = 1;
        check('h108, "PC overrides forwarded A");

        // SUB using forwarded operands: 100 - 20 = 80
        ex_src_a_pc = 0;
        ex_alu_src = 0;
        ex_alu_control = 4'd1;
        forward_a = 2'b10;
        forward_b = 0;
        check(80, "Forwarded operand with SUB");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
