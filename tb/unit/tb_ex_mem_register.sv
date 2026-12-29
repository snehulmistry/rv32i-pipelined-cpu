
module tb_ex_mem_register;

    logic clk = 0;
    logic rst, stall, flush;

    logic [31:0] ex_alu_result, ex_rs2_data, ex_pc_plus4, ex_immediate;
    logic [2:0] ex_funct3;
    logic [4:0] ex_rd;
    logic ex_reg_write, ex_mem_read, ex_mem_write;
    logic [1:0] ex_result_src;

    logic [31:0] mem_alu_result, mem_rs2_data, mem_pc_plus4, mem_immediate;
    logic [2:0] mem_funct3;
    logic [4:0] mem_rd;
    logic mem_reg_write, mem_mem_read, mem_mem_write;
    logic [1:0] mem_result_src;

    int passed = 0;
    int failed = 0;

    ex_mem_register dut (.*);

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

        ex_alu_result = 'h100;
        ex_rs2_data = 32'd55;
        ex_pc_plus4 = 'h104;
        ex_immediate = 32'h12345000;
        ex_funct3 = 3'b101;
        ex_rd = 5'd5;
        ex_reg_write = 1;
        ex_mem_read = 1;
        ex_mem_write = 0;
        ex_result_src = 2'd1;

        @(posedge clk);
        #1;
        check(mem_alu_result == 0 && mem_reg_write == 0,
              "Reset clears outputs");

        @(negedge clk);
        rst = 0;

        @(posedge clk);
        #1;
        check(mem_alu_result == 'h100 &&
              mem_rs2_data == 55 &&
              mem_pc_plus4 == 'h104 &&
              mem_immediate == 32'h12345000 &&
              mem_funct3 == 3'b101,
              "Data capture");

        check(mem_rd == 5 && mem_reg_write &&
              mem_mem_read && !mem_mem_write &&
              mem_result_src == 1,
              "Control capture");

        @(negedge clk);
        stall = 1;
        ex_alu_result = 'h200;
        ex_rd = 6;
        ex_reg_write = 0;

        @(posedge clk);
        #1;
        check(mem_alu_result == 'h100 &&
              mem_rd == 5 && mem_reg_write,
              "Stall holds previous values");

        @(negedge clk);
        stall = 0;
        flush = 1;

        @(posedge clk);
        #1;
        check(mem_alu_result == 0 &&
              mem_rs2_data == 0 &&
              mem_pc_plus4 == 0,
              "Flush clears data");

        check(!mem_reg_write && !mem_mem_read &&
              !mem_mem_write,
              "Flush clears side-effect controls");

        @(negedge clk);
        flush = 0;
        ex_alu_result = 'h300;
        ex_mem_write = 1;
        ex_mem_read = 0;

        @(posedge clk);
        #1;
        check(mem_alu_result == 'h300 &&
              mem_mem_write && !mem_mem_read,
              "Capture after flush");

        @(negedge clk);
        rst = 1;
        stall = 1;

        @(posedge clk);
        #1;
        check(mem_alu_result == 0 && !mem_mem_write,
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
