`ifndef CDC_DRV_SVH
`define CDC_DRV_SVH

`include "cdc_txn.svh"

class cdc_drv #(parameter int DATA_WIDTH = 32);

    virtual cdc_wr_if#(DATA_WIDTH) vif_wr;
    virtual cdc_rd_if#(DATA_WIDTH) vif_rd;

    mailbox #(cdc_txn#(DATA_WIDTH)) gen2wr_mbx;
    mailbox #(cdc_txn#(DATA_WIDTH)) gen2rd_mbx;
    mailbox #(bit)                   drv_done_mbx;

    function new(
        virtual cdc_wr_if#(DATA_WIDTH) vif_wr,
        virtual cdc_rd_if#(DATA_WIDTH) vif_rd,
        mailbox #(cdc_txn#(DATA_WIDTH)) gen2wr_mbx,
        mailbox #(cdc_txn#(DATA_WIDTH)) gen2rd_mbx,
        mailbox #(bit)                   drv_done_mbx
    );
        this.vif_wr       = vif_wr;
        this.vif_rd       = vif_rd;
        this.gen2wr_mbx   = gen2wr_mbx;
        this.gen2rd_mbx   = gen2rd_mbx;
        this.drv_done_mbx = drv_done_mbx;
    endfunction

    task run();
        vif_wr.s_axis_tvalid <= 1'b0;
        vif_wr.s_axis_tdata  <= '0;
        vif_rd.m_axis_tready <= 1'b0;

        wait (vif_wr.wr_rst_n === 1'b1 && vif_rd.rd_rst_n === 1'b1);
        @(posedge vif_wr.wr_clk);
        @(posedge vif_rd.rd_clk);

        fork
            drive_write_domain();
            drive_read_domain();
        join_none
    endtask

    task drive_write_domain();
        cdc_txn#(DATA_WIDTH) txn;

        forever begin
            gen2wr_mbx.get(txn);
            $display("[%0t] [DRV-WR] Got txn ID=%0d (len=%0d), tready=%b, rst_n=%b",
                     $time, txn.txn_id, txn.burst_len, vif_wr.s_axis_tready, vif_wr.wr_rst_n);

            for (int unsigned i = 0; i < txn.burst_len; i++) begin
                repeat (txn.wr_idle_cycles[i]) begin
                    @(posedge vif_wr.wr_clk);
                    vif_wr.s_axis_tvalid <= 1'b0;
                end

                @(posedge vif_wr.wr_clk);
                vif_wr.s_axis_tdata  <= txn.data[i];
                vif_wr.s_axis_tvalid <= 1'b1;

                @(posedge vif_wr.wr_clk);
                while (vif_wr.s_axis_tready !== 1'b1) begin
                    @(posedge vif_wr.wr_clk);
                end
            end

            vif_wr.s_axis_tvalid <= 1'b0;
            vif_wr.s_axis_tdata  <= '0;
            @(posedge vif_wr.wr_clk);

            $display("[%0t] [DRV-WR] Finished txn ID=%0d, putting ack", $time, txn.txn_id);
            drv_done_mbx.put(1'b1);
        end
    endtask

    task drive_read_domain();
        cdc_txn#(DATA_WIDTH) txn;

        forever begin
            if (gen2rd_mbx.try_get(txn)) begin
                for (int unsigned i = 0; i < txn.burst_len; i++) begin
                    repeat (txn.rd_stall_cycles[i]) begin
                        @(posedge vif_rd.rd_clk);
                        vif_rd.m_axis_tready <= 1'b0;
                    end

                    @(posedge vif_rd.rd_clk);
                    vif_rd.m_axis_tready <= 1'b1;
                end
            end else begin
                @(posedge vif_rd.rd_clk);
                vif_rd.m_axis_tready <= 1'b1;
            end
        end
    endtask

endclass

`endif