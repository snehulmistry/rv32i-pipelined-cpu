
module execute_stage (
    input  logic [31:0] ex_rs1_data,
    input  logic [31:0] ex_rs2_data,
    input  logic [31:0] ex_pc,
    input  logic [31:0] ex_immediate,

    input  logic        ex_src_a_pc,
    input  logic        ex_alu_src,
    input  logic [3:0]  ex_alu_control,

    output logic [31:0] alu_result,
    output logic        zero
);

    logic [31:0] operand_a;
    logic [31:0] operand_b;

    alu_operand_select operand_selector (
        .rs1_data(ex_rs1_data),
        .rs2_data(ex_rs2_data),
        .pc(ex_pc),
        .immediate(ex_immediate),
        .src_a_pc(ex_src_a_pc),
        .alu_src(ex_alu_src),
        .operand_a(operand_a),
        .operand_b(operand_b)
    );

    alu alu_unit (
        .a(operand_a),
        .b(operand_b),
        .alu_control(ex_alu_control),
        .result(alu_result),
        .zero(zero)
    );

endmodule
