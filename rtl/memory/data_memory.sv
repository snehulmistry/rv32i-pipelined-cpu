module data_memory #(
    parameter integer DEPTH = 256
)(
    input  logic        clk,
    input  logic        mem_read,
    input  logic        mem_write,
    input  logic [2:0]  access_funct3,
    input  logic [31:0] addr,
    input  logic [31:0] write_data,

    output logic [31:0] read_data,
    output logic [3:0]  byte_write_enable,
    output logic        misaligned,
    output logic        out_of_bounds,
    output logic        access_fault
);

    // DEPTH is measured in 32-bit words. Byte lane 0 contains the lowest
    // address byte, matching the little-endian RV32I memory model.
    logic [31:0] mem [0:DEPTH-1];
    logic [31:0] read_word;
    logic [31:0] aligned_write_data;
    logic [7:0] selected_byte;
    logic [15:0] selected_half;
    logic size_valid;
    integer lane;

    always_comb begin
        size_valid = 1'b0;
        if (mem_read && !mem_write) begin
            size_valid = (access_funct3 == 3'b000) ||
                         (access_funct3 == 3'b001) ||
                         (access_funct3 == 3'b010) ||
                         (access_funct3 == 3'b100) ||
                         (access_funct3 == 3'b101);
        end
        else if (mem_write && !mem_read) begin
            size_valid = (access_funct3 == 3'b000) ||
                         (access_funct3 == 3'b001) ||
                         (access_funct3 == 3'b010);
        end

        misaligned = 1'b0;
        if (size_valid) begin
            case (access_funct3)
                3'b001, 3'b101: misaligned = addr[0];
                3'b010:         misaligned = |addr[1:0];
                default:        misaligned = 1'b0;
            endcase
        end

        out_of_bounds = 1'b0;
        if (size_valid)
            out_of_bounds = (addr[31:2] >= DEPTH);

        access_fault = (mem_read && mem_write) ||
                       ((mem_read || mem_write) && !size_valid) ||
                       misaligned || out_of_bounds;

        byte_write_enable = 4'b0000;
        aligned_write_data = 32'b0;
        if (mem_write && size_valid && !misaligned && !out_of_bounds) begin
            case (access_funct3)
                3'b000: begin // SB: low write-data byte to addressed lane
                    byte_write_enable = 4'b0001 << addr[1:0];
                    aligned_write_data = {24'b0, write_data[7:0]} <<
                                         (8 * addr[1:0]);
                end
                3'b001: begin // SH: aligned low halfword to lower/upper lanes
                    byte_write_enable = addr[1] ? 4'b1100 : 4'b0011;
                    aligned_write_data = {16'b0, write_data[15:0]} <<
                                         (16 * addr[1]);
                end
                3'b010: begin // SW
                    byte_write_enable = 4'b1111;
                    aligned_write_data = write_data;
                end
                default: begin
                    byte_write_enable = 4'b0000;
                    aligned_write_data = 32'b0;
                end
            endcase
        end

        read_word = 32'b0;
        selected_byte = 8'b0;
        selected_half = 16'b0;
        read_data = 32'b0;
        if (mem_read && size_valid && !misaligned && !out_of_bounds) begin
            read_word = mem[addr[31:2]];
            selected_byte = read_word >> (8 * addr[1:0]);
            selected_half = addr[1] ? read_word[31:16] : read_word[15:0];

            case (access_funct3)
                3'b000: read_data = {{24{selected_byte[7]}}, selected_byte};
                3'b001: read_data = {{16{selected_half[15]}}, selected_half};
                3'b010: read_data = read_word;
                3'b100: read_data = {24'b0, selected_byte};
                3'b101: read_data = {16'b0, selected_half};
                default: read_data = 32'b0;
            endcase
        end
    end

    // Invalid and misaligned stores have no enabled lanes, so they cannot
    // modify memory. Each enabled lane is written independently.
    always_ff @(posedge clk) begin
        for (lane = 0; lane < 4; lane = lane + 1) begin
            if (byte_write_enable[lane])
                mem[addr[31:2]][lane*8 +: 8] <=
                    aligned_write_data[lane*8 +: 8];
        end
    end

endmodule
