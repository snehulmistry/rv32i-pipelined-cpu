
module ex_mem_register (
    input logic clk,
    input logic rst,
    input logic stall,
    input logic flush,

    // Data inputs
    input logic [31:0] ex_alu_result,
    input logic [31:0] ex_rs2_data,
    input logic [31:0] ex_pc_plus4,
    input logic [31:0] ex_immediate,
    input logic [2:0] ex_funct3,

    // Destination register
    input logic [4:0] ex_rd,

    // Control inputs
    input logic ex_reg_write,
    input logic ex_mem_read,
    input logic ex_mem_write,
    input logic [1:0] ex_result_src,

    // Outputs
    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_rs2_data,
    output logic [31:0] mem_pc_plus4,
    output logic [31:0] mem_immediate,
    output logic [2:0] mem_funct3,

    output logic [4:0] mem_rd,

    output logic mem_reg_write,
    output logic mem_mem_read,
    output logic mem_mem_write,
    output logic [1:0] mem_result_src
);

    always_ff @(posedge clk) begin
        if (rst || flush) begin
            mem_alu_result <= 0;
            mem_rs2_data <= 0;
            mem_pc_plus4 <= 0;
            mem_immediate <= 0;
            mem_funct3 <= 0;
            mem_rd <= 0;

            mem_reg_write <= 0;
            mem_mem_read <= 0;
            mem_mem_write <= 0;
            mem_result_src <= 0;
        end
        else if (!stall) begin
            mem_alu_result <= ex_alu_result;
            mem_rs2_data <= ex_rs2_data;
            mem_pc_plus4 <= ex_pc_plus4;
            mem_immediate <= ex_immediate;
            mem_funct3 <= ex_funct3;
            mem_rd <= ex_rd;

            mem_reg_write <= ex_reg_write;
            mem_mem_read <= ex_mem_read;
            mem_mem_write <= ex_mem_write;
            mem_result_src <= ex_result_src;
        end
    end

endmodule
