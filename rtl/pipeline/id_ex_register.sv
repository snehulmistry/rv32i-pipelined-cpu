
module id_ex_register (
    input logic clk,
    input logic rst,
    input logic stall,
    input logic flush,

    // Data inputs
    input logic [31:0] id_pc,
    input logic [31:0] id_pc_plus4,
    input logic [31:0] id_rs1_data,
    input logic [31:0] id_rs2_data,
    input logic [31:0] id_immediate,
    input logic [2:0] id_funct3,

    // Register addresses
    input logic [4:0] id_rs1,
    input logic [4:0] id_rs2,
    input logic [4:0] id_rd,

    // Control inputs
    input logic id_reg_write,
    input logic id_mem_read,
    input logic id_mem_write,
    input logic id_alu_src,
    input logic id_src_a_pc,
    input logic id_branch,
    input logic id_jump,
    input logic id_jalr,
    input logic [1:0] id_result_src,
    input logic [3:0] id_alu_control,
    input logic [2:0] id_branch_funct3,

    // Data outputs
    output logic [31:0] ex_pc,
    output logic [31:0] ex_pc_plus4,
    output logic [31:0] ex_rs1_data,
    output logic [31:0] ex_rs2_data,
    output logic [31:0] ex_immediate,
    output logic [2:0] ex_funct3,

    // Register addresses
    output logic [4:0] ex_rs1,
    output logic [4:0] ex_rs2,
    output logic [4:0] ex_rd,

    // Control outputs
    output logic ex_reg_write,
    output logic ex_mem_read,
    output logic ex_mem_write,
    output logic ex_alu_src,
    output logic ex_src_a_pc,
    output logic ex_branch,
    output logic ex_jump,
    output logic ex_jalr,
    output logic [1:0] ex_result_src,
    output logic [3:0] ex_alu_control,
    output logic [2:0] ex_branch_funct3
);

    always_ff @(posedge clk) begin
        if (rst || flush) begin
            ex_pc              <= 0;
            ex_pc_plus4        <= 0;
            ex_rs1_data        <= 0;
            ex_rs2_data        <= 0;
            ex_immediate       <= 0;
            ex_funct3          <= 0;

            ex_rs1             <= 0;
            ex_rs2             <= 0;
            ex_rd              <= 0;

            ex_reg_write       <= 0;
            ex_mem_read        <= 0;
            ex_mem_write       <= 0;
            ex_alu_src         <= 0;
            ex_src_a_pc        <= 0;
            ex_branch          <= 0;
            ex_jump            <= 0;
            ex_jalr            <= 0;
            ex_result_src      <= 0;
            ex_alu_control     <= 0;
            ex_branch_funct3   <= 0;
        end
        else if (!stall) begin
            ex_pc              <= id_pc;
            ex_pc_plus4        <= id_pc_plus4;
            ex_rs1_data        <= id_rs1_data;
            ex_rs2_data        <= id_rs2_data;
            ex_immediate       <= id_immediate;
            ex_funct3          <= id_funct3;

            ex_rs1             <= id_rs1;
            ex_rs2             <= id_rs2;
            ex_rd              <= id_rd;

            ex_reg_write       <= id_reg_write;
            ex_mem_read        <= id_mem_read;
            ex_mem_write       <= id_mem_write;
            ex_alu_src          <= id_alu_src;
            ex_src_a_pc        <= id_src_a_pc;
            ex_branch           <= id_branch;
            ex_jump             <= id_jump;
            ex_jalr             <= id_jalr;
            ex_result_src      <= id_result_src;
            ex_alu_control     <= id_alu_control;
            ex_branch_funct3   <= id_branch_funct3;
        end
    end

endmodule
