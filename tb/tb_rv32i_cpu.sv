module tb_rv32i_cpu;

    logic clk = 1'b0;
    logic rst;
    logic [31:0] current_pc;
    logic mem_access_fault, mem_misaligned, mem_out_of_bounds;
    logic [3:0] mem_byte_write_enable;
    logic illegal_instruction, load_use_stall, redirect_taken;

    integer passed = 0;
    integer failed = 0;
    integer forward_events = 0;
    integer stall_events = 0;
    integer redirect_events = 0;
    integer i;
    integer stall_base, redirect_base;

    localparam logic [31:0] NOP = 32'h00000013;

    rv32i_cpu #(.IMEM_DEPTH(64), .DMEM_DEPTH(16)) dut (
        .clk(clk),
        .rst(rst),
        .current_pc(current_pc),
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
            if (dut.forward_a != 2'b00 || dut.forward_b != 2'b00)
                forward_events = forward_events + 1;
            if (load_use_stall)
                stall_events = stall_events + 1;
            if (redirect_taken)
                redirect_events = redirect_events + 1;
        end
    end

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

    task automatic initialize_program_memory;
        begin
            for (i = 0; i < 64; i = i + 1)
                dut.fetch.imem.mem[i] = NOP;
        end
    endtask

    task automatic reset_cpu;
        begin
            @(negedge clk);
            rst = 1'b1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    initial begin
        rst = 1'b1;
        initialize_program_memory();

        // Required end-to-end sequence. Its ADD consumes x1 from MEM/WB and
        // x2 from EX/MEM; the following SW consumes x3 through store-data bypass.
        dut.fetch.imem.mem[0] = 32'h00A00093; // addi x1, x0, 10
        dut.fetch.imem.mem[1] = 32'h01400113; // addi x2, x0, 20
        dut.fetch.imem.mem[2] = 32'h002081B3; // add  x3, x1, x2
        dut.fetch.imem.mem[3] = 32'h00302023; // sw   x3, 0(x0)
        dut.fetch.imem.mem[4] = 32'h00002203; // lw   x4, 0(x0)

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        repeat (14) @(posedge clk);
        #1;

        check(dut.decode.rf.registers[1] === 32'd10, "Program 1 writes x1=10");
        check(dut.decode.rf.registers[2] === 32'd20, "Program 1 writes x2=20");
        check(dut.decode.rf.registers[3] === 32'd30, "Program 1 forwards and writes x3=30");
        check(dut.memory_stage_inst.dmem.mem[0] === 32'd30,
              "Program 1 stores 30 at Memory[0]");
        check(dut.decode.rf.registers[4] === 32'd30, "Program 1 loads x4=30");
        check(forward_events >= 2, "Program 1 exercised pipeline forwarding");
        check(!mem_access_fault && !mem_misaligned && !mem_out_of_bounds,
              "Program 1 has no memory fault");

        // Second program covers a true load-use stall, branch forwarding and
        // wrong-path suppression, JAL link/redirect, and forwarded JALR base.
        initialize_program_memory();
        dut.fetch.imem.mem[0]  = 32'h00700093; // addi x1, x0, 7
        dut.fetch.imem.mem[1]  = 32'h00800213; // addi x4, x0, 8
        dut.fetch.imem.mem[2]  = 32'h00102023; // sw   x1, 0(x0)
        dut.fetch.imem.mem[3]  = 32'h00002103; // lw   x2, 0(x0)
        dut.fetch.imem.mem[4]  = 32'h00110193; // addi x3, x2, 1
        dut.fetch.imem.mem[5]  = 32'h00418463; // beq  x3, x4, +8
        dut.fetch.imem.mem[6]  = 32'h06300293; // addi x5, x0, 99 (wrong path)
        dut.fetch.imem.mem[7]  = 32'h00B00313; // addi x6, x0, 11
        dut.fetch.imem.mem[8]  = 32'h008003EF; // jal  x7, +8
        dut.fetch.imem.mem[9]  = 32'h06300613; // addi x12, x0, 99 (wrong path)
        dut.fetch.imem.mem[10] = 32'h03800493; // addi x9, x0, 56
        dut.fetch.imem.mem[11] = 32'h00048467; // jalr x8, 0(x9)
        dut.fetch.imem.mem[12] = 32'h06300513; // addi x10, x0, 99 (wrong path)
        dut.fetch.imem.mem[13] = 32'h05800613; // addi x12, x0, 88 (wrong path)
        dut.fetch.imem.mem[14] = 32'h00C00593; // addi x11, x0, 12

        reset_cpu();
        stall_base = stall_events;
        redirect_base = redirect_events;
        repeat (32) @(posedge clk);
        #1;

        check(dut.decode.rf.registers[2] === 32'd7, "Program 2 loads x2=7");
        check(dut.decode.rf.registers[3] === 32'd8, "Program 2 resolves load-use dependency");
        check(dut.decode.rf.registers[5] === 32'd0, "Taken branch squashes wrong-path write");
        check(dut.decode.rf.registers[6] === 32'd11, "Branch target instruction executes");
        check(dut.decode.rf.registers[7] === 32'd36, "JAL writes PC+4 link");
        check(dut.decode.rf.registers[8] === 32'd48, "JALR writes PC+4 link");
        check(dut.decode.rf.registers[9] === 32'd56, "JALR base value is available");
        check(dut.decode.rf.registers[10] === 32'd0, "JALR squashes wrong-path write");
        check(dut.decode.rf.registers[11] === 32'd12, "JALR target instruction executes");
        check(dut.decode.rf.registers[12] === 32'd0, "JAL squashes its wrong-path write");
        check(stall_events > stall_base, "Program 2 exercised load-use stall");
        check(redirect_events - redirect_base == 3,
              "Program 2 executed branch, JAL, and JALR redirects");
        check(!mem_access_fault && !mem_misaligned && !mem_out_of_bounds,
              "Program 2 has no memory fault");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");
        $finish;
    end

endmodule
