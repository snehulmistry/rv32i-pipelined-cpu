module tb_rv32i_architecture;

    logic clk = 1'b0;
    logic rst;
    logic [31:0] current_pc;
    logic mem_access_fault, mem_misaligned, mem_out_of_bounds;
    logic [3:0] mem_byte_write_enable;
    logic illegal_instruction, load_use_stall, redirect_taken;

    integer passed = 0;
    integer failed = 0;
    integer i;
    integer stalls_seen = 0;
    integer faults_seen = 0;
    integer misaligned_seen = 0;
    integer out_of_bounds_seen = 0;
    string vcd_file;

    logic [9:0] r_coverage = 10'b0;
    logic [8:0] i_coverage = 9'b0;
    logic [4:0] load_coverage = 5'b0;
    logic [2:0] store_coverage = 3'b0;
    logic [5:0] branch_coverage = 6'b0;
    logic [3:0] other_coverage = 4'b0;

    localparam logic [31:0] NOP = 32'h00000013;

    rv32i_cpu #(.IMEM_DEPTH(128), .DMEM_DEPTH(16)) dut (
        .clk(clk), .rst(rst), .current_pc(current_pc),
        .mem_access_fault(mem_access_fault),
        .mem_misaligned(mem_misaligned),
        .mem_out_of_bounds(mem_out_of_bounds),
        .mem_byte_write_enable(mem_byte_write_enable),
        .illegal_instruction(illegal_instruction),
        .load_use_stall(load_use_stall),
        .redirect_taken(redirect_taken)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!rst) begin
            if (load_use_stall)
                stalls_seen = stalls_seen + 1;
            if (mem_access_fault)
                faults_seen = faults_seen + 1;
            if (mem_misaligned)
                misaligned_seen = misaligned_seen + 1;
            if (mem_out_of_bounds)
                out_of_bounds_seen = out_of_bounds_seen + 1;

            // Count instructions accepted into ID/EX. Redirected and stalled
            // wrong-path/bubble instructions are excluded by id_ex_flush.
            if (!dut.id_ex_flush && dut.id_instruction != NOP) begin
                case (dut.id_instruction[6:0])
                    7'h33: begin
                        case (dut.id_instruction[14:12])
                            3'b000: begin
                                if (dut.id_instruction[31:25] == 7'h20)
                                    r_coverage[1] = 1'b1; // SUB
                                else if (dut.id_instruction[31:25] == 7'h00)
                                    r_coverage[0] = 1'b1; // ADD
                            end
                            3'b111: r_coverage[2] = 1'b1; // AND
                            3'b110: r_coverage[3] = 1'b1; // OR
                            3'b100: r_coverage[4] = 1'b1; // XOR
                            3'b001: r_coverage[5] = 1'b1; // SLL
                            3'b101: begin
                                if (dut.id_instruction[31:25] == 7'h20)
                                    r_coverage[7] = 1'b1; // SRA
                                else if (dut.id_instruction[31:25] == 7'h00)
                                    r_coverage[6] = 1'b1; // SRL
                            end
                            3'b010: r_coverage[8] = 1'b1; // SLT
                            3'b011: r_coverage[9] = 1'b1; // SLTU
                            default: ;
                        endcase
                    end
                    7'h13: begin
                        case (dut.id_instruction[14:12])
                            3'b000: i_coverage[0] = 1'b1; // ADDI
                            3'b010: i_coverage[1] = 1'b1; // SLTI
                            3'b011: i_coverage[2] = 1'b1; // SLTIU
                            3'b100: i_coverage[3] = 1'b1; // XORI
                            3'b110: i_coverage[4] = 1'b1; // ORI
                            3'b111: i_coverage[5] = 1'b1; // ANDI
                            3'b001: i_coverage[6] = 1'b1; // SLLI
                            3'b101: begin
                                if (dut.id_instruction[31:25] == 7'h20)
                                    i_coverage[8] = 1'b1; // SRAI
                                else if (dut.id_instruction[31:25] == 7'h00)
                                    i_coverage[7] = 1'b1; // SRLI
                            end
                            default: ;
                        endcase
                    end
                    7'h03: begin
                        case (dut.id_instruction[14:12])
                            3'b000: load_coverage[0] = 1'b1; // LB
                            3'b001: load_coverage[1] = 1'b1; // LH
                            3'b010: load_coverage[2] = 1'b1; // LW
                            3'b100: load_coverage[3] = 1'b1; // LBU
                            3'b101: load_coverage[4] = 1'b1; // LHU
                            default: ;
                        endcase
                    end
                    7'h23: begin
                        case (dut.id_instruction[14:12])
                            3'b000: store_coverage[0] = 1'b1; // SB
                            3'b001: store_coverage[1] = 1'b1; // SH
                            3'b010: store_coverage[2] = 1'b1; // SW
                            default: ;
                        endcase
                    end
                    7'h63: begin
                        case (dut.id_instruction[14:12])
                            3'b000: branch_coverage[0] = 1'b1; // BEQ
                            3'b001: branch_coverage[1] = 1'b1; // BNE
                            3'b100: branch_coverage[2] = 1'b1; // BLT
                            3'b101: branch_coverage[3] = 1'b1; // BGE
                            3'b110: branch_coverage[4] = 1'b1; // BLTU
                            3'b111: branch_coverage[5] = 1'b1; // BGEU
                            default: ;
                        endcase
                    end
                    7'h37: other_coverage[0] = 1'b1; // LUI
                    7'h17: other_coverage[1] = 1'b1; // AUIPC
                    7'h6F: other_coverage[2] = 1'b1; // JAL
                    7'h67: other_coverage[3] = 1'b1; // JALR
                    default: ;
                endcase
            end
        end
    end

    function automatic logic [31:0] enc_r(
        input logic [6:0] funct7,
        input logic [4:0] rs2,
        input logic [4:0] rs1,
        input logic [2:0] funct3,
        input logic [4:0] rd
    );
        enc_r = {funct7, rs2, rs1, funct3, rd, 7'h33};
    endfunction

    function automatic logic [31:0] enc_i(
        input logic [11:0] imm,
        input logic [4:0] rs1,
        input logic [2:0] funct3,
        input logic [4:0] rd,
        input logic [6:0] opcode
    );
        enc_i = {imm, rs1, funct3, rd, opcode};
    endfunction

    function automatic logic [31:0] enc_s(
        input logic [11:0] imm,
        input logic [4:0] rs2,
        input logic [4:0] rs1,
        input logic [2:0] funct3
    );
        enc_s = {imm[11:5], rs2, rs1, funct3, imm[4:0], 7'h23};
    endfunction

    function automatic logic [31:0] enc_b(
        input logic [12:0] imm,
        input logic [4:0] rs2,
        input logic [4:0] rs1,
        input logic [2:0] funct3
    );
        enc_b = {imm[12], imm[10:5], rs2, rs1, funct3,
                 imm[4:1], imm[11], 7'h63};
    endfunction

    function automatic logic [31:0] enc_u(
        input logic [19:0] imm,
        input logic [4:0] rd,
        input logic [6:0] opcode
    );
        enc_u = {imm, rd, opcode};
    endfunction

    function automatic logic [31:0] enc_j(
        input logic [20:0] imm,
        input logic [4:0] rd
    );
        enc_j = {imm[20], imm[10:1], imm[11], imm[19:12], rd, 7'h6F};
    endfunction

    task automatic clear_program;
        begin
            for (i = 0; i < 128; i = i + 1)
                dut.fetch.imem.mem[i] = NOP;
        end
    endtask

    task automatic restart;
        begin
            @(negedge clk);
            rst = 1'b1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition === 1'b1) begin
            $display("PASS: %s", test_name);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: %s", test_name);
            failed = failed + 1;
        end
    endtask

    initial begin
        if ($value$plusargs("vcd=%s", vcd_file)) begin
            $dumpfile(vcd_file);
            $dumpvars(0, dut);
        end

        rst = 1'b1;
        clear_program();

        // R-type ALU coverage, all ten operations.
        dut.fetch.imem.mem[0]  = enc_i(12'hFF9, 0, 3'b000, 1, 7'h13); // addi x1,x0,-7
        dut.fetch.imem.mem[1]  = enc_i(12'h003, 0, 3'b000, 2, 7'h13); // addi x2,x0,3
        dut.fetch.imem.mem[2]  = enc_i(12'h002, 0, 3'b000, 9, 7'h13); // addi x9,x0,2
        dut.fetch.imem.mem[3]  = enc_r(7'h00, 2, 1, 3'b000, 3); // ADD
        dut.fetch.imem.mem[4]  = enc_r(7'h20, 2, 1, 3'b000, 4); // SUB
        dut.fetch.imem.mem[5]  = enc_r(7'h00, 2, 1, 3'b111, 5); // AND
        dut.fetch.imem.mem[6]  = enc_r(7'h00, 2, 1, 3'b110, 6); // OR
        dut.fetch.imem.mem[7]  = enc_r(7'h00, 2, 1, 3'b100, 7); // XOR
        dut.fetch.imem.mem[8]  = enc_r(7'h00, 9, 2, 3'b001, 8); // SLL
        dut.fetch.imem.mem[9]  = enc_r(7'h00, 9, 1, 3'b101, 10); // SRL
        dut.fetch.imem.mem[10] = enc_r(7'h20, 9, 1, 3'b101, 11); // SRA
        dut.fetch.imem.mem[11] = enc_r(7'h00, 2, 1, 3'b010, 12); // SLT
        dut.fetch.imem.mem[12] = enc_r(7'h00, 2, 1, 3'b011, 13); // SLTU

        // Immediate ALU, shift-immediate, LUI, and AUIPC coverage.
        dut.fetch.imem.mem[13] = enc_i(12'hFFF, 2, 3'b000, 14, 7'h13); // ADDI
        dut.fetch.imem.mem[14] = enc_i(12'h000, 1, 3'b010, 15, 7'h13); // SLTI
        dut.fetch.imem.mem[15] = enc_i(12'hFFF, 1, 3'b011, 16, 7'h13); // SLTIU
        dut.fetch.imem.mem[16] = enc_i(12'h00F, 2, 3'b100, 17, 7'h13); // XORI
        dut.fetch.imem.mem[17] = enc_i(12'h008, 2, 3'b110, 18, 7'h13); // ORI
        dut.fetch.imem.mem[18] = enc_i(12'h0F9, 1, 3'b111, 19, 7'h13); // ANDI
        dut.fetch.imem.mem[19] = enc_i(12'h003, 2, 3'b001, 20, 7'h13); // SLLI
        dut.fetch.imem.mem[20] = enc_i(12'h002, 1, 3'b101, 21, 7'h13); // SRLI
        dut.fetch.imem.mem[21] = enc_i(12'h402, 1, 3'b101, 22, 7'h13); // SRAI
        dut.fetch.imem.mem[22] = enc_u(20'h12345, 23, 7'h37); // LUI
        dut.fetch.imem.mem[23] = enc_u(20'h00001, 24, 7'h17); // AUIPC at PC 92
        dut.fetch.imem.mem[24] = enc_i(12'h063, 0, 3'b000, 0, 7'h13); // attempted x0 write
        dut.fetch.imem.mem[25] = enc_r(7'h00, 2, 0, 3'b000, 25); // x0 dependency

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        repeat (38) @(posedge clk);
        #1;

        check(dut.decode.rf.registers[3] === 32'hFFFFFFFC, "ADD result");
        check(dut.decode.rf.registers[4] === 32'hFFFFFFF6, "SUB result");
        check(dut.decode.rf.registers[5] === 32'h00000001, "AND result");
        check(dut.decode.rf.registers[6] === 32'hFFFFFFFB, "OR result");
        check(dut.decode.rf.registers[7] === 32'hFFFFFFFA, "XOR result");
        check(dut.decode.rf.registers[8] === 32'd12, "SLL result");
        check(dut.decode.rf.registers[10] === 32'h3FFFFFFE, "SRL result");
        check(dut.decode.rf.registers[11] === 32'hFFFFFFFE, "SRA result");
        check(dut.decode.rf.registers[12] === 32'd1, "SLT signed result");
        check(dut.decode.rf.registers[13] === 32'd0, "SLTU unsigned result");
        check(dut.decode.rf.registers[14] === 32'd2, "ADDI result");
        check(dut.decode.rf.registers[15] === 32'd1, "SLTI signed result");
        check(dut.decode.rf.registers[16] === 32'd1, "SLTIU unsigned result");
        check(dut.decode.rf.registers[17] === 32'd12, "XORI result");
        check(dut.decode.rf.registers[18] === 32'd11, "ORI result");
        check(dut.decode.rf.registers[19] === 32'h000000F9, "ANDI result");
        check(dut.decode.rf.registers[20] === 32'd24, "SLLI result");
        check(dut.decode.rf.registers[21] === 32'h3FFFFFFE, "SRLI result");
        check(dut.decode.rf.registers[22] === 32'hFFFFFFFE, "SRAI result");
        check(dut.decode.rf.registers[23] === 32'h12345000, "LUI immediate writeback");
        check(dut.decode.rf.registers[24] === 32'h0000105C, "AUIPC uses instruction PC");
        check(dut.decode.rf.registers[0] === 32'd0 && dut.decode.rf.registers[25] === 32'd3,
              "x0 write is ignored and x0 dependency reads zero");

        // Every supported load/store width and endian lane behavior.
        clear_program();
        dut.fetch.imem.mem[0]  = enc_i(12'hF80, 0, 3'b000, 1, 7'h13); // addi x1,x0,-128
        dut.fetch.imem.mem[1]  = enc_i(12'h123, 0, 3'b000, 2, 7'h13); // addi x2,x0,0x123
        dut.fetch.imem.mem[2]  = enc_s(12'h000, 2, 0, 3'b010); // SW
        dut.fetch.imem.mem[3]  = enc_i(12'h000, 0, 3'b000, 3, 7'h03); // LB
        dut.fetch.imem.mem[4]  = enc_i(12'h000, 0, 3'b100, 4, 7'h03); // LBU
        dut.fetch.imem.mem[5]  = enc_i(12'h000, 0, 3'b001, 5, 7'h03); // LH
        dut.fetch.imem.mem[6]  = enc_i(12'h000, 0, 3'b101, 6, 7'h03); // LHU
        dut.fetch.imem.mem[7]  = enc_i(12'h000, 0, 3'b010, 7, 7'h03); // LW
        dut.fetch.imem.mem[8]  = enc_s(12'h004, 1, 0, 3'b010); // SW negative word
        dut.fetch.imem.mem[9]  = enc_i(12'h007, 0, 3'b000, 8, 7'h03); // LB upper byte
        dut.fetch.imem.mem[10] = enc_i(12'h007, 0, 3'b100, 9, 7'h03); // LBU upper byte
        dut.fetch.imem.mem[11] = enc_i(12'h006, 0, 3'b001, 10, 7'h03); // LH upper half
        dut.fetch.imem.mem[12] = enc_i(12'h006, 0, 3'b101, 11, 7'h03); // LHU upper half
        dut.fetch.imem.mem[13] = enc_i(12'h004, 0, 3'b010, 12, 7'h03); // LW negative word
        dut.fetch.imem.mem[14] = enc_s(12'h008, 0, 0, 3'b010); // SW initialize word 2
        dut.fetch.imem.mem[15] = enc_s(12'h009, 2, 0, 3'b000); // SB lane 1
        dut.fetch.imem.mem[16] = enc_s(12'h00A, 2, 0, 3'b001); // SH upper half
        dut.fetch.imem.mem[17] = enc_s(12'h00B, 2, 0, 3'b000); // SB lane 3
        dut.fetch.imem.mem[18] = enc_i(12'h008, 0, 3'b010, 13, 7'h03); // LW endian check

        restart();
        repeat (30) @(posedge clk);
        #1;
        check(dut.decode.rf.registers[3] === 32'h00000023, "LB positive byte");
        check(dut.decode.rf.registers[4] === 32'h00000023, "LBU zero extension");
        check(dut.decode.rf.registers[5] === 32'h00000123, "LH positive halfword");
        check(dut.decode.rf.registers[6] === 32'h00000123, "LHU zero extension");
        check(dut.decode.rf.registers[7] === 32'h00000123, "LW result");
        check(dut.decode.rf.registers[8] === 32'hFFFFFFFF, "LB sign extension");
        check(dut.decode.rf.registers[9] === 32'h000000FF, "LBU high byte");
        check(dut.decode.rf.registers[10] === 32'hFFFFFFFF, "LH sign extension");
        check(dut.decode.rf.registers[11] === 32'h0000FFFF, "LHU upper half");
        check(dut.decode.rf.registers[12] === 32'hFFFFFF80, "LW negative word");
        check(dut.decode.rf.registers[13] === 32'h23232300, "SB/SH little-endian lane composition");
        check(dut.memory_stage_inst.dmem.mem[0] === 32'h00000123, "SW writes little-endian word 0");
        check(dut.memory_stage_inst.dmem.mem[1] === 32'hFFFFFF80, "SW writes little-endian word 1");
        check(dut.memory_stage_inst.dmem.mem[2] === 32'h23232300, "SB and SH update selected lanes only");

        // Branch matrix, a backward loop, JAL/JALR and wrong-path side effects.
        clear_program();
        dut.fetch.imem.mem[0]  = enc_s(12'h00C, 0, 0, 3'b010); // clear word for wrong-path stores
        dut.fetch.imem.mem[1]  = enc_i(12'hFF9, 0, 3'b000, 1, 7'h13); // -7
        dut.fetch.imem.mem[2]  = enc_i(12'h003, 0, 3'b000, 2, 7'h13); // 3
        dut.fetch.imem.mem[3]  = enc_b(13'd8, 2, 1, 3'b000); // BEQ false
        dut.fetch.imem.mem[4]  = enc_i(12'h02C, 0, 3'b000, 5, 7'h13);
        dut.fetch.imem.mem[5]  = enc_b(13'd8, 2, 1, 3'b001); // BNE true
        dut.fetch.imem.mem[6]  = enc_s(12'h00C, 2, 0, 3'b010); // wrong-path SW
        dut.fetch.imem.mem[7]  = enc_i(12'h007, 0, 3'b000, 6, 7'h13);
        dut.fetch.imem.mem[8]  = enc_b(13'd8, 2, 1, 3'b100); // BLT true
        dut.fetch.imem.mem[9]  = enc_i(12'h063, 0, 3'b000, 7, 7'h13); // wrong path
        dut.fetch.imem.mem[10] = enc_i(12'h00A, 0, 3'b000, 8, 7'h13);
        dut.fetch.imem.mem[11] = enc_b(13'd8, 2, 1, 3'b101); // BGE false
        dut.fetch.imem.mem[12] = enc_i(12'h00C, 0, 3'b000, 9, 7'h13);
        dut.fetch.imem.mem[13] = enc_b(13'd8, 2, 1, 3'b110); // BLTU false
        dut.fetch.imem.mem[14] = enc_i(12'h00E, 0, 3'b000, 10, 7'h13);
        dut.fetch.imem.mem[15] = enc_b(13'd8, 2, 1, 3'b111); // BGEU true
        dut.fetch.imem.mem[16] = enc_i(12'h063, 0, 3'b000, 11, 7'h13); // wrong path
        dut.fetch.imem.mem[17] = enc_i(12'h011, 0, 3'b000, 11, 7'h13);
        dut.fetch.imem.mem[18] = enc_b(13'd8, 1, 1, 3'b001); // BNE false
        dut.fetch.imem.mem[19] = enc_i(12'h013, 0, 3'b000, 12, 7'h13);
        dut.fetch.imem.mem[20] = enc_i(12'h002, 0, 3'b000, 13, 7'h13); // loop count
        dut.fetch.imem.mem[21] = enc_i(12'h000, 0, 3'b000, 14, 7'h13);
        dut.fetch.imem.mem[22] = enc_i(12'h001, 14, 3'b000, 14, 7'h13); // loop body
        dut.fetch.imem.mem[23] = enc_i(12'hFFF, 13, 3'b000, 13, 7'h13); // decrement
        dut.fetch.imem.mem[24] = enc_b(13'h1FF8, 0, 13, 3'b001); // backward BNE
        dut.fetch.imem.mem[25] = enc_i(12'h123, 0, 3'b000, 20, 7'h13);
        dut.fetch.imem.mem[26] = enc_i(12'h000, 0, 3'b010, 19, 7'h03); // LW
        dut.fetch.imem.mem[27] = enc_b(13'd8, 20, 19, 3'b000); // BEQ immediately after LW
        dut.fetch.imem.mem[28] = enc_i(12'h063, 0, 3'b000, 21, 7'h13); // wrong path
        dut.fetch.imem.mem[29] = enc_i(12'h01D, 0, 3'b000, 21, 7'h13);
        dut.fetch.imem.mem[30] = enc_j(21'd8, 22); // JAL forward
        dut.fetch.imem.mem[31] = enc_i(12'h063, 0, 3'b000, 23, 7'h13); // wrong path
        dut.fetch.imem.mem[32] = enc_i(12'h094, 0, 3'b000, 16, 7'h13); // JALR target 148
        dut.fetch.imem.mem[33] = enc_i(12'h000, 16, 3'b000, 17, 7'h67); // JALR
        dut.fetch.imem.mem[34] = enc_i(12'h063, 0, 3'b000, 18, 7'h13); // wrong-path register write
        dut.fetch.imem.mem[35] = enc_s(12'h00C, 2, 0, 3'b010); // wrong-path SW
        dut.fetch.imem.mem[36] = enc_i(12'h062, 0, 3'b000, 19, 7'h13); // wrong-path register write
        dut.fetch.imem.mem[37] = enc_i(12'h025, 0, 3'b000, 24, 7'h13);

        restart();
        repeat (70) @(posedge clk);
        #1;
        check(dut.decode.rf.registers[5] === 32'd44, "Not-taken BEQ executes fall-through");
        check(dut.decode.rf.registers[6] === 32'd7, "Taken BNE reaches target");
        check(dut.decode.rf.registers[7] === 32'd0, "Taken BLT squashes wrong-path write");
        check(dut.decode.rf.registers[8] === 32'd10, "BLT target executes");
        check(dut.decode.rf.registers[9] === 32'd12, "Not-taken BGE executes fall-through");
        check(dut.decode.rf.registers[10] === 32'd14, "Not-taken BLTU executes fall-through");
        check(dut.decode.rf.registers[11] === 32'd17, "BGEU taken target executes");
        check(dut.decode.rf.registers[12] === 32'd19, "Not-taken BNE executes fall-through");
        check(dut.decode.rf.registers[13] === 32'd0 && dut.decode.rf.registers[14] === 32'd2,
              "Backward branch loop executes twice");
        check(dut.decode.rf.registers[19] === 32'h00000123 && dut.decode.rf.registers[20] === 32'h00000123,
              "Branch immediately after load receives loaded value");
        check(dut.decode.rf.registers[21] === 32'd29, "Taken BEQ after load squashes wrong path");
        check(dut.decode.rf.registers[22] === 32'd124, "JAL writes PC+4 link");
        check(dut.decode.rf.registers[23] === 32'd0, "JAL squashes wrong-path write");
        check(dut.decode.rf.registers[16] === 32'd148, "JALR base is forwarded from EX/MEM");
        check(dut.decode.rf.registers[17] === 32'd136, "JALR writes PC+4 link");
        check(dut.decode.rf.registers[18] === 32'd0 && dut.decode.rf.registers[19] === 32'h00000123,
              "JALR squashes wrong-path register writes");
        check(dut.decode.rf.registers[24] === 32'd37, "JALR target executes");
        check(dut.memory_stage_inst.dmem.mem[3] === 32'd0,
              "Wrong-path stores do not modify memory");
        check(stalls_seen > 0, "Load-use stall observed in architectural program");

        // Top-level access fault visibility and no-write behavior.
        clear_program();
        dut.fetch.imem.mem[0] = enc_i(12'h05A, 0, 3'b000, 1, 7'h13);
        dut.fetch.imem.mem[1] = enc_s(12'h000, 1, 0, 3'b010);
        dut.fetch.imem.mem[2] = enc_s(12'h001, 1, 0, 3'b010); // misaligned
        dut.fetch.imem.mem[3] = enc_i(12'h001, 0, 3'b010, 2, 7'h03); // misaligned
        dut.fetch.imem.mem[4] = enc_s(12'h040, 1, 0, 3'b010); // out of bounds
        dut.fetch.imem.mem[5] = enc_i(12'h040, 0, 3'b010, 3, 7'h03); // out of bounds
        restart();
        repeat (18) @(posedge clk);
        #1;
        check(dut.memory_stage_inst.dmem.mem[0] === 32'h0000005A,
              "Faulting stores leave valid memory unchanged");
        check(dut.decode.rf.registers[2] === 32'd0 && dut.decode.rf.registers[3] === 32'd0,
              "Faulting loads return deterministic zero");
        check(faults_seen >= 4 && misaligned_seen >= 2 && out_of_bounds_seen >= 2,
              "Top-level fault, misalignment, and bounds outputs observed");

        $display("\nInstruction coverage:");
        $display("R type   ADD/SUB/AND/OR/XOR/SLL/SRL/SRA/SLT/SLTU = %b", r_coverage);
        $display("Immediate ADDI/SLTI/SLTIU/XORI/ORI/ANDI/SLLI/SRLI/SRAI = %b", i_coverage);
        $display("Loads    LB/LH/LW/LBU/LHU = %b", load_coverage);
        $display("Stores   SB/SH/SW = %b", store_coverage);
        $display("Branches BEQ/BNE/BLT/BGE/BLTU/BGEU = %b", branch_coverage);
        $display("Other    LUI/AUIPC/JAL/JALR = %b", other_coverage);
        check(r_coverage === 10'b1111111111, "All R-type instruction variants executed");
        check(i_coverage === 9'b111111111, "All immediate instruction variants executed");
        check(load_coverage === 5'b11111, "All supported load variants executed");
        check(store_coverage === 3'b111, "All supported store variants executed");
        check(branch_coverage === 6'b111111, "All six conditional branches executed");
        check(other_coverage === 4'b1111, "LUI, AUIPC, JAL, and JALR executed");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");
        $finish;
    end

endmodule
