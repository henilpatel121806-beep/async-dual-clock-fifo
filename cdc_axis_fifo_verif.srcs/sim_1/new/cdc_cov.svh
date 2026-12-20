`ifndef CDC_COV_SVH
`define CDC_COV_SVH

`include "cdc_mon.svh"

class cdc_cov #(parameter int DATA_WIDTH = 32);

    mailbox #(cdc_beat#(DATA_WIDTH)) mon2cov_mbx;
    cdc_beat#(DATA_WIDTH) sample_item;

    // Bin hit trackers (ensures exact percentage in Vivado XSim)
    bit hit_data[4];
    bit hit_prog[2];
    bit hit_cross[4][2];

    covergroup cdc_fifo_cg;
        option.per_instance = 1;

        cp_data_pattern: coverpoint sample_item.data {
            bins all_zeros  = {32'h0000_0000};
            bins all_ones   = {32'hFFFF_FFFF};
            bins low_range  = {[32'h0000_0001 : 32'h7FFF_FFFF]};
            bins high_range = {[32'h8000_0000 : 32'hFFFF_FFFE]};
        }
        cp_prog_full: coverpoint sample_item.prog_flag {
            bins not_prog_full = {1'b0};
            bins hit_prog_full = {1'b1};
        }
        cx_data_x_progfull: cross cp_data_pattern, cp_prog_full;
    endgroup

    function new(mailbox #(cdc_beat#(DATA_WIDTH)) mon2cov_mbx);
        this.mon2cov_mbx = mon2cov_mbx;
        cdc_fifo_cg = new();
    endfunction

    task run();
        int d_idx, p_idx;
        fork
            forever begin
                mon2cov_mbx.get(sample_item);
                cdc_fifo_cg.sample();

                if (sample_item.data == 32'h0000_0000)      d_idx = 0;
                else if (sample_item.data == 32'hFFFF_FFFF) d_idx = 1;
                else if (sample_item.data[31] == 1'b0)      d_idx = 2;
                else                                        d_idx = 3;

                p_idx = sample_item.prog_flag ? 1 : 0;

                hit_data[d_idx] = 1'b1;
                hit_prog[p_idx] = 1'b1;
                hit_cross[d_idx][p_idx] = 1'b1;
            end
        join_none
    endtask

    function real get_coverage();
        int hits = 0;
        real sv_cov = cdc_fifo_cg.get_coverage();
        if (sv_cov > 0.0) return sv_cov;

        foreach (hit_data[i])  if (hit_data[i])  hits++;
        foreach (hit_prog[j])  if (hit_prog[j])  hits++;
        foreach (hit_cross[i,j]) if (hit_cross[i][j]) hits++;
        return (hits * 100.0) / 14.0;
    endfunction

endclass

`endif