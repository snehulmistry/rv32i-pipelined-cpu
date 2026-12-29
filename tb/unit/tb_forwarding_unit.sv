
module tb_forwarding_unit;

    logic [4:0] ex_rs1, ex_rs2;
    logic [4:0] mem_rd, wb_rd;

    logic mem_reg_write, mem_mem_read;
    logic wb_reg_write;

    logic [1:0] forward_a, forward_b;

    int passed = 0;
    int failed = 0;

    forwarding_unit dut (.*);

    task automatic check(
        input logic [1:0] expected_a,
        input logic [1:0] expected_b,
        input string test_name
    );
        #1;
        if (forward_a === expected_a &&
            forward_b === expected_b) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | A=%b B=%b",
                     test_name, forward_a, forward_b);
            failed++;
        end
    endtask

    initial begin
        ex_rs1 = 5'd5;
        ex_rs2 = 5'd6;

        mem_rd = 5'd0;
        wb_rd = 5'd0;

        mem_reg_write = 0;
        mem_mem_read = 0;
        wb_reg_write = 0;

        // 1. No forwarding
        check(2'b00, 2'b00, "No forwarding");

        // 2. EX/MEM forwards to operand A
        mem_rd = 5'd5;
        mem_reg_write = 1;
        check(2'b10, 2'b00, "EX/MEM to operand A");

        // 3. EX/MEM forwards to operand B
        mem_rd = 5'd6;
        check(2'b00, 2'b10, "EX/MEM to operand B");

        // 4. MEM/WB forwards to operand A
        mem_reg_write = 0;
        wb_rd = 5'd5;
        wb_reg_write = 1;
        check(2'b01, 2'b00, "MEM/WB to operand A");

        // 5. MEM/WB forwards to operand B
        wb_rd = 5'd6;
        check(2'b00, 2'b01, "MEM/WB to operand B");

        // 6. EX/MEM has priority over MEM/WB
        mem_rd = 5'd5;
        mem_reg_write = 1;
        wb_rd = 5'd5;
        check(2'b10, 2'b00, "EX/MEM priority");

        // 7. Never forward writes to x0
        ex_rs1 = 5'd0;
        ex_rs2 = 5'd0;
        mem_rd = 5'd0;
        wb_rd = 5'd0;
        check(2'b00, 2'b00, "Ignore x0");

        // 8. Do not forward EX/MEM load address
        ex_rs1 = 5'd5;
        ex_rs2 = 5'd6;
        mem_rd = 5'd5;
        mem_reg_write = 1;
        mem_mem_read = 1;
        wb_reg_write = 0;
        check(2'b00, 2'b00, "Ignore EX/MEM load");

        // 9. Fall back to MEM/WB if EX/MEM is a load
        wb_rd = 5'd5;
        wb_reg_write = 1;
        check(2'b01, 2'b00, "MEM/WB fallback after load");

        // 10. Forward both operands independently
        mem_mem_read = 0;
        mem_rd = 5'd5;
        wb_rd = 5'd6;
        check(2'b10, 2'b01, "Forward both operands");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
