
module control_unit (

    input logic [31:0] instruction,

    output logic reg_write,
    output logic mem_read,
    output logic mem_write,
    output logic alu_src,
    output logic src_a_pc,

    output logic branch,
    output logic jump,
    output logic jalr,

    output logic [1:0] result_src,
    output logic [2:0] imm_sel,
    output logic [3:0] alu_control,
    output logic [2:0] branch_funct3,

    output logic illegal

);

    // Opcodes
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_IMM    = 7'b0010011;
    localparam OP_REG    = 7'b0110011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;

    // ALU operations
    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b0001;
    localparam ALU_AND  = 4'b0010;
    localparam ALU_OR   = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SLL  = 4'b0101;
    localparam ALU_SRL  = 4'b0110;
    localparam ALU_SRA  = 4'b0111;
    localparam ALU_SLT  = 4'b1000;
    localparam ALU_SLTU = 4'b1001;

    // Writeback selection
    // 00 = ALU
    // 01 = Memory
    // 10 = PC + 4
    // 11 = Immediate

    always_comb begin

        // Safe defaults
        reg_write = 0;
        mem_read = 0;
        mem_write = 0;
        alu_src = 0;
        src_a_pc = 0;

        branch = 0;
        jump = 0;
        jalr = 0;

        result_src = 2'b00;
        imm_sel = 3'b000;
        alu_control = ALU_ADD;
        branch_funct3 = 3'b000;

        illegal = 0;

        case (instruction[6:0])

            // R-TYPE
            OP_REG: begin

                reg_write = 1;

                case ({instruction[31:25],
                       instruction[14:12]})

                    {7'b0000000, 3'b000}:
                        alu_control = ALU_ADD;

                    {7'b0100000, 3'b000}:
                        alu_control = ALU_SUB;

                    {7'b0000000, 3'b111}:
                        alu_control = ALU_AND;

                    {7'b0000000, 3'b110}:
                        alu_control = ALU_OR;

                    {7'b0000000, 3'b100}:
                        alu_control = ALU_XOR;

                    {7'b0000000, 3'b001}:
                        alu_control = ALU_SLL;

                    {7'b0000000, 3'b101}:
                        alu_control = ALU_SRL;

                    {7'b0100000, 3'b101}:
                        alu_control = ALU_SRA;

                    {7'b0000000, 3'b010}:
                        alu_control = ALU_SLT;

                    {7'b0000000, 3'b011}:
                        alu_control = ALU_SLTU;

                    default: begin
                        reg_write = 0;
                        illegal = 1;
                    end

                endcase

            end

            // I-TYPE ALU
            OP_IMM: begin

                reg_write = 1;
                alu_src = 1;
                imm_sel = 3'b000;

                case (instruction[14:12])

                    3'b000: alu_control = ALU_ADD;
                    3'b010: alu_control = ALU_SLT;
                    3'b011: alu_control = ALU_SLTU;
                    3'b100: alu_control = ALU_XOR;
                    3'b110: alu_control = ALU_OR;
                    3'b111: alu_control = ALU_AND;
                    3'b001: begin
                        if (instruction[31:25] == 7'b0000000)
                            alu_control = ALU_SLL;
                        else begin
                            reg_write = 0;
                            illegal = 1;
                        end
                    end

                    3'b101: begin
                        case (instruction[31:25])
                            7'b0000000: alu_control = ALU_SRL;
                            7'b0100000: alu_control = ALU_SRA;
                            default: begin
                                reg_write = 0;
                                illegal = 1;
                            end
                        endcase
                    end

                    default: begin
                        reg_write = 0;
                        illegal = 1;
                    end

                endcase

            end

            // LOAD
            OP_LOAD: begin

                case (instruction[14:12])
                    3'b000, 3'b001, 3'b010,
                    3'b100, 3'b101: begin
                        reg_write = 1;
                        mem_read = 1;
                        alu_src = 1;
                        imm_sel = 3'b000;
                        result_src = 2'b01;
                    end

                    default: illegal = 1;
                endcase

            end

            // STORE
            OP_STORE: begin

                case (instruction[14:12])

                    3'b000, 3'b001, 3'b010: begin
                        mem_write = 1;
                        alu_src = 1;
                        imm_sel = 3'b001;
                    end

                    default: illegal = 1;

                endcase

            end

            // BRANCH
            OP_BRANCH: begin

                case (instruction[14:12])

                    3'b000, 3'b001,
                    3'b100, 3'b101,
                    3'b110, 3'b111: begin

                        branch = 1;
                        imm_sel = 3'b010;
                        branch_funct3 = instruction[14:12];

                    end

                    default: illegal = 1;

                endcase

            end

            // JAL
            OP_JAL: begin

                reg_write = 1;
                jump = 1;
                imm_sel = 3'b100;
                result_src = 2'b10;

            end

            // JALR
            OP_JALR: begin

                if (instruction[14:12] == 3'b000) begin
                    reg_write = 1;
                    jump = 1;
                    jalr = 1;
                    alu_src = 1;
                    imm_sel = 3'b000;
                    result_src = 2'b10;
                end
                else begin
                    illegal = 1;
                end

            end

            // LUI
            OP_LUI: begin

                reg_write = 1;
                imm_sel = 3'b011;
                result_src = 2'b11;

            end

            // AUIPC
            OP_AUIPC: begin

                reg_write = 1;
                src_a_pc = 1;
                alu_src = 1;
                imm_sel = 3'b011;

            end

            default: begin
                illegal = 1;
            end

        endcase

    end

endmodule
