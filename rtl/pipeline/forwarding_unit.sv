
module forwarding_unit (
    input logic [4:0] ex_rs1,
    input logic [4:0] ex_rs2,

    input logic [4:0] mem_rd,
    input logic       mem_reg_write,
    input logic       mem_mem_read,

    input logic [4:0] wb_rd,
    input logic       wb_reg_write,

    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);

    always_comb begin
        forward_a = 2'b00;
        forward_b = 2'b00;

        // Forward operand A
        if (mem_reg_write &&
            !mem_mem_read &&
            (mem_rd != 5'd0) &&
            (mem_rd == ex_rs1))
            forward_a = 2'b10;

        else if (wb_reg_write &&
                 (wb_rd != 5'd0) &&
                 (wb_rd == ex_rs1))
            forward_a = 2'b01;

        // Forward operand B
        if (mem_reg_write &&
            !mem_mem_read &&
            (mem_rd != 5'd0) &&
            (mem_rd == ex_rs2))
            forward_b = 2'b10;

        else if (wb_reg_write &&
                 (wb_rd != 5'd0) &&
                 (wb_rd == ex_rs2))
            forward_b = 2'b01;
    end

endmodule
