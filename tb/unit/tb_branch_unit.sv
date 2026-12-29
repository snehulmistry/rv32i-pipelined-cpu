
`timescale 1ns/1ps

module tb_branch_unit;

    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [2:0] funct3;

    logic branch_taken;

    integer passed = 0;
    integer failed = 0;

    branch_unit dut (
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .funct3(funct3),
        .branch_taken(branch_taken)
    );

    task automatic check(
        input logic [31:0] a,
        input logic [31:0] b,
        input logic [2:0] operation,
        input logic expected,
        input string test_name
    );

        begin
            rs1_data = a;
            rs2_data = b;
            funct3 = operation;

            #10;

            if (branch_taken === expected) begin
                $display("[PASS] %s", test_name);
                passed++;
            end
            else begin
                $display("[FAIL] %s", test_name);
                $display("Expected: %b | Got: %b",
                         expected, branch_taken);
                failed++;
            end
        end

    endtask

    initial begin

        $display("\n===== BRANCH UNIT TESTING =====\n");

        // BEQ
        check(10, 10, 3'b000, 1, "BEQ equal");
        check(10, 20, 3'b000, 0, "BEQ not equal");

        // BNE
        check(10, 20, 3'b001, 1, "BNE not equal");
        check(10, 10, 3'b001, 0, "BNE equal");

        // BLT signed
        check(32'hFFFFFFFF, 1,
              3'b100, 1, "BLT -1 < 1");

        // BGE signed
        check(1, 32'hFFFFFFFF,
              3'b101, 1, "BGE 1 >= -1");

        // BLTU unsigned
        check(32'hFFFFFFFF, 1,
              3'b110, 0, "BLTU unsigned comparison");

        // BGEU unsigned
        check(32'hFFFFFFFF, 1,
              3'b111, 1, "BGEU unsigned comparison");

        // Equal signed values
        check(5, 5, 3'b100, 0, "BLT equal values");

        check(5, 5, 3'b101, 1, "BGE equal values");

        // Boundary cases
        check(32'h80000000, 32'h7FFFFFFF,
              3'b100, 1, "BLT minimum signed integer");

        check(32'h7FFFFFFF, 32'h80000000,
              3'b110, 1, "BLTU unsigned boundary");

        // Invalid funct3
        check(10, 10, 3'b010, 0, "Invalid funct3 010");

        check(10, 10, 3'b011, 0, "Invalid funct3 011");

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
