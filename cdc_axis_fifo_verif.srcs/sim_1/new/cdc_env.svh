`ifndef CDC_ENV_SVH
`define CDC_ENV_SVH

`include "cdc_txn.svh"
`include "cdc_gen.svh"
`include "cdc_drv.svh"
`include "cdc_mon.svh"
`include "cdc_scb.svh"
`include "cdc_cov.svh"

class cdc_env #(parameter int DATA_WIDTH = 32);

    cdc_gen#(DATA_WIDTH) gen;
    cdc_drv#(DATA_WIDTH) drv;
    cdc_mon#(DATA_WIDTH) mon;
    cdc_scb#(DATA_WIDTH) scb;
    cdc_cov#(DATA_WIDTH) cov;

    mailbox #(cdc_txn#(DATA_WIDTH))  gen2wr_mbx;
    mailbox #(cdc_txn#(DATA_WIDTH))  gen2rd_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) wr_mon2scb_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) rd_mon2scb_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) mon2cov_mbx;
    mailbox #(bit)                   drv_done_mbx;

    virtual cdc_wr_if#(DATA_WIDTH) vif_wr;
    virtual cdc_rd_if#(DATA_WIDTH) vif_rd;

    function new(
        int unsigned num_txns,
        virtual cdc_wr_if#(DATA_WIDTH) vif_wr,
        virtual cdc_rd_if#(DATA_WIDTH) vif_rd
    );
        this.vif_wr = vif_wr;
        this.vif_rd = vif_rd;

        gen2wr_mbx     = new();
        gen2rd_mbx     = new();
        wr_mon2scb_mbx = new();
        rd_mon2scb_mbx = new();
        mon2cov_mbx    = new();
        drv_done_mbx   = new();

        gen = new(num_txns, gen2wr_mbx, gen2rd_mbx, drv_done_mbx);
        drv = new(vif_wr, vif_rd, gen2wr_mbx, gen2rd_mbx, drv_done_mbx);
        mon = new(vif_wr, vif_rd, wr_mon2scb_mbx, rd_mon2scb_mbx, mon2cov_mbx);
        scb = new(wr_mon2scb_mbx, rd_mon2scb_mbx);
        cov = new(mon2cov_mbx);
    endfunction

    task run();
        drv.run();
        mon.run();
        scb.run();
        cov.run();

        gen.run();

        // Poll until scoreboard queue and mailboxes drain or 50us timeout expires
        fork
            begin
                while (scb.golden_q.size() != 0 || wr_mon2scb_mbx.num() != 0 || rd_mon2scb_mbx.num() != 0) begin
                    #20ns;
                end
                #200ns;
            end
            begin
                #50000ns;
                $warning("[ENV] Drain timeout reached!");
            end
        join_any
        disable fork;

        scb.report();
        $display("[COV] Functional Coverage Achieved: %0.2f%%\n", cov.get_coverage());
    endtask

endclass

`endif