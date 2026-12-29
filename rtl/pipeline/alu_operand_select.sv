
module alu_operand_select (
    input  logic [31:0] rs1_data,
    input  logic [31:0] rs2_data,
    input  logic [31:0] pc,
    input  logic [31:0] immediate,

    input  logic        src_a_pc,
    input  logic        alu_src,

    output logic [31:0] operand_a,
    output logic [31:0] operand_b
);

    always_comb begin
        operand_a = src_a_pc ? pc : rs1_data;
        operand_b = alu_src  ? immediate : rs2_data;
    end

endmodule
