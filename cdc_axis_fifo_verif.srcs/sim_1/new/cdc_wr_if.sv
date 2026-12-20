`timescale 1ns / 1ps

interface cdc_wr_if #(parameter int DATA_WIDTH = 32) (
    input logic wr_clk,
    input logic wr_rst_n
);
    logic [DATA_WIDTH-1:0] s_axis_tdata;
    logic                  s_axis_tvalid;
    logic                  s_axis_tready;
    logic                  prog_full;
endinterface