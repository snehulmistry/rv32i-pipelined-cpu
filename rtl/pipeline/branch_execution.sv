module branch_execution (
    input  logic [31:0] ex_rs1_data,
    input  logic [31:0] ex_rs2_data,
    input  logic [31:0] ex_pc,
    input  logic [31:0] ex_immediate,

    input  logic [2:0]  ex_branch_funct3,
    input  logic        ex_branch,
    input  logic        ex_jump,
    input  logic        ex_jalr,

    input  logic [1:0]  forward_a,
    input  logic [1:0]  forward_b,
    input  logic [31:0] ex_mem_forward_data,
    input  logic [31:0] mem_wb_forward_data,

    output logic        branch_taken,
    output logic [31:0] branch_target,
    output logic        pc_redirect,
    output logic [31:0] pc_redirect_target
);

    logic [31:0] compare_rs1;
    logic [31:0] compare_rs2;
    logic [31:0] jalr_sum;
    logic conditional_taken;

    forwarding_mux operand_forwarding (
        .rs1_data(ex_rs1_data),
        .rs2_data(ex_rs2_data),
        .ex_mem_result(ex_mem_forward_data),
        .mem_wb_result(mem_wb_forward_data),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .forwarded_a(compare_rs1),
        .forwarded_b(compare_rs2)
    );

    branch_unit branch_checker (
        .rs1_data(compare_rs1),
        .rs2_data(compare_rs2),
        .funct3(ex_branch_funct3),
        .branch_taken(conditional_taken)
    );

    always_comb begin
        branch_taken = ex_branch && conditional_taken;
        branch_target = ex_pc + ex_immediate;
        jalr_sum = compare_rs1 + ex_immediate;

        pc_redirect = branch_taken || ex_jump;
        if (ex_jalr)
            pc_redirect_target = {jalr_sum[31:1], 1'b0};
        else
            pc_redirect_target = branch_target;
    end

endmodule
