
module tb_branch_execution;

    logic [31:0] ex_rs1_data, ex_rs2_data;
    logic [31:0] ex_pc, ex_immediate;
    logic [2:0] ex_branch_funct3;
    logic ex_branch, ex_jump, ex_jalr;
    logic [1:0] forward_a, forward_b;
    logic [31:0] ex_mem_forward_data, mem_wb_forward_data;

    logic branch_taken;
    logic [31:0] branch_target;
    logic pc_redirect;
    logic [31:0] pc_redirect_target;

    int passed = 0;
    int failed = 0;

    branch_execution dut (.*);

    task automatic check(
        input logic expected_taken,
        input logic expected_redirect,
        input logic [31:0] expected_target,
        input string test_name
    );
        #1;
        if (branch_taken === expected_taken &&
            pc_redirect === expected_redirect &&
            pc_redirect_target === expected_target) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | Taken=%b Redirect=%b Target=%h",
                     test_name, branch_taken,
                     pc_redirect, pc_redirect_target);
            failed++;
        end
    endtask

    initial begin
        ex_pc = 'h100;
        ex_immediate = 8;
        ex_rs1_data = 10;
        ex_rs2_data = 10;
        ex_branch = 1;
        ex_jump = 0;
        ex_jalr = 0;
        forward_a = 0;
        forward_b = 0;
        ex_mem_forward_data = 0;
        mem_wb_forward_data = 0;

        // BEQ: equal
        ex_branch_funct3 = 3'b000;
        check(1, 1, 'h108, "BEQ taken");

        // BNE: equal, so not taken
        ex_branch_funct3 = 3'b001;
        check(0, 0, 'h108, "BNE not taken");

        // BNE: unequal
        ex_rs2_data = 20;
        check(1, 1, 'h108, "BNE taken");

        // BLT: signed -5 < 1
        ex_rs1_data = -32'sd5;
        ex_rs2_data = 1;
        ex_branch_funct3 = 3'b100;
        check(1, 1, 'h108, "BLT taken");

        // BGE: -5 >= 1 is false
        ex_branch_funct3 = 3'b101;
        check(0, 0, 'h108, "BGE not taken");

        // BLTU: 1 < 2
        ex_rs1_data = 1;
        ex_rs2_data = 2;
        ex_branch_funct3 = 3'b110;
        check(1, 1, 'h108, "BLTU taken");

        // BGEU: 1 >= 2 is false
        ex_branch_funct3 = 3'b111;
        check(0, 0, 'h108, "BGEU not taken");

        // Branch disabled
        ex_branch = 0;
        check(0, 0, 'h108, "Branch disabled");

        // JAL: unconditional redirect
        ex_jump = 1;
        check(0, 1, 'h108, "JAL redirect");

        ex_jump = 0;
        ex_branch = 1;
        ex_branch_funct3 = 3'b000;
        ex_rs1_data = 0;
        ex_rs2_data = 0;
        forward_a = 2'b10;
        forward_b = 2'b01;
        ex_mem_forward_data = 32'd42;
        mem_wb_forward_data = 32'd42;
        check(1, 1, 'h108, "Branch compares forwarded operands");

        ex_branch = 0;
        ex_jump = 1;
        ex_jalr = 1;
        ex_immediate = 8;
        ex_rs1_data = 32'h1000;
        ex_mem_forward_data = 32'h1003;
        forward_a = 2'b10;
        forward_b = 2'b00;
        check(0, 1, 32'h100A, "JALR forwards base and clears target bit 0");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule

