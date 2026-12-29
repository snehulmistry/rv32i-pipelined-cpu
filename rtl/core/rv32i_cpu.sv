module rv32i_cpu #(
    parameter integer IMEM_DEPTH = 256,
    parameter integer DMEM_DEPTH = 256
)(
    input  logic        clk,
    input  logic        rst,

    output logic [31:0] current_pc,
    output logic        mem_access_fault,
    output logic        mem_misaligned,
    output logic        mem_out_of_bounds,
    output logic [3:0]  mem_byte_write_enable,
    output logic        illegal_instruction,
    output logic        load_use_stall,
    output logic        redirect_taken
);

    logic [31:0] if_pc_plus4, if_instruction;
    logic [31:0] id_pc, id_pc_plus4, id_instruction;
    logic [31:0] id_rs1_data, id_rs2_data, id_immediate;
    logic [4:0] id_rs1, id_rs2, id_rd;
    logic [2:0] id_mem_funct3, id_branch_funct3;
    logic id_uses_rs1, id_uses_rs2;
    logic id_reg_write, id_mem_read, id_mem_write;
    logic id_alu_src, id_src_a_pc, id_branch, id_jump, id_jalr;
    logic [1:0] id_result_src;
    logic [3:0] id_alu_control;

    logic [31:0] ex_pc, ex_pc_plus4;
    logic [31:0] ex_rs1_data, ex_rs2_data, ex_immediate;
    logic [2:0] ex_mem_funct3, ex_branch_funct3;
    logic [4:0] ex_rs1, ex_rs2, ex_rd;
    logic ex_reg_write, ex_mem_read, ex_mem_write;
    logic ex_alu_src, ex_src_a_pc, ex_branch, ex_jump, ex_jalr;
    logic [1:0] ex_result_src;
    logic [3:0] ex_alu_control;

    logic [1:0] forward_a, forward_b;
    logic [31:0] ex_forwarded_rs1, ex_forwarded_rs2, ex_alu_result;
    logic ex_zero;
    logic branch_taken;
    logic [31:0] branch_target, pc_redirect_target;
    logic pc_redirect;

    logic [31:0] mem_alu_result, mem_rs2_data, mem_pc_plus4, mem_immediate;
    logic [2:0] mem_funct3;
    logic [4:0] mem_rd;
    logic mem_reg_write, mem_mem_read, mem_mem_write;
    logic [1:0] mem_result_src;
    logic [31:0] mem_read_data, mem_forward_data;

    logic [31:0] wb_alu_result, wb_read_data, wb_pc_plus4, wb_immediate;
    logic [4:0] wb_rd;
    logic wb_reg_write;
    logic [1:0] wb_result_src;
    logic [31:0] wb_data;

    logic hazard_pc_stall, hazard_if_id_stall, hazard_id_ex_flush;
    logic pc_stall, if_id_stall, if_id_flush, id_ex_flush;

    instruction_fetch #(.IMEM_DEPTH(IMEM_DEPTH)) fetch (
        .clk(clk),
        .rst(rst),
        .stall(pc_stall),
        .redirect(pc_redirect),
        .redirect_target(pc_redirect_target),
        .pc(current_pc),
        .pc_plus4(if_pc_plus4),
        .instruction(if_instruction)
    );

    if_id_register if_id (
        .clk(clk),
        .rst(rst),
        .stall(if_id_stall),
        .flush(if_id_flush),
        .if_pc(current_pc),
        .if_pc_plus4(if_pc_plus4),
        .if_instruction(if_instruction),
        .id_pc(id_pc),
        .id_pc_plus4(id_pc_plus4),
        .id_instruction(id_instruction)
    );

    instruction_decode decode (
        .clk(clk),
        .rst(rst),
        .id_pc(id_pc),
        .id_pc_plus4(id_pc_plus4),
        .id_instruction(id_instruction),
        .wb_reg_write(wb_reg_write),
        .wb_rd(wb_rd),
        .wb_data(wb_data),
        .rs1_data(id_rs1_data),
        .rs2_data(id_rs2_data),
        .rs1(id_rs1),
        .rs2(id_rs2),
        .rd(id_rd),
        .immediate(id_immediate),
        .mem_funct3(id_mem_funct3),
        .uses_rs1(id_uses_rs1),
        .uses_rs2(id_uses_rs2),
        .reg_write(id_reg_write),
        .mem_read(id_mem_read),
        .mem_write(id_mem_write),
        .alu_src(id_alu_src),
        .src_a_pc(id_src_a_pc),
        .branch(id_branch),
        .jump(id_jump),
        .jalr(id_jalr),
        .result_src(id_result_src),
        .alu_control(id_alu_control),
        .branch_funct3(id_branch_funct3),
        .illegal(illegal_instruction)
    );

    hazard_detection_unit hazard_detection (
        .id_ex_mem_read(ex_mem_read),
        .id_ex_rd(ex_rd),
        .if_id_rs1(id_rs1),
        .if_id_rs2(id_rs2),
        .if_id_uses_rs1(id_uses_rs1),
        .if_id_uses_rs2(id_uses_rs2),
        .pc_stall(hazard_pc_stall),
        .if_id_stall(hazard_if_id_stall),
        .id_ex_flush(hazard_id_ex_flush)
    );

    pipeline_control control (
        .load_use_hazard(hazard_id_ex_flush),
        .redirect(pc_redirect),
        .pc_stall(pc_stall),
        .if_id_stall(if_id_stall),
        .if_id_flush(if_id_flush),
        .id_ex_flush(id_ex_flush)
    );

    assign load_use_stall = pc_stall;

    id_ex_register id_ex (
        .clk(clk),
        .rst(rst),
        .stall(1'b0),
        .flush(id_ex_flush),
        .id_pc(id_pc),
        .id_pc_plus4(id_pc_plus4),
        .id_rs1_data(id_rs1_data),
        .id_rs2_data(id_rs2_data),
        .id_immediate(id_immediate),
        .id_funct3(id_mem_funct3),
        .id_rs1(id_rs1),
        .id_rs2(id_rs2),
        .id_rd(id_rd),
        .id_reg_write(id_reg_write),
        .id_mem_read(id_mem_read),
        .id_mem_write(id_mem_write),
        .id_alu_src(id_alu_src),
        .id_src_a_pc(id_src_a_pc),
        .id_branch(id_branch),
        .id_jump(id_jump),
        .id_jalr(id_jalr),
        .id_result_src(id_result_src),
        .id_alu_control(id_alu_control),
        .id_branch_funct3(id_branch_funct3),
        .ex_pc(ex_pc),
        .ex_pc_plus4(ex_pc_plus4),
        .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data),
        .ex_immediate(ex_immediate),
        .ex_funct3(ex_mem_funct3),
        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),
        .ex_rd(ex_rd),
        .ex_reg_write(ex_reg_write),
        .ex_mem_read(ex_mem_read),
        .ex_mem_write(ex_mem_write),
        .ex_alu_src(ex_alu_src),
        .ex_src_a_pc(ex_src_a_pc),
        .ex_branch(ex_branch),
        .ex_jump(ex_jump),
        .ex_jalr(ex_jalr),
        .ex_result_src(ex_result_src),
        .ex_alu_control(ex_alu_control),
        .ex_branch_funct3(ex_branch_funct3)
    );

    forwarding_unit forwarding (
        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),
        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),
        .wb_rd(wb_rd),
        .wb_reg_write(wb_reg_write),
        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    execute_stage_forwarded execute (
        .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data),
        .ex_pc(ex_pc),
        .ex_immediate(ex_immediate),
        .ex_src_a_pc(ex_src_a_pc),
        .ex_alu_src(ex_alu_src),
        .ex_alu_control(ex_alu_control),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .ex_mem_forward_data(mem_forward_data),
        .mem_wb_forward_data(wb_data),
        .forwarded_rs1(ex_forwarded_rs1),
        .forwarded_rs2(ex_forwarded_rs2),
        .alu_result(ex_alu_result),
        .zero(ex_zero)
    );

    branch_execution branch_control (
        .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data),
        .ex_pc(ex_pc),
        .ex_immediate(ex_immediate),
        .ex_branch_funct3(ex_branch_funct3),
        .ex_branch(ex_branch),
        .ex_jump(ex_jump),
        .ex_jalr(ex_jalr),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .ex_mem_forward_data(mem_forward_data),
        .mem_wb_forward_data(wb_data),
        .branch_taken(branch_taken),
        .branch_target(branch_target),
        .pc_redirect(pc_redirect),
        .pc_redirect_target(pc_redirect_target)
    );

    assign redirect_taken = pc_redirect;

    ex_mem_register ex_mem (
        .clk(clk),
        .rst(rst),
        .stall(1'b0),
        .flush(1'b0),
        .ex_alu_result(ex_alu_result),
        .ex_rs2_data(ex_forwarded_rs2),
        .ex_pc_plus4(ex_pc_plus4),
        .ex_immediate(ex_immediate),
        .ex_funct3(ex_mem_funct3),
        .ex_rd(ex_rd),
        .ex_reg_write(ex_reg_write),
        .ex_mem_read(ex_mem_read),
        .ex_mem_write(ex_mem_write),
        .ex_result_src(ex_result_src),
        .mem_alu_result(mem_alu_result),
        .mem_rs2_data(mem_rs2_data),
        .mem_pc_plus4(mem_pc_plus4),
        .mem_immediate(mem_immediate),
        .mem_funct3(mem_funct3),
        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),
        .mem_mem_write(mem_mem_write),
        .mem_result_src(mem_result_src)
    );

    memory_stage #(.DMEM_DEPTH(DMEM_DEPTH)) memory_stage_inst (
        .clk(clk),
        .rst(rst),
        .mem_read(mem_mem_read),
        .mem_write(mem_mem_write),
        .mem_funct3(mem_funct3),
        .mem_alu_result(mem_alu_result),
        .mem_rs2_data(mem_rs2_data),
        .mem_pc_plus4(mem_pc_plus4),
        .mem_immediate(mem_immediate),
        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_result_src(mem_result_src),
        .mem_read_data(mem_read_data),
        .mem_byte_write_enable(mem_byte_write_enable),
        .mem_misaligned(mem_misaligned),
        .mem_out_of_bounds(mem_out_of_bounds),
        .mem_access_fault(mem_access_fault),
        .mem_forward_data(mem_forward_data),
        .wb_alu_result(wb_alu_result),
        .wb_read_data(wb_read_data),
        .wb_pc_plus4(wb_pc_plus4),
        .wb_immediate(wb_immediate),
        .wb_rd(wb_rd),
        .wb_reg_write(wb_reg_write),
        .wb_result_src(wb_result_src)
    );

    writeback_stage writeback (
        .wb_alu_result(wb_alu_result),
        .wb_read_data(wb_read_data),
        .wb_pc_plus4(wb_pc_plus4),
        .wb_immediate(wb_immediate),
        .wb_result_src(wb_result_src),
        .wb_data(wb_data)
    );

endmodule
