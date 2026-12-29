module tb_data_memory;

    logic clk = 1'b0;
    logic mem_read, mem_write;
    logic [2:0] access_funct3;
    logic [31:0] addr, write_data, read_data;
    logic [3:0] byte_write_enable;
    logic misaligned, out_of_bounds, access_fault;

    integer passed = 0;
    integer failed = 0;

    data_memory #(.DEPTH(4)) dut (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .access_funct3(access_funct3),
        .addr(addr),
        .write_data(write_data),
        .read_data(read_data),
        .byte_write_enable(byte_write_enable),
        .misaligned(misaligned),
        .out_of_bounds(out_of_bounds),
        .access_fault(access_fault)
    );

    always #5 clk = ~clk;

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

    task automatic read_case(
        input logic [31:0] test_addr,
        input logic [2:0] test_funct3,
        input logic [31:0] expected_data,
        input logic expected_misaligned,
        input logic expected_out_of_bounds,
        input logic expected_fault,
        input string test_name
    );
        @(negedge clk);
        addr = test_addr;
        access_funct3 = test_funct3;
        mem_read = 1'b1;
        mem_write = 1'b0;
        #1;
        check(read_data === expected_data &&
              misaligned === expected_misaligned &&
              out_of_bounds === expected_out_of_bounds &&
              access_fault === expected_fault,
              test_name);
    endtask

    task automatic write_case(
        input logic [31:0] test_addr,
        input logic [2:0] test_funct3,
        input logic [31:0] test_data,
        input logic [3:0] expected_byte_enable,
        input logic expected_misaligned,
        input logic expected_out_of_bounds,
        input logic expected_fault,
        input string test_name
    );
        @(negedge clk);
        addr = test_addr;
        access_funct3 = test_funct3;
        write_data = test_data;
        mem_read = 1'b0;
        mem_write = 1'b1;
        #1;
        check(byte_write_enable === expected_byte_enable &&
              misaligned === expected_misaligned &&
              out_of_bounds === expected_out_of_bounds &&
              access_fault === expected_fault,
              {test_name, " controls"});
        @(posedge clk);
        #1;
        mem_write = 1'b0;
    endtask

    initial begin
        mem_read = 1'b0;
        mem_write = 1'b0;
        access_funct3 = 3'b010;
        addr = 32'b0;
        write_data = 32'b0;

        // Populate word zero with bytes 01, 7f, ff, 80 at increasing addresses.
        write_case(0, 3'b010, 32'h80FF7F01, 4'b1111,
                   0, 0, 0, "SW enables all lanes");
        read_case(0, 3'b010, 32'h80FF7F01, 0, 0, 0, "LW");
        read_case(0, 3'b000, 32'h00000001, 0, 0, 0, "LB lane 0 positive");
        read_case(1, 3'b000, 32'h0000007F, 0, 0, 0, "LB lane 1 positive");
        read_case(2, 3'b000, 32'hFFFFFFFF, 0, 0, 0, "LB lane 2 sign extension");
        read_case(3, 3'b000, 32'hFFFFFF80, 0, 0, 0, "LB lane 3 sign extension");
        read_case(3, 3'b100, 32'h00000080, 0, 0, 0, "LBU zero extension");
        read_case(0, 3'b001, 32'h00007F01, 0, 0, 0, "LH lower half positive");
        read_case(2, 3'b001, 32'hFFFF80FF, 0, 0, 0, "LH upper half sign extension");
        read_case(2, 3'b101, 32'h000080FF, 0, 0, 0, "LHU zero extension");

        // Partial stores update only their selected byte lanes.
        write_case(4, 3'b010, 32'hAABBCCDD, 4'b1111,
                   0, 0, 0, "Initialize word one");
        write_case(5, 3'b000, 32'h00000011, 4'b0010,
                   0, 0, 0, "SB lane 1 enables only lane 1");
        read_case(4, 3'b010, 32'hAABB11DD, 0, 0, 0, "SB preserves other lanes");
        write_case(6, 3'b001, 32'h00002233, 4'b1100,
                   0, 0, 0, "SH upper lanes enable");
        read_case(4, 3'b010, 32'h223311DD, 0, 0, 0, "SH upper half store");
        write_case(4, 3'b001, 32'h00004455, 4'b0011,
                   0, 0, 0, "SH lower lanes enable");
        read_case(4, 3'b010, 32'h22334455, 0, 0, 0, "SH lower half store");
        write_case(4, 3'b010, 32'hFEDCBA98, 4'b1111,
                   0, 0, 0, "SW replacement");
        read_case(4, 3'b010, 32'hFEDCBA98, 0, 0, 0, "SW replacement visible");

        // Misaligned accesses fault, return zero on reads, and suppress writes.
        read_case(1, 3'b001, 32'b0, 1, 0, 1, "Misaligned LH faults");
        read_case(2, 3'b010, 32'b0, 1, 0, 1, "Misaligned LW faults");
        write_case(5, 3'b001, 32'h00001234, 4'b0000,
                   1, 0, 1, "Misaligned SH is suppressed");
        write_case(1, 3'b010, 32'h12345678, 4'b0000,
                   1, 0, 1, "Misaligned SW is suppressed");
        read_case(4, 3'b010, 32'hFEDCBA98, 0, 0, 0,
                  "Misaligned stores preserve memory");

        // DEPTH=4 is 16 bytes: the last byte is valid and address 16 is not.
        write_case(15, 3'b000, 32'h0000005A, 4'b1000,
                   0, 0, 0, "Last in-bounds byte store");
        read_case(15, 3'b100, 32'h0000005A, 0, 0, 0,
                  "Last in-bounds byte load");
        read_case(16, 3'b010, 32'b0, 0, 1, 1, "Out-of-bounds LW faults");
        write_case(16, 3'b010, 32'hDEADBEEF, 4'b0000,
                   0, 1, 1, "Out-of-bounds SW is suppressed");

        // Unsupported widths are explicit faults and never enable a store lane.
        read_case(0, 3'b011, 32'b0, 0, 0, 1, "Unsupported load funct3 faults");
        write_case(0, 3'b100, 32'hFFFFFFFF, 4'b0000,
                   0, 0, 1, "Unsupported store funct3 faults");

        @(negedge clk);
        mem_read = 1'b0;
        mem_write = 1'b0;
        #1;
        check(read_data === 32'b0 && byte_write_enable === 4'b0 &&
              !misaligned && !out_of_bounds && !access_fault,
              "Disabled memory port has no activity");

        // Simultaneous read and write is rejected and cannot modify memory.
        mem_read = 1'b1;
        mem_write = 1'b1;
        access_funct3 = 3'b010;
        addr = 4;
        #1;
        check(access_fault && byte_write_enable === 4'b0 && read_data === 0,
              "Simultaneous read/write faults safely");
        @(posedge clk);
        #1;
        mem_read = 1'b0;
        mem_write = 1'b0;
        read_case(4, 3'b010, 32'hFEDCBA98, 0, 0, 0,
                  "Rejected simultaneous access preserves memory");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");
        $finish;
    end

endmodule
