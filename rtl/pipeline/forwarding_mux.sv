
module forwarding_mux (
    input logic [31:0] rs1_data,
    input logic [31:0] rs2_data,

    input logic [31:0] ex_mem_result,
    input logic [31:0] mem_wb_result,

    input logic [1:0] forward_a,
    input logic [1:0] forward_b,

    output logic [31:0] forwarded_a,
    output logic [31:0] forwarded_b
);

    always_comb begin

        case (forward_a)
            2'b00: forwarded_a = rs1_data;
            2'b10: forwarded_a = ex_mem_result;
            2'b01: forwarded_a = mem_wb_result;
            default: forwarded_a = rs1_data;
        endcase

        case (forward_b)
            2'b00: forwarded_b = rs2_data;
            2'b10: forwarded_b = ex_mem_result;
            2'b01: forwarded_b = mem_wb_result;
            default: forwarded_b = rs2_data;
        endcase

    end

endmodule
