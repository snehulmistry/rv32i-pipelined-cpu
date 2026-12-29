
module hazard_detection_unit (
    input logic       id_ex_mem_read,
    input logic [4:0] id_ex_rd,

    input logic [4:0] if_id_rs1,
    input logic [4:0] if_id_rs2,
    input logic       if_id_uses_rs1,
    input logic       if_id_uses_rs2,

    output logic pc_stall,
    output logic if_id_stall,
    output logic id_ex_flush
);

    logic load_use_hazard;

    always_comb begin
        load_use_hazard =
            id_ex_mem_read &&
            (id_ex_rd != 5'd0) &&
            ((if_id_uses_rs1 && (id_ex_rd == if_id_rs1)) ||
             (if_id_uses_rs2 && (id_ex_rd == if_id_rs2)));

        pc_stall   = load_use_hazard;
        if_id_stall = load_use_hazard;
        id_ex_flush = load_use_hazard;
    end

endmodule
