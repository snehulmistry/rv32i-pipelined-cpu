
module tb_instruction_fetch;

    logic clk = 0;
    logic rst, stall, redirect;
    logic [31:0] redirect_target;
    logic [31:0] pc, pc_plus4, instruction;

    int passed = 0;
    int failed = 0;

    instruction_fetch #(
        .IMEM_DEPTH(256)
    ) dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .redirect(redirect),
        .redirect_target(redirect_target),
        .pc(pc),
        .pc_plus4(pc_plus4),
        .instruction(instruction)
    );

    always #5 clk = ~clk;

    task automatic check_fetch(
        input logic [31:0] expected_pc,
        input logic [31:0] expected_instruction,
        input string test_name
    );
        #1;
        if (pc === expected_pc &&
            instruction === expected_instruction) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | PC=%h Instruction=%h",
                     test_name, pc, instruction);
            failed++;
        end
    endtask

    initial begin
        rst = 1;
        stall = 0;
        redirect = 0;
        redirect_target = 0;

        // Program initialisation
        dut.imem.mem[0] = 32'h00500093;
        dut.imem.mem[1] = 32'h00A00113;
        dut.imem.mem[2] = 32'h002081B3;
        dut.imem.mem[3] = 32'h00302023;
        dut.imem.mem[4] = 32'h00002203;

        @(posedge clk);
        #1;
        check_fetch(32'h0, 32'h00500093, "Fetch after reset");

        rst = 0;

        @(posedge clk);
        check_fetch(32'h4, 32'h00A00113, "Sequential fetch");

        @(posedge clk);
        check_fetch(32'h8, 32'h002081B3, "Second sequential fetch");

        stall = 1;
        @(posedge clk);
        check_fetch(32'h8, 32'h002081B3, "Stall holds fetch");

        stall = 0;
        redirect = 1;
        redirect_target = 32'h10;
        @(posedge clk);
        check_fetch(32'h10, 32'h00002203, "Redirect fetch");

        redirect = 0;
        @(posedge clk);
        check_fetch(32'h14, 32'hxxxxxxxx, "Uninitialised memory location");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
