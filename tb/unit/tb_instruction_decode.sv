
module tb_instruction_decode;

    logic clk = 0;
    logic rst;

    logic [31:0] id_pc, id_pc_plus4, id_instruction;

    logic wb_reg_write;
    logic [4:0] wb_rd;
    logic [31:0] wb_data;

    logic [31:0] rs1_data, rs2_data;
    logic [4:0] rs1, rs2, rd;
    logic [31:0] immediate;
    logic [2:0] mem_funct3;
    logic uses_rs1, uses_rs2;

    logic reg_write, mem_read, mem_write;
    logic alu_src, src_a_pc, branch, jump, jalr;
    logic [1:0] result_src;
    logic [3:0] alu_control;
    logic [2:0] branch_funct3;
    logic illegal;

    int passed = 0;
    int failed = 0;

    instruction_decode dut (.*);

    always #5 clk = ~clk;

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition === 1'b1) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s", test_name);
            failed++;
        end
    endtask

    initial begin
        rst = 1;
        id_pc = 0;
        id_pc_plus4 = 4;
        id_instruction = 0;
        wb_reg_write = 0;
        wb_rd = 0;
        wb_data = 0;

        @(posedge clk);
        #1;
        rst = 0;

        // Write x1 = 5
        @(negedge clk);
        wb_reg_write = 1;
        wb_rd = 1;
        wb_data = 32'd5;

        @(posedge clk);
        #1;

        // Write x2 = 10
        @(negedge clk);
        wb_rd = 2;
        wb_data = 32'd10;

        @(posedge clk);
        #1;

        // Read x1 and x2 using ADD x3, x1, x2
        @(negedge clk);
        wb_reg_write = 0;
        id_instruction = 32'h002081B3;

        #1;
        check(rs1 == 1 && rs2 == 2 && rd == 3,
              "Register address extraction");
        check(rs1_data == 5 && rs2_data == 10,
              "Register file read ports");
        check(reg_write && !mem_read && !mem_write,
              "R-type control signals");
        check(uses_rs1 && uses_rs2,
              "R-type source-use decode");
        check(alu_control == 4'd0,
              "ADD ALU control");
        // The immediate bus is unused for R-type instructions, so its value
        // is not part of the R-type decode contract.

        // ADDI x4, x1, 7
        id_instruction = 32'h00708213;
        #1;
        check(rs1 == 1 && rd == 4,
              "I-type register extraction");
        check(immediate == 32'd7,
              "I-type immediate generation");
        check(alu_src && reg_write,
              "ADDI control signals");
        check(uses_rs1 && !uses_rs2,
              "ADDI ignores immediate bits in rs2 field");

        // LW x5, 8(x1)
        id_instruction = 32'h0080A283;
        #1;
        check(mem_read && reg_write && alu_src,
              "Load control signals");
        check(uses_rs1 && !uses_rs2,
              "Load uses only rs1");
        check(immediate == 32'd8,
              "Load immediate");

        // SW x2, 12(x1)
        id_instruction = 32'h0020A623;
        #1;
        check(mem_write && !reg_write,
              "Store control signals");
        check(uses_rs1 && uses_rs2,
              "Store source-use decode");
        check(immediate == 32'd12,
              "Store immediate");

        // BEQ x1, x2, +8
        id_instruction = 32'h00208463;
        #1;
        check(branch && branch_funct3 == 3'b000,
              "Branch control signals");
        check(uses_rs1 && uses_rs2,
              "Branch source-use decode");
        check(immediate == 32'd8,
              "Branch immediate");

        // Invalid opcode
        id_instruction = 32'hFFFFFFFF;
        #1;
        check(illegal,
              "Illegal instruction detection");

        id_instruction = 32'h000080E7; // JALR x1, 0(x1)
        #1;
        check(jump && jalr && uses_rs1 && !uses_rs2,
              "JALR control and source-use decode");

        id_instruction = 32'h008000EF; // JAL x1, 8
        #1;
        check(jump && !jalr && !uses_rs1 && !uses_rs2,
              "JAL has no register source dependency");

        id_instruction = 32'h123450B7; // LUI x1, 0x12345
        #1;
        check(!uses_rs1 && !uses_rs2,
              "LUI has no register source dependency");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
