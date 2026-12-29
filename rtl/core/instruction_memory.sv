
module instruction_memory #(
    parameter DEPTH = 256
)(
    input  logic [31:0] addr,
    output logic [31:0] instruction
);

    logic [31:0] mem [0:DEPTH-1];

    // Word-aligned instruction addressing
    assign instruction = mem[addr[31:2]];

endmodule
