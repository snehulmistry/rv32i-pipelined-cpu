
module tb_if_id_register;

    logic clk = 0;
    logic rst, stall, flush;

    logic [31:0] if_pc, if_pc_plus4, if_instruction;
    logic [31:0] id_pc, id_pc_plus4, id_instruction;

    int passed = 0;
    int failed = 0;

    localparam logic [31:0] NOP = 32'h00000013;

    if_id_register dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .flush(flush),
        .if_pc(if_pc),
        .if_pc_plus4(if_pc_plus4),
        .if_instruction(if_instruction),
        .id_pc(id_pc),
        .id_pc_plus4(id_pc_plus4),
        .id_instruction(id_instruction)
    );

    always #5 clk = ~clk;

    task automatic check_outputs(
        input logic [31:0] exp_pc,
        input logic [31:0] exp_pc4,
        input logic [31:0] exp_instr,
        input string test_name
    );
        #1;
        if (id_pc === exp_pc &&
            id_pc_plus4 === exp_pc4 &&
            id_instruction === exp_instr) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | PC=%h PC4=%h INSTR=%h",
                     test_name, id_pc, id_pc_plus4, id_instruction);
            failed++;
        end
    endtask

    initial begin
        rst = 1;
        stall = 0;
        flush = 0;

        if_pc = 32'h100;
        if_pc_plus4 = 32'h104;
        if_instruction = 32'h00500093;

        @(posedge clk);
        check_outputs(0, 0, NOP, "Reset");

        rst = 0;
        @(negedge clk);
        if_pc = 32'h104;
        if_pc_plus4 = 32'h108;
        if_instruction = 32'h00A00113;

        @(posedge clk);
        check_outputs(32'h104, 32'h108, 32'h00A00113,
                      "Normal capture");

        @(negedge clk);
        stall = 1;
        if_pc = 32'h108;
        if_pc_plus4 = 32'h10C;
        if_instruction = 32'h002081B3;

        @(posedge clk);
        check_outputs(32'h104, 32'h108, 32'h00A00113,
                      "Stall holds values");

        @(negedge clk);
        stall = 0;
        flush = 1;

        @(posedge clk);
        check_outputs(0, 0, NOP, "Flush inserts NOP");

        @(negedge clk);
        flush = 0;
        if_pc = 32'h10C;
        if_pc_plus4 = 32'h110;
        if_instruction = 32'h00302023;

        @(posedge clk);
        check_outputs(32'h10C, 32'h110, 32'h00302023,
                      "Capture after flush");

        @(negedge clk);
        rst = 1;
        stall = 1;
        flush = 0;

        @(posedge clk);
        check_outputs(0, 0, NOP, "Reset overrides stall");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
