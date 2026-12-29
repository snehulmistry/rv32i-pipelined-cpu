
module instruction_fetch #(
    parameter IMEM_DEPTH = 256
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        redirect,
    input  logic [31:0] redirect_target,

    output logic [31:0] pc,
    output logic [31:0] pc_plus4,
    output logic [31:0] instruction
);

    program_counter pc_unit (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .redirect(redirect),
        .redirect_target(redirect_target),
        .pc(pc),
        .pc_plus4(pc_plus4)
    );

    instruction_memory #(
        .DEPTH(IMEM_DEPTH)
    ) imem (
        .addr(pc),
        .instruction(instruction)
    );

endmodule
