`ifndef CDC_GEN_SVH
`define CDC_GEN_SVH

`include "cdc_txn.svh"

class cdc_gen #(parameter int DATA_WIDTH = 32);

    int unsigned num_txns;
    mailbox #(cdc_txn#(DATA_WIDTH)) gen2wr_mbx;
    mailbox #(cdc_txn#(DATA_WIDTH)) gen2rd_mbx;
    mailbox #(bit)                   drv_done_mbx;

    function new(
        int unsigned num_txns,
        mailbox #(cdc_txn#(DATA_WIDTH)) gen2wr_mbx,
        mailbox #(cdc_txn#(DATA_WIDTH)) gen2rd_mbx,
        mailbox #(bit)                   drv_done_mbx
    );
        this.num_txns     = num_txns;
        this.gen2wr_mbx   = gen2wr_mbx;
        this.gen2rd_mbx   = gen2rd_mbx;
        this.drv_done_mbx = drv_done_mbx;
    endfunction

    task run();
        cdc_txn#(DATA_WIDTH) txn;
        bit ack;
        $display("[%0t] [GEN] Starting generation of %0d packets...", $time, num_txns);

        for (int unsigned i = 0; i < num_txns; i++) begin
            txn = new(i);
            txn.build_random();
            txn.display("GEN");

            gen2wr_mbx.put(txn.copy());
            gen2rd_mbx.put(txn.copy());

            drv_done_mbx.get(ack);
        end

        $display("[%0t] [GEN] Completed all %0d packets.", $time, num_txns);
    endtask

endclass

`endif