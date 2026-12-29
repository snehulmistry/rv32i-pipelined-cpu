
`timescale 1ns/1ps

module tb_imm_gen;

    logic [31:0] instruction;
    logic [2:0] imm_sel;
    logic [31:0] immediate;

    integer passed = 0;
    integer failed = 0;

    imm_gen dut (
        .instruction(instruction),
        .imm_sel(imm_sel),
        .immediate(immediate)
    );

    task automatic check(
        input logic [31:0] instr,
        input logic [2:0] format,
        input logic [31:0] expected,
        input string test_name
    );

        begin
            instruction = instr;
            imm_sel = format;

            #10;

            if (immediate === expected) begin
                $display("[PASS] %s | RESULT=%h",
                         test_name, immediate);
                passed++;
            end
            else begin
                $display("[FAIL] %s", test_name);
                $display("Expected: %h", expected);
                $display("Got:      %h", immediate);
                failed++;
            end
        end

    endtask

    initial begin

        $display("\n===== IMM_GEN TESTING =====\n");

        // I-type positive: 0x123
        check(32'h12300000, 3'b000,
              32'h00000123, "I-type positive");

        // I-type negative: -1
        check(32'hFFF00000, 3'b000,
              32'hFFFFFFFF, "I-type sign extension");

        // S-type positive: 0x7AB
        check(32'h7A000580, 3'b001,
              32'h000007AB, "S-type positive");

        // S-type negative: -1
        check(32'hFE000F80, 3'b001,
              32'hFFFFFFFF, "S-type sign extension");

        // B-type positive: +10
        check(32'h00000500, 3'b010,
              32'h0000000A, "B-type positive");

        // B-type negative: -4
        check(32'hFE000E80, 3'b010,
              32'hFFFFFFFC, "B-type negative");

        // U-type: 0xABCDE000
        check(32'hABCDE000, 3'b011,
              32'hABCDE000, "U-type");

        // J-type positive: +10
        check(32'h00A00000, 3'b100,
              32'h0000000A, "J-type positive");

        // J-type negative: -4
        check(32'hFFDFF000, 3'b100,
              32'hFFFFFFFC, "J-type negative");

        // Invalid selector
        check(32'h12345678, 3'b111,
              32'h00000000, "Invalid selector");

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
