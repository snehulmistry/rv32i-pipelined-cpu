
module instruction_decode (
    input  logic        clk,
    input  logic        rst,

    input  logic [31:0] id_pc,
    input  logic [31:0] id_pc_plus4,
    input  logic [31:0] id_instruction,

    // Writeback interface
    input  logic        wb_reg_write,
    input  logic [4:0]  wb_rd,
    input  logic [31:0] wb_data,

    // Register file outputs
    output logic [31:0] rs1_data,
    output logic [31:0] rs2_data,

    // Decoded information
    output logic [4:0]  rs1,
    output logic [4:0]  rs2,
    output logic [4:0]  rd,
    output logic [31:0] immediate,
    output logic [2:0]  mem_funct3,
    output logic        uses_rs1,
    output logic        uses_rs2,

    // Control signals
    output logic        reg_write,
    output logic        mem_read,
    output logic        mem_write,
    output logic        alu_src,
    output logic        src_a_pc,
    output logic        branch,
    output logic        jump,
    output logic        jalr,
    output logic [1:0]  result_src,
    output logic [3:0]  alu_control,
    output logic [2:0]  branch_funct3,
    output logic        illegal
);

    logic [2:0] imm_sel;

    assign rs1 = id_instruction[19:15];
    assign rs2 = id_instruction[24:20];
    assign rd  = id_instruction[11:7];
    assign mem_funct3 = id_instruction[14:12];

    always_comb begin
        uses_rs1 = 1'b0;
        uses_rs2 = 1'b0;
        case (id_instruction[6:0])
            7'b0110011: begin // Register-register ALU
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end
            7'b0010011, // Immediate ALU
            7'b0000011, // Loads
            7'b1100111: // JALR
                uses_rs1 = 1'b1;
            7'b0100011, // Stores
            7'b1100011: begin // Conditional branches
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end
            default: begin
                uses_rs1 = 1'b0;
                uses_rs2 = 1'b0;
            end
        endcase
    end

    control_unit control (
        .instruction(id_instruction),
        .reg_write(reg_write),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .alu_src(alu_src),
        .src_a_pc(src_a_pc),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .result_src(result_src),
        .imm_sel(imm_sel),
        .alu_control(alu_control),
        .branch_funct3(branch_funct3),
        .illegal(illegal)
    );

    register_file rf (
        .clk(clk),
        .rst(rst),
        .rs1_addr(rs1),
        .rs2_addr(rs2),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .rd_addr(wb_rd),
        .rd_data(wb_data),
        .reg_write(wb_reg_write)
    );

    imm_gen immediate_generator (
        .instruction(id_instruction),
        .imm_sel(imm_sel),
        .immediate(immediate)
    );

endmodule
