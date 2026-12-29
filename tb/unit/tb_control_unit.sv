
`timescale 1ns/1ps

module tb_control_unit;

    logic [31:0] instruction;

    logic reg_write, mem_read, mem_write;
    logic alu_src, src_a_pc;
    logic branch, jump, jalr;
    logic [1:0] result_src;
    logic [2:0] imm_sel;
    logic [3:0] alu_control;
    logic [2:0] branch_funct3;
    logic illegal;

    integer passed = 0;
    integer failed = 0;

    logic [20:0] actual;

    control_unit dut (.*);

    assign actual = {
        reg_write, mem_read, mem_write,
        alu_src, src_a_pc, branch, jump, jalr,
        result_src, imm_sel, alu_control,
        branch_funct3, illegal
    };

    task automatic check(
        input logic [31:0] instr,
        input logic [20:0] expected,
        input string test_name
    );

        begin
            instruction = instr;
            #10;

            if (actual === expected) begin
                $display("[PASS] %s", test_name);
                passed++;
            end
            else begin
                $display("[FAIL] %s", test_name);
                $display("Instruction: %h", instr);
                $display("Expected:    %020b", expected);
                $display("Got:         %020b", actual);
                failed++;
            end
        end

    endtask

    initial begin

        $display("\n===== CONTROL UNIT TESTING =====\n");

        // R-TYPE ADD
        check(32'h002081B3,
            {8'b10000000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b0},
            "ADD");

        // R-TYPE SUB
        check(32'h402081B3,
            {8'b10000000, 2'b00, 3'b000,
             4'b0001, 3'b000, 1'b0},
            "SUB");

        // I-TYPE ADDI
        check(32'h00A10093,
            {8'b10010000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b0},
            "ADDI");

        // I-TYPE SLLI
        check(32'h00311093,
            {8'b10010000, 2'b00, 3'b000,
             4'b0101, 3'b000, 1'b0},
            "SLLI");

        // LOAD LW
        check(32'h00412083,
            {8'b11010000, 2'b01, 3'b000,
             4'b0000, 3'b000, 1'b0},
            "LW");

        // STORE SW
        check(32'h00412223,
            {8'b00110000, 2'b00, 3'b001,
             4'b0000, 3'b000, 1'b0},
            "SW");

        // BRANCH BEQ
        check(32'h00208463,
            {8'b00000100, 2'b00, 3'b010,
             4'b0000, 3'b000, 1'b0},
            "BEQ");

        // BRANCH BNE
        check(32'h00209463,
            {8'b00000100, 2'b00, 3'b010,
             4'b0000, 3'b001, 1'b0},
            "BNE");

        // JAL
        check(32'h008000EF,
            {8'b10000010, 2'b10, 3'b100,
             4'b0000, 3'b000, 1'b0},
            "JAL");

        // JALR
        check(32'h000080E7,
            {8'b10010011, 2'b10, 3'b000,
             4'b0000, 3'b000, 1'b0},
            "JALR");

        // LUI
        check(32'h123450B7,
            {8'b10000000, 2'b11, 3'b011,
             4'b0000, 3'b000, 1'b0},
            "LUI");

        // AUIPC
        check(32'h12345097,
            {8'b10011000, 2'b00, 3'b011,
             4'b0000, 3'b000, 1'b0},
            "AUIPC");

        // Illegal R-type funct7
        check(32'h062081B3,
            {8'b00000000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b1},
            "Illegal R-type");

        // Illegal branch funct3
        check(32'h0020A463,
            {8'b00000000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b1},
            "Illegal branch");

        // Illegal opcode
        check(32'h0000007F,
            {8'b00000000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b1},
            "Illegal opcode");

        // Illegal load funct3
        check(32'h00413083,
            {8'b00000000, 2'b00, 3'b000,
             4'b0000, 3'b000, 1'b1},
            "Illegal load");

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
