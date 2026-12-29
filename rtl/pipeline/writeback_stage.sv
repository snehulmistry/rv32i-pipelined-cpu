
module writeback_stage (
    input  logic [31:0] wb_alu_result,
    input  logic [31:0] wb_read_data,
    input  logic [31:0] wb_pc_plus4,
    input  logic [31:0] wb_immediate,
    input  logic [1:0]  wb_result_src,

    output logic [31:0] wb_data
);

    always_comb begin
        case (wb_result_src)
            2'b00: wb_data = wb_alu_result;
            2'b01: wb_data = wb_read_data;
            2'b10: wb_data = wb_pc_plus4;
            2'b11: wb_data = wb_immediate;
            default: wb_data = 32'b0;
        endcase
    end

endmodule
