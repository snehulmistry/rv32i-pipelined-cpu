module pipeline_control (
    input  logic load_use_hazard,
    input  logic redirect,

    output logic pc_stall,
    output logic if_id_stall,
    output logic if_id_flush,
    output logic id_ex_flush
);

    always_comb begin
        // Redirect has priority over a load-use hold. The PC must take the
        // target and the wrong-path IF/ID and ID/EX instructions are killed.
        pc_stall   = load_use_hazard && !redirect;
        if_id_stall = load_use_hazard && !redirect;
        if_id_flush = redirect;
        id_ex_flush = load_use_hazard || redirect;
    end

endmodule
