`ifndef CDC_SCB_SVH
`define CDC_SCB_SVH

`include "cdc_mon.svh"

class cdc_scb #(parameter int DATA_WIDTH = 32);

    mailbox #(cdc_beat#(DATA_WIDTH)) wr_mon2scb_mbx;
    mailbox #(cdc_beat#(DATA_WIDTH)) rd_mon2scb_mbx;

    bit [DATA_WIDTH-1:0] golden_q[$];
    int unsigned wr_count  = 0;
    int unsigned rd_count  = 0;
    int unsigned match_cnt = 0;
    int unsigned err_cnt   = 0;

    function new(
        mailbox #(cdc_beat#(DATA_WIDTH)) wr_mon2scb_mbx,
        mailbox #(cdc_beat#(DATA_WIDTH)) rd_mon2scb_mbx
    );
        this.wr_mon2scb_mbx = wr_mon2scb_mbx;
        this.rd_mon2scb_mbx = rd_mon2scb_mbx;
    endfunction

    task run();
        fork
            collect_writes();
            check_reads();
        join_none
    endtask

    task collect_writes();
        cdc_beat#(DATA_WIDTH) item;
        forever begin
            wr_mon2scb_mbx.get(item);
            golden_q.push_back(item.data);
            wr_count++;
        end
    endtask

    task check_reads();
        cdc_beat#(DATA_WIDTH) item;
        bit [DATA_WIDTH-1:0] expected;
        forever begin
            rd_mon2scb_mbx.get(item);
            rd_count++;

            if (golden_q.size() == 0) begin
                $error("[%0t] [SCB FAIL] Underflow Read! DUT output 0x%08h when Golden Queue was empty.",
                       item.timestamp, item.data);
                err_cnt++;
            end else begin
                expected = golden_q.pop_front();
                if (item.data !== expected) begin
                    $error("[%0t] [SCB FAIL] Data Mismatch at Beat #%0d! Expected 0x%08h, Got 0x%08h",
                           item.timestamp, rd_count, expected, item.data);
                    err_cnt++;
                end else begin
                    match_cnt++;
                end
            end
        end
    endtask

    function void report();
        $display("\n=======================================================");
        $display("              SCOREBOARD FINAL SUMMARY                 ");
        $display("=======================================================");
        $display("  Total Beats Written : %0d", wr_count);
        $display("  Total Beats Read    : %0d", rd_count);
        $display("  Matched Beats       : %0d", match_cnt);
        $display("  Errors Detected     : %0d", err_cnt);
        $display("  Remaining in Queue  : %0d", golden_q.size());
        if (err_cnt == 0 && golden_q.size() == 0 && wr_count > 0)
            $display("  OVERALL STATUS      : [PASS]");
        else
            $display("  OVERALL STATUS      : [FAIL]");
        $display("=======================================================\n");
    endfunction

endclass

`endif