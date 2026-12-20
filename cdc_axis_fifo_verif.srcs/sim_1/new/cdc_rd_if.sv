`timescale 1ns / 1ps

interface cdc_rd_if #(parameter int DATA_WIDTH = 32) (
    input logic rd_clk,
    input logic rd_rst_n
);
    logic [DATA_WIDTH-1:0] m_axis_tdata;
    logic                  m_axis_tvalid;
    logic                  m_axis_tready;
    logic                  prog_empty;
endinterface