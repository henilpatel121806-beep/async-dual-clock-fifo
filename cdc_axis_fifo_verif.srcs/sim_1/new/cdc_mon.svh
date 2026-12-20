`ifndef CDC_MON_SVH
`define CDC_MON_SVH

class cdc_beat #(parameter int DATA_WIDTH = 32);
    bit [DATA_WIDTH-1:0] data;
    bit                  prog_flag;
    time                 timestamp;
endclass

class cdc_mon #(parameter int DATA_WIDTH = 32);

    virtual cdc_wr_if#(DATA_WIDTH) vif_wr;
    virtual cdc_rd_if#(DATA_WIDTH) vif_rd;

    mailbox #(cdc_beat#(DATA_WIDTH)) wr_mon2scb_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) rd_mon2scb_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) mon2cov_mbx;

    function new(
        virtual cdc_wr_if#(DATA_WIDTH) vif_wr,
        virtual cdc_rd_if#(DATA_WIDTH) vif_rd,
        mailbox #(cdc_beat#(DATA_WIDTH)) wr_mon2scb_mbx,
        mailbox #(cdc_beat#(DATA_WIDTH)) rd_mon2scb_mbx,
        mailbox #(cdc_beat#(DATA_WIDTH)) mon2cov_mbx
    );
        this.vif_wr         = vif_wr;
        this.vif_rd         = vif_rd;
        this.wr_mon2scb_mbx = wr_mon2scb_mbx;
        this.rd_mon2scb_mbx = rd_mon2scb_mbx;
        this.mon2cov_mbx    = mon2cov_mbx;
    endfunction

    task run();
        wait (vif_wr.wr_rst_n === 1'b1 && vif_rd.rd_rst_n === 1'b1);
        fork
            monitor_write();
            monitor_read();
        join_none
    endtask

    task monitor_write();
        cdc_beat#(DATA_WIDTH) item;
        forever begin
            @(posedge vif_wr.wr_clk);
            #1step;
            if (vif_wr.wr_rst_n && vif_wr.s_axis_tvalid && vif_wr.s_axis_tready) begin
                item           = new();
                item.data      = vif_wr.s_axis_tdata;
                item.prog_flag = vif_wr.prog_full;
                item.timestamp = $time;
                wr_mon2scb_mbx.put(item);
                mon2cov_mbx.put(item);
            end
        end
    endtask

    task monitor_read();
        cdc_beat#(DATA_WIDTH) item;
        forever begin
            @(posedge vif_rd.rd_clk);
            #1step;
            if (vif_rd.rd_rst_n && vif_rd.m_axis_tvalid && vif_rd.m_axis_tready) begin
                item           = new();
                item.data      = vif_rd.m_axis_tdata;
                item.prog_flag = vif_rd.prog_empty;
                item.timestamp = $time;
                rd_mon2scb_mbx.put(item);
            end
        end
    endtask

endclass

`endif