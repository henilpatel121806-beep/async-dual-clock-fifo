`ifndef CDC_TXN_SVH
`define CDC_TXN_SVH

class cdc_txn #(parameter int DATA_WIDTH = 32);

    int unsigned         burst_len;
    bit [1:0]            traffic_mode; // 0: Normal, 1: Flood (0 gaps), 2: Heavy Backpressure
    int unsigned         txn_id;
    bit [DATA_WIDTH-1:0] data[];
    int unsigned         wr_idle_cycles[];
    int unsigned         rd_stall_cycles[];

    function new(int unsigned id = 0);
        this.txn_id = id;
    endfunction

    function void build_random();
        int unsigned mode_roll;
        burst_len = $urandom_range(1, 20);
        mode_roll = $urandom_range(0, 99);

        if (mode_roll < 50)      traffic_mode = 2'd0;
        else if (mode_roll < 80) traffic_mode = 2'd1;
        else                     traffic_mode = 2'd2;

        data            = new[burst_len];
        wr_idle_cycles  = new[burst_len];
        rd_stall_cycles = new[burst_len];

        foreach (data[i]) begin
            case ($urandom_range(0, 7))
                0:       data[i] = '0;
                1:       data[i] = '1;
                default: data[i] = $urandom();
            endcase

            wr_idle_cycles[i]  = (traffic_mode == 2'd1) ? 0 : $urandom_range(0, 2);
            rd_stall_cycles[i] = (traffic_mode == 2'd2) ? $urandom_range(2, 5) : $urandom_range(0, 2);
        end
    endfunction

    function cdc_txn#(DATA_WIDTH) copy();
        cdc_txn#(DATA_WIDTH) clone;
        clone = new(this.txn_id);
        clone.burst_len       = this.burst_len;
        clone.traffic_mode    = this.traffic_mode;
        clone.data            = new[this.burst_len];
        clone.wr_idle_cycles  = new[this.burst_len];
        clone.rd_stall_cycles = new[this.burst_len];

        foreach (this.data[i]) begin
            clone.data[i]            = this.data[i];
            clone.wr_idle_cycles[i]  = this.wr_idle_cycles[i];
            clone.rd_stall_cycles[i] = this.rd_stall_cycles[i];
        end
        return clone;
    endfunction

    function void display(string tag = "TXN");
        $display("[%0t] [%s] ID=%0d | Mode=%0d | Len=%0d | First=0x%08h | Last=0x%08h",
                 $time, tag, txn_id, traffic_mode, burst_len,
                 (burst_len > 0) ? data[0] : '0,
                 (burst_len > 0) ? data[burst_len-1] : '0);
    endfunction

endclass

`endif