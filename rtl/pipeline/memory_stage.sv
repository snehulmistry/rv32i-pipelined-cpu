
module memory_stage #(
    parameter DMEM_DEPTH = 256
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        mem_read,
    input  logic        mem_write,
    input  logic [2:0]  mem_funct3,

    input  logic [31:0] mem_alu_result,
    input  logic [31:0] mem_rs2_data,
    input  logic [31:0] mem_pc_plus4,
    input  logic [31:0] mem_immediate,
    input  logic [4:0]  mem_rd,
    input  logic        mem_reg_write,
    input  logic [1:0]  mem_result_src,

    output logic [31:0] mem_read_data,
    output logic [3:0]  mem_byte_write_enable,
    output logic        mem_misaligned,
    output logic        mem_out_of_bounds,
    output logic        mem_access_fault,
    output logic [31:0] mem_forward_data,

    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_read_data,
    output logic [31:0] wb_pc_plus4,
    output logic [31:0] wb_immediate,
    output logic [4:0]  wb_rd,
    output logic        wb_reg_write,
    output logic [1:0]  wb_result_src
);

    data_memory #(
        .DEPTH(DMEM_DEPTH)
    ) dmem (
        .clk(clk),
        .mem_read(mem_read && !rst),
        .mem_write(mem_write && !rst),
        .access_funct3(mem_funct3),
        .addr(mem_alu_result),
        .write_data(mem_rs2_data),
        .read_data(mem_read_data),
        .byte_write_enable(mem_byte_write_enable),
        .misaligned(mem_misaligned),
        .out_of_bounds(mem_out_of_bounds),
        .access_fault(mem_access_fault)
    );

    // Forward the final selected result for non-load producers. The
    // forwarding unit separately blocks EX/MEM loads until MEM/WB.
    writeback_stage mem_forward_select (
        .wb_alu_result(mem_alu_result),
        .wb_read_data(mem_read_data),
        .wb_pc_plus4(mem_pc_plus4),
        .wb_immediate(mem_immediate),
        .wb_result_src(mem_result_src),
        .wb_data(mem_forward_data)
    );

    mem_wb_register mem_wb (
        .clk(clk),
        .rst(rst),
        .stall(1'b0),
        .flush(1'b0),

        .mem_alu_result(mem_alu_result),
        .mem_read_data(mem_read_data),
        .mem_pc_plus4(mem_pc_plus4),
        .mem_immediate(mem_immediate),
        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_result_src(mem_result_src),

        .wb_alu_result(wb_alu_result),
        .wb_read_data(wb_read_data),
        .wb_pc_plus4(wb_pc_plus4),
        .wb_immediate(wb_immediate),
        .wb_rd(wb_rd),
        .wb_reg_write(wb_reg_write),
        .wb_result_src(wb_result_src)
    );

endmodule
