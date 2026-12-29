
module tb_id_ex_register;

    logic clk = 0;
    logic rst, stall, flush;

    logic [31:0] id_pc, id_pc_plus4;
    logic [31:0] id_rs1_data, id_rs2_data, id_immediate;
    logic [2:0] id_funct3;
    logic [4:0] id_rs1, id_rs2, id_rd;

    logic id_reg_write, id_mem_read, id_mem_write;
    logic id_alu_src, id_src_a_pc, id_branch, id_jump, id_jalr;
    logic [1:0] id_result_src;
    logic [3:0] id_alu_control;
    logic [2:0] id_branch_funct3;

    logic [31:0] ex_pc, ex_pc_plus4;
    logic [31:0] ex_rs1_data, ex_rs2_data, ex_immediate;
    logic [2:0] ex_funct3;
    logic [4:0] ex_rs1, ex_rs2, ex_rd;

    logic ex_reg_write, ex_mem_read, ex_mem_write;
    logic ex_alu_src, ex_src_a_pc, ex_branch, ex_jump, ex_jalr;
    logic [1:0] ex_result_src;
    logic [3:0] ex_alu_control;
    logic [2:0] ex_branch_funct3;

    int passed = 0;
    int failed = 0;

    id_ex_register dut (.*);

    always #5 clk = ~clk;

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition === 1'b1) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s", test_name);
            failed++;
        end
    endtask

    initial begin
        rst = 1;
        stall = 0;
        flush = 0;

        id_pc = 'h100;
        id_pc_plus4 = 'h104;
        id_rs1_data = 32'd10;
        id_rs2_data = 32'd20;
        id_immediate = 32'd8;
        id_funct3 = 3'b010;
        id_rs1 = 1;
        id_rs2 = 2;
        id_rd = 3;

        id_reg_write = 1;
        id_mem_read = 0;
        id_mem_write = 0;
        id_alu_src = 0;
        id_src_a_pc = 0;
        id_branch = 0;
        id_jump = 0;
        id_jalr = 0;
        id_result_src = 0;
        id_alu_control = 0;
        id_branch_funct3 = 0;

        @(posedge clk);
        #1;
        check(ex_pc == 0 && ex_reg_write == 0,
              "Reset clears register");

        @(negedge clk);
        rst = 0;

        @(posedge clk);
        #1;
        check(ex_pc == 'h100 && ex_pc_plus4 == 'h104,
              "PC capture");
        check(ex_rs1_data == 10 && ex_rs2_data == 20,
              "Operand capture");
        check(ex_immediate == 8,
              "Immediate capture");
        check(ex_funct3 == 3'b010,
              "Memory funct3 capture");
        check(ex_rs1 == 1 && ex_rs2 == 2 && ex_rd == 3,
              "Register address capture");
        check(ex_reg_write && !ex_mem_read && !ex_mem_write,
              "Control signal capture");

        @(negedge clk);
        id_jalr = 1;
        @(posedge clk);
        #1;
        check(ex_jalr, "JALR control capture");

        @(negedge clk);
        id_jalr = 0;
        stall = 1;
        id_pc = 'h200;
        id_rs1_data = 99;
        id_reg_write = 0;

        @(posedge clk);
        #1;
        check(ex_pc == 'h100 && ex_rs1_data == 10 && ex_reg_write,
              "Stall holds previous values");

        @(negedge clk);
        stall = 0;
        flush = 1;

        @(posedge clk);
        #1;
        check(ex_pc == 0 && ex_immediate == 0,
              "Flush clears data");
        check(!ex_reg_write && !ex_mem_read && !ex_mem_write,
              "Flush clears side-effect controls");

        @(negedge clk);
        flush = 0;
        id_pc = 'h300;
        id_mem_read = 1;
        id_result_src = 2;

        @(posedge clk);
        #1;
        check(ex_pc == 'h300 && ex_mem_read && ex_result_src == 2,
              "Capture after flush");

        @(negedge clk);
        rst = 1;
        stall = 1;

        @(posedge clk);
        #1;
        check(ex_pc == 0 && !ex_mem_read,
              "Reset overrides stall");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
