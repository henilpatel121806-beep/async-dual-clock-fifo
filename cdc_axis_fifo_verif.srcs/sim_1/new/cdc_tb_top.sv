`timescale 1ns / 1ps

import cdc_verif_pkg::*;

module cdc_tb_top;

    localparam int DATA_WIDTH        = 32;
    localparam int DEPTH             = 16;
    localparam int PROG_FULL_THRESH  = 12;
    localparam int PROG_EMPTY_THRESH = 4;

    // 100 MHz Write Clock (10ns period), 66.67 MHz Read Clock (15ns period)
    logic wr_clk   = 0;
    logic rd_clk   = 0;
    logic wr_rst_n = 1;
    logic rd_rst_n = 1;

    always #5.0 wr_clk = ~wr_clk;
    always #7.5 rd_clk = ~rd_clk;

    cdc_wr_if #(DATA_WIDTH) wr_if (.wr_clk(wr_clk), .wr_rst_n(wr_rst_n));
    cdc_rd_if #(DATA_WIDTH) rd_if (.rd_clk(rd_clk), .rd_rst_n(rd_rst_n));

    cdc_axis_fifo #(
        .DATA_WIDTH        (DATA_WIDTH),
        .DEPTH             (DEPTH),
        .PROG_FULL_THRESH  (PROG_FULL_THRESH),
        .PROG_EMPTY_THRESH (PROG_EMPTY_THRESH)
    ) dut (
        .wr_clk        (wr_clk),
        .wr_rst_n      (wr_rst_n),
        .s_axis_tdata  (wr_if.s_axis_tdata),
        .s_axis_tvalid (wr_if.s_axis_tvalid),
        .s_axis_tready (wr_if.s_axis_tready),
        .prog_full     (wr_if.prog_full),
        .rd_clk        (rd_clk),
        .rd_rst_n      (rd_rst_n),
        .m_axis_tdata  (rd_if.m_axis_tdata),
        .m_axis_tvalid (rd_if.m_axis_tvalid),
        .m_axis_tready (rd_if.m_axis_tready),
        .prog_empty    (rd_if.prog_empty)
    );

    cdc_env #(DATA_WIDTH) env;

    initial begin
        $display("[%0t] === SIMULATION STARTED ===", $time);
        wr_if.s_axis_tvalid = 0;
        wr_if.s_axis_tdata  = '0;
        rd_if.m_axis_tready = 0;

        #2ns;
        wr_rst_n = 0;
        rd_rst_n = 0;
        #40ns;
        wr_rst_n = 1;
        #16ns;
        rd_rst_n = 1;
        #2ns;
        $display("[%0t] === PROBE: wr_if.tready=%b, dut.tready=%b, full=%b, wr_gray=%b, rd_sync2=%b ===",
                 $time, wr_if.s_axis_tready, dut.s_axis_tready, dut.full_flag, dut.wr_ptr_gray, dut.rd_ptr_gray_sync2);

        env = new(20, wr_if, rd_if);
        env.run();
        $display("[%0t] === SIMULATION FINISHED ===", $time);
        $finish;
    end

endmodule