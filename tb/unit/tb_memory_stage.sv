
module tb_memory_stage;

    logic clk = 0;
    logic rst;
    logic mem_read, mem_write;
    logic [2:0] mem_funct3;

    logic [31:0] mem_alu_result;
    logic [31:0] mem_rs2_data;
    logic [31:0] mem_pc_plus4;
    logic [31:0] mem_immediate;
    logic [4:0] mem_rd;
    logic mem_reg_write;
    logic [1:0] mem_result_src;

    logic [31:0] mem_read_data;
    logic [31:0] mem_forward_data;
    logic [3:0] mem_byte_write_enable;
    logic mem_misaligned, mem_out_of_bounds, mem_access_fault;

    logic [31:0] wb_alu_result;
    logic [31:0] wb_read_data;
    logic [31:0] wb_pc_plus4;
    logic [31:0] wb_immediate;
    logic [4:0] wb_rd;
    logic wb_reg_write;
    logic [1:0] wb_result_src;

    int passed = 0;
    int failed = 0;

    memory_stage dut (.*);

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
        rst = 0;
        mem_read = 0;
        mem_write = 0;
        mem_funct3 = 3'b010;

        mem_alu_result = 0;
        mem_rs2_data = 0;
        mem_pc_plus4 = 0;
        mem_immediate = 0;
        mem_rd = 0;
        mem_reg_write = 0;
        mem_result_src = 0;

        // Store 0x12345678 at address 0
        @(negedge clk);
        mem_alu_result = 0;
        mem_rs2_data = 32'h12345678;
        mem_write = 1;
        mem_reg_write = 0;

        @(posedge clk);
        #1;
        mem_write = 0;

        // Read the stored value
        @(negedge clk);
        mem_read = 1;
        mem_alu_result = 0;
        mem_pc_plus4 = 'h104;
        mem_rd = 5;
        mem_reg_write = 1;
        mem_result_src = 1;

        #1;
        check(mem_read_data == 32'h12345678,
              "Data memory read");

        // Capture into MEM/WB
        @(posedge clk);
        #1;
        check(wb_read_data == 32'h12345678,
              "MEM/WB captures memory data");

        check(wb_rd == 5 && wb_reg_write &&
              wb_result_src == 1,
              "MEM/WB captures writeback controls");

        check(wb_pc_plus4 == 'h104,
              "MEM/WB captures PC+4");

        check(!mem_misaligned && !mem_out_of_bounds && !mem_access_fault,
              "Valid word access has no memory fault");
        check(mem_forward_data == 32'h12345678,
              "MEM forwarding uses selected load result");

        // Test ALU result forwarding
        @(negedge clk);
        mem_read = 0;
        mem_alu_result = 32'hABCDEF01;
        mem_result_src = 0;
        mem_rd = 6;
        #1;
        check(mem_forward_data == 32'hABCDEF01,
              "MEM forwarding uses ALU result");

        mem_result_src = 2;
        mem_pc_plus4 = 32'h00000204;
        #1;
        check(mem_forward_data == 32'h00000204,
              "MEM forwarding uses jump PC+4 result");

        mem_result_src = 3;
        mem_immediate = 32'h12345000;
        #1;
        check(mem_forward_data == 32'h12345000,
              "MEM forwarding uses LUI immediate result");

        mem_result_src = 0;

        @(posedge clk);
        #1;
        check(wb_alu_result == 32'hABCDEF01 &&
              wb_rd == 6,
              "ALU result passes through MEM");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
