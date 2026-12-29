`timescale 1ns/1ps

module tb_alu;

    logic [31:0] a, b;
    logic [3:0] alu_control;
    logic [31:0] result;
    logic zero;

    integer tests_passed = 0;
    integer tests_failed = 0;

    alu dut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .result(result),
        .zero(zero)
    );

    task automatic check(
        input logic [31:0] operand_a,
        input logic [31:0] operand_b,
        input logic [3:0] operation,
        input logic [31:0] expected
    );

        begin
            a = operand_a;
            b = operand_b;
            alu_control = operation;

            #10;

            if (result === expected) begin
                $display("[PASS] A=%h B=%h OP=%b RESULT=%h",
                         a, b, alu_control, result);
                tests_passed++;
            end
            else begin
                $display("[FAIL] A=%h B=%h OP=%b EXPECTED=%h GOT=%h",
                         a, b, alu_control, expected, result);
                tests_failed++;
            end

            if (zero !== (expected == 32'b0)) begin
                $display("[FAIL] Zero flag incorrect!");
                tests_failed++;
            end

        end

    endtask

    initial begin

        $display("\n===== RV32I ALU TESTING =====\n");

        // ADD
        check(10, 20, 4'b0000, 30);

        // SUB
        check(30, 10, 4'b0001, 20);

        // AND
        check(12, 10, 4'b0010, 8);

        // OR
        check(12, 10, 4'b0011, 14);

        // XOR
        check(12, 10, 4'b0100, 6);

        // SLL
        check(1, 3, 4'b0101, 8);

        // SRL
        check(32, 2, 4'b0110, 8);

        // SRA
        check(32'hFFFFFFF0, 2, 4'b0111, 32'hFFFFFFFC);

        // SLT (signed)
        check(32'hFFFFFFFB, 3, 4'b1000, 1);

        // SLTU (unsigned)
        check(32'hFFFFFFFB, 3, 4'b1001, 0);

        // Zero flag
        check(10, 10, 4'b0001, 0);

        // Overflow / wraparound
        check(32'hFFFFFFFF, 1, 4'b0000, 0);

        // Shift boundary
        check(1, 31, 4'b0101, 32'h80000000);

        $display("\n===== TEST SUMMARY =====");
        $display("Passed: %0d", tests_passed);
        $display("Failed: %0d", tests_failed);

        if (tests_failed == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("TESTING FAILED!");

        $finish;

    end

endmodule