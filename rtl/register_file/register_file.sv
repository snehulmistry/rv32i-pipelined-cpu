module register_file(
    input logic clk,rst,

    //Write Part
    input logic reg_write,
    input logic [4:0] rd_addr,
    input logic [31:0] rd_data,

    //Read Part
    input logic [4:0] rs1_addr,rs2_addr,

    output logic [31:0] rs1_data,rs2_data

);

logic [31:0] registers [31:0];
integer i;

// Synchronous reset and write
always_ff @(posedge clk) begin

    if (rst) begin
        for (i = 0; i < 32; i = i + 1) begin
            registers[i] <= 32'b0;
        end
    end

    else if (reg_write && rd_addr != 5'd0) begin
        registers[rd_addr] <= rd_data;
    end

end

//Asynchronous read parts
always_comb begin
    if (rs1_addr == 5'd0)
        rs1_data = 32'b0;
    else if (!rst && reg_write && (rd_addr == rs1_addr))
        rs1_data = rd_data;
    else
        rs1_data = registers[rs1_addr];

    if (rs2_addr == 5'd0)
        rs2_data = 32'b0;
    else if (!rst && reg_write && (rd_addr == rs2_addr))
        rs2_data = rd_data;
    else
        rs2_data = registers[rs2_addr];
end
endmodule
