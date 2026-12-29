
module mem_wb_register (
    input logic clk,
    input logic rst,
    input logic stall,
    input logic flush,

    // Data inputs
    input logic [31:0] mem_alu_result,
    input logic [31:0] mem_read_data,
    input logic [31:0] mem_pc_plus4,
    input logic [31:0] mem_immediate,

    // Destination register
    input logic [4:0] mem_rd,

    // Control inputs
    input logic mem_reg_write,
    input logic [1:0] mem_result_src,

    // Data outputs
    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_read_data,
    output logic [31:0] wb_pc_plus4,
    output logic [31:0] wb_immediate,

    // Destination register
    output logic [4:0] wb_rd,

    // Control outputs
    output logic wb_reg_write,
    output logic [1:0] wb_result_src
);

    always_ff @(posedge clk) begin
        if (rst || flush) begin
            wb_alu_result <= 0;
            wb_read_data <= 0;
            wb_pc_plus4 <= 0;
            wb_immediate <= 0;
            wb_rd <= 0;
            wb_reg_write <= 0;
            wb_result_src <= 0;
        end
        else if (!stall) begin
            wb_alu_result <= mem_alu_result;
            wb_read_data <= mem_read_data;
            wb_pc_plus4 <= mem_pc_plus4;
            wb_immediate <= mem_immediate;
            wb_rd <= mem_rd;
            wb_reg_write <= mem_reg_write;
            wb_result_src <= mem_result_src;
        end
    end

endmodule
