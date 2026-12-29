`timescale 1ns/1ps

module tb_register_file;

    logic clk, rst;
    logic reg_write;

    logic [4:0] rd_addr;
    logic [31:0] rd_data;

    logic [4:0] rs1_addr, rs2_addr;
    logic [31:0] rs1_data, rs2_data;

    integer passed = 0;
    integer failed = 0;

    register_file dut (
        .clk(clk),
        .rst(rst),
        .reg_write(reg_write),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
        .rs1_addr(rs1_addr),
        .rs2_addr(rs2_addr),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Check task
    task automatic check(
        input logic [31:0] expected1,
        input logic [31:0] expected2,
        input string test_name
    );

        #1;

        if (rs1_data === expected1 &&
            rs2_data === expected2) begin

            $display("[PASS] %s", test_name);
            passed++;

        end
        else begin

            $display("[FAIL] %s", test_name);
            $display("Expected: %h %h", expected1, expected2);
            $display("Got:      %h %h", rs1_data, rs2_data);

            failed++;

        end

    endtask

    initial begin

        clk = 0;
        rst = 0;
        reg_write = 0;

        rd_addr = 0;
        rd_data = 0;

        rs1_addr = 0;
        rs2_addr = 0;

        $display("\n===== REGISTER FILE TESTING =====\n");

        // TEST 1: Reset
        rst = 1;
        @(posedge clk);
        #1;
        rst = 0;

        rs1_addr = 1;
        rs2_addr = 2;

        check(0, 0, "Reset clears registers");

        // TEST 2: Write x1
        @(negedge clk);
        reg_write = 1;
        rd_addr = 1;
        rd_data = 32'h12345678;

        @(posedge clk);
        #1;

        reg_write = 0;
        rs1_addr = 1;

        check(32'h12345678, 0, "Write and read x1");

        // TEST 3: Write x2
        @(negedge clk);
        reg_write = 1;
        rd_addr = 2;
        rd_data = 32'hABCDEF01;

        @(posedge clk);
        #1;

        reg_write = 0;

        rs1_addr = 1;
        rs2_addr = 2;

        check(32'h12345678, 32'hABCDEF01,
              "Independent dual-port reads");

        // TEST 4: Attempt to write x0
        @(negedge clk);
        reg_write = 1;
        rd_addr = 0;
        rd_data = 32'hFFFFFFFF;

        @(posedge clk);
        #1;

        reg_write = 0;
        rs1_addr = 0;

        check(0, 32'hABCDEF01, "x0 ignores writes");

        // TEST 5: Overwrite x1
        @(negedge clk);
        reg_write = 1;
        rd_addr = 1;
        rd_data = 32'h55555555;

        @(posedge clk);
        #1;

        reg_write = 0;
        rs1_addr = 1;

        check(32'h55555555, 32'hABCDEF01,
              "Register overwrite");

        // TEST 6: Write disabled
        @(negedge clk);
        reg_write = 0;
        rd_addr = 1;
        rd_data = 32'hFFFFFFFF;

        @(posedge clk);
        #1;

        rs1_addr = 1;

        check(32'h55555555, 32'hABCDEF01,
              "Write disabled preserves data");

        // TEST 7: Reset again
        @(negedge clk);
        rst = 1;

        @(posedge clk);
        #1;

        rst = 0;

        rs1_addr = 1;
        rs2_addr = 2;

        check(0, 0, "Reset clears stored data");

        // A WB write and an ID read may coincide on a rising edge. The
        // combinational read ports must expose the pending write value.
        @(negedge clk);
        reg_write = 1;
        rd_addr = 7;
        rd_data = 32'h76543210;
        rs1_addr = 7;
        rs2_addr = 7;
        check(32'h76543210, 32'h76543210,
              "Same-cycle write-through to both read ports");

        @(posedge clk);
        #1;
        reg_write = 0;
        check(32'h76543210, 32'h76543210,
              "Write-through value commits to register file");

        // Summary
        $display("\n===== TEST SUMMARY =====");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);

        if (failed == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("TESTING FAILED!");

        $finish;

    end

endmodule
