module tb_pipeline_control;

    logic clk = 1'b0;
    logic rst, load_use_hazard, redirect;
    logic pc_stall, if_id_stall, if_id_flush, id_ex_flush;
    logic [31:0] redirect_target, pc, pc_plus4;
    logic [31:0] if_pc, if_pc_plus4, if_instruction;
    logic [31:0] id_pc, id_pc_plus4, id_instruction;
    logic ex_reg_write;
    logic [4:0] ex_rd;

    integer passed = 0;
    integer failed = 0;

    pipeline_control dut (
        .load_use_hazard(load_use_hazard),
        .redirect(redirect),
        .pc_stall(pc_stall),
        .if_id_stall(if_id_stall),
        .if_id_flush(if_id_flush),
        .id_ex_flush(id_ex_flush)
    );

    program_counter pc_dut (
        .clk(clk), .rst(rst), .stall(pc_stall),
        .redirect(redirect), .redirect_target(redirect_target),
        .pc(pc), .pc_plus4(pc_plus4)
    );

    if_id_register if_id_dut (
        .clk(clk), .rst(rst), .stall(if_id_stall), .flush(if_id_flush),
        .if_pc(if_pc), .if_pc_plus4(if_pc_plus4),
        .if_instruction(if_instruction), .id_pc(id_pc),
        .id_pc_plus4(id_pc_plus4), .id_instruction(id_instruction)
    );

    id_ex_register id_ex_dut (
        .clk(clk), .rst(rst), .stall(1'b0), .flush(id_ex_flush),
        .id_pc(32'hDEAD0000), .id_pc_plus4(32'hDEAD0004),
        .id_rs1_data(32'h11111111), .id_rs2_data(32'h22222222),
        .id_immediate(32'h33333333), .id_rs1(5'd1), .id_rs2(5'd2),
        .id_rd(5'd9), .id_reg_write(1'b1), .id_mem_read(1'b0),
        .id_mem_write(1'b0), .id_alu_src(1'b0), .id_src_a_pc(1'b0),
        .id_branch(1'b0), .id_jump(1'b0), .id_jalr(1'b0),
        .id_result_src(2'b00), .id_alu_control(4'b0000),
        .id_branch_funct3(3'b000), .ex_rd(ex_rd),
        .ex_reg_write(ex_reg_write)
    );

    always #5 clk = ~clk;

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition === 1'b1) begin
            $display("PASS: %s", test_name);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: %s", test_name);
            failed = failed + 1;
        end
    endtask

    initial begin
        rst = 1'b1;
        load_use_hazard = 1'b0;
        redirect = 1'b0;
        redirect_target = 32'b0;
        if_pc = 32'h100;
        if_pc_plus4 = 32'h104;
        if_instruction = 32'h00500093;

        @(posedge clk);
        #1;
        rst = 1'b0;

        load_use_hazard = 1'b0;
        redirect = 1'b0;
        #1;
        check(!pc_stall && !if_id_stall && !if_id_flush && !id_ex_flush,
              "No hazard or redirect advances normally");

        load_use_hazard = 1'b1;
        #1;
        check(pc_stall && if_id_stall && !if_id_flush && id_ex_flush,
              "Load-use hazard holds front end and bubbles ID/EX");

        redirect = 1'b1;
        redirect_target = 32'h200;
        if_instruction = 32'h002081B3; // wrong-path instruction
        #1;
        check(!pc_stall && !if_id_stall && if_id_flush && id_ex_flush,
              "Redirect overrides simultaneous load-use hazard");

        @(posedge clk);
        #1;
        check(pc == 32'h200, "Redirect target wins over PC stall");
        check(id_instruction == 32'h00000013 && id_pc == 0,
              "Redirect flushes wrong-path IF/ID instruction");
        check(!ex_reg_write && ex_rd == 0,
              "Redirect flushes wrong-path ID/EX side effects");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");
        $finish;
    end

endmodule
