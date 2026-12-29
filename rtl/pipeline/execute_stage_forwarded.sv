
module execute_stage_forwarded (
    input logic [31:0] ex_rs1_data,
    input logic [31:0] ex_rs2_data,
    input logic [31:0] ex_pc,
    input logic [31:0] ex_immediate,

    input logic ex_src_a_pc,
    input logic ex_alu_src,
    input logic [3:0] ex_alu_control,

    // Forwarding controls
    input logic [1:0] forward_a,
    input logic [1:0] forward_b,

    // These inputs must be the final selected writeback values from their
    // stages (including PC+4/immediate; MEM/WB includes load data).
    input logic [31:0] ex_mem_forward_data,
    input logic [31:0] mem_wb_forward_data,

    output logic [31:0] forwarded_rs1,
    output logic [31:0] forwarded_rs2,
    output logic [31:0] alu_result,
    output logic zero
);

    forwarding_mux operand_forwarding (
        .rs1_data(ex_rs1_data),
        .rs2_data(ex_rs2_data),
        .ex_mem_result(ex_mem_forward_data),
        .mem_wb_result(mem_wb_forward_data),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .forwarded_a(forwarded_rs1),
        .forwarded_b(forwarded_rs2)
    );

    execute_stage execution (
        .ex_rs1_data(forwarded_rs1),
        .ex_rs2_data(forwarded_rs2),
        .ex_pc(ex_pc),
        .ex_immediate(ex_immediate),
        .ex_src_a_pc(ex_src_a_pc),
        .ex_alu_src(ex_alu_src),
        .ex_alu_control(ex_alu_control),
        .alu_result(alu_result),
        .zero(zero)
    );

endmodule
