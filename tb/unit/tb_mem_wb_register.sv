
module tb_mem_wb_register;

    logic clk = 0;
    logic rst, stall, flush;

    logic [31:0] mem_alu_result, mem_read_data, mem_pc_plus4, mem_immediate;
    logic [4:0] mem_rd;
    logic mem_reg_write;
    logic [1:0] mem_result_src;

    logic [31:0] wb_alu_result, wb_read_data, wb_pc_plus4, wb_immediate;
    logic [4:0] wb_rd;
    logic wb_reg_write;
    logic [1:0] wb_result_src;

    int passed = 0;
    int failed = 0;

    mem_wb_register dut (.*);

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

        mem_alu_result = 'h100;
        mem_read_data = 'h200;
        mem_pc_plus4 = 'h104;
        mem_immediate = 32'h12345000;
        mem_rd = 5'd5;
        mem_reg_write = 1;
        mem_result_src = 2'd1;

        @(posedge clk);
        #1;
        check(wb_alu_result == 0 && !wb_reg_write,
              "Reset clears outputs");

        @(negedge clk);
        rst = 0;

        @(posedge clk);
        #1;
        check(wb_alu_result == 'h100 &&
              wb_read_data == 'h200 &&
              wb_pc_plus4 == 'h104 &&
              wb_immediate == 32'h12345000,
              "Data capture");

        check(wb_rd == 5 && wb_reg_write &&
              wb_result_src == 1,
              "Control capture");

        @(negedge clk);
        stall = 1;
        mem_alu_result = 'h300;
        mem_rd = 6;
        mem_reg_write = 0;

        @(posedge clk);
        #1;
        check(wb_alu_result == 'h100 &&
              wb_rd == 5 && wb_reg_write,
              "Stall holds values");

        @(negedge clk);
        stall = 0;
        flush = 1;

        @(posedge clk);
        #1;
        check(wb_alu_result == 0 &&
              wb_read_data == 0 &&
              wb_pc_plus4 == 0,
              "Flush clears data");

        check(!wb_reg_write,
              "Flush disables register write");

        @(negedge clk);
        flush = 0;
        mem_alu_result = 'h400;
        mem_reg_write = 1;
        mem_result_src = 2'd2;

        @(posedge clk);
        #1;
        check(wb_alu_result == 'h400 &&
              wb_reg_write && wb_result_src == 2,
              "Capture after flush");

        @(negedge clk);
        rst = 1;
        stall = 1;

        @(posedge clk);
        #1;
        check(wb_alu_result == 0 && !wb_reg_write,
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
