
module tb_hazard_detection_unit;

    logic id_ex_mem_read;
    logic [4:0] id_ex_rd;
    logic [4:0] if_id_rs1, if_id_rs2;
    logic if_id_uses_rs1, if_id_uses_rs2;

    logic pc_stall, if_id_stall, id_ex_flush;

    int passed = 0;
    int failed = 0;

    hazard_detection_unit dut (.*);

    task automatic check(
        input logic expected_stall,
        input string test_name
    );
        #1;
        if (pc_stall === expected_stall &&
            if_id_stall === expected_stall &&
            id_ex_flush === expected_stall) begin
            $display("PASS: %s", test_name);
            passed++;
        end else begin
            $display("FAIL: %s | PC=%b IFID=%b IDEX=%b",
                     test_name, pc_stall,
                     if_id_stall, id_ex_flush);
            failed++;
        end
    endtask

    initial begin
        id_ex_mem_read = 0;
        id_ex_rd = 5;
        if_id_rs1 = 5;
        if_id_rs2 = 2;
        if_id_uses_rs1 = 1;
        if_id_uses_rs2 = 1;

        check(0, "No load instruction");

        id_ex_mem_read = 1;
        check(1, "Hazard on rs1");

        if_id_rs1 = 1;
        if_id_rs2 = 5;
        check(1, "Hazard on rs2");

        if_id_rs1 = 5;
        if_id_rs2 = 5;
        check(1, "Hazard on both sources");

        if_id_rs1 = 1;
        if_id_rs2 = 2;
        check(0, "No dependency");

        // An ADDI immediate occupies encoded bits [24:20], but those bits
        // are not an rs2 source and must not cause a load-use stall.
        if_id_rs1 = 2;
        if_id_rs2 = 5;
        if_id_uses_rs1 = 1;
        if_id_uses_rs2 = 0;
        check(0, "Ignore immediate bits that resemble rs2");

        if_id_rs1 = 5;
        if_id_uses_rs1 = 0;
        if_id_uses_rs2 = 0;
        check(0, "Ignore both unused source fields");

        if_id_rs1 = 1;
        if_id_rs2 = 5;
        if_id_uses_rs1 = 1;
        if_id_uses_rs2 = 1;
        check(1, "Store/branch rs2 dependency is detected");

        id_ex_rd = 0;
        if_id_rs1 = 0;
        check(0, "Ignore destination x0");

        id_ex_rd = 5;
        id_ex_mem_read = 1;
        if_id_rs1 = 5;
        check(1, "Hazard restored");

        id_ex_mem_read = 0;
        check(0, "Hazard clears when load disabled");

        $display("\nRESULT: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
