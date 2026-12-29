
module program_counter (

    input logic clk,
    input logic rst,

    input logic stall,
    input logic redirect,

    input logic [31:0] redirect_target,

    output logic [31:0] pc,
    output logic [31:0] pc_plus4

);

    always_ff @(posedge clk) begin

        if (rst)
            pc <= 32'b0;

        // A resolved control transfer must win over a simultaneous front-end
        // stall; otherwise the wrong-path PC would be retained.
        else if (redirect)
            pc <= redirect_target;

        else if (!stall)
            pc <= pc + 32'd4;

    end

    assign pc_plus4 = pc + 32'd4;

endmodule
