module if_id_register (
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        flush,

    input  logic [31:0] if_pc,
    input  logic [31:0] if_pc_plus4,
    input  logic [31:0] if_instruction,

    output logic [31:0] id_pc,
    output logic [31:0] id_pc_plus4,
    output logic [31:0] id_instruction
);

    localparam logic [31:0] NOP = 32'h00000013;

    // Reset and flush insert an inert instruction. Stall holds the current
    // instruction so the decode stage can retry it on the following cycle.
    always_ff @(posedge clk) begin
        if (rst || flush) begin
            id_pc          <= 32'b0;
            id_pc_plus4    <= 32'b0;
            id_instruction <= NOP;
        end
        else if (!stall) begin
            id_pc          <= if_pc;
            id_pc_plus4    <= if_pc_plus4;
            id_instruction <= if_instruction;
        end
    end

endmodule
