
module tb_instruction_memory;

    logic [31:0] addr;
    logic [31:0] instruction;

    int passed = 0;
    int failed = 0;

    instruction_memory #(
        .DEPTH(256)
    ) dut (
        .addr(addr),
        .instruction(instruction)
    );

    task automatic check_instruction(
        input logic [31:0] address,
        input logic [31:0] expected,
        input string test_name
    );
        addr = address;
        #1;

        if (instruction === expected) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | Expected=%h Actual=%h",
                     test_name, expected, instruction);
            failed++;
        end
    endtask

    initial begin
        // Initialise test instructions
        dut.mem[0] = 32'h00500093; // ADDI x1, x0, 5
        dut.mem[1] = 32'h00A00113; // ADDI x2, x0, 10
        dut.mem[2] = 32'h002081B3; // ADD x3, x1, x2
        dut.mem[3] = 32'h00302023; // SW x3, 0(x0)
        dut.mem[4] = 32'h00002203; // LW x4, 0(x0)

        check_instruction(32'h00000000, 32'h00500093, "Read instruction 0");
        check_instruction(32'h00000004, 32'h00A00113, "Read instruction 1");
        check_instruction(32'h00000008, 32'h002081B3, "Read instruction 2");
        check_instruction(32'h0000000C, 32'h00302023, "Read instruction 3");
        check_instruction(32'h00000010, 32'h00002203, "Read instruction 4");

        check_instruction(32'h00000000, 32'h00500093, "Return to instruction 0");
        check_instruction(32'h00000008, 32'h002081B3, "Address changes combinationally");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
