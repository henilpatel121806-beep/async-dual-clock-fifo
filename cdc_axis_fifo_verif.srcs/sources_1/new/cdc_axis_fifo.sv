`timescale 1ns / 1ps

module cdc_axis_fifo #(
    parameter int DATA_WIDTH        = 32,
    parameter int DEPTH             = 16,
    parameter int PROG_FULL_THRESH  = 12,
    parameter int PROG_EMPTY_THRESH = 4
)(
    // Write Clock Domain (AXI4-Stream Slave)
    input  logic                  wr_clk,
    input  logic                  wr_rst_n,
    input  logic [DATA_WIDTH-1:0] s_axis_tdata,
    input  logic                  s_axis_tvalid,
    output logic                  s_axis_tready,
    output logic                  prog_full,

    // Read Clock Domain (AXI4-Stream Master)
    input  logic                  rd_clk,
    input  logic                  rd_rst_n,
    output logic [DATA_WIDTH-1:0] m_axis_tdata,
    output logic                  m_axis_tvalid,
    input  logic                  m_axis_tready,
    output logic                  prog_empty
);

    localparam int ADDR_WIDTH = $clog2(DEPTH);

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    logic [ADDR_WIDTH:0] wr_ptr_bin  = '0;
    logic [ADDR_WIDTH:0] wr_ptr_bin_next;
    logic [ADDR_WIDTH:0] wr_ptr_gray = '0;
    logic [ADDR_WIDTH:0] wr_ptr_gray_next;

    logic [ADDR_WIDTH:0] rd_ptr_bin  = '0;
    logic [ADDR_WIDTH:0] rd_ptr_bin_next;
    logic [ADDR_WIDTH:0] rd_ptr_gray = '0;
    logic [ADDR_WIDTH:0] rd_ptr_gray_next;

    // 2-FF CDC Synchronizers
    (* ASYNC_REG = "TRUE" *) logic [ADDR_WIDTH:0] rd_ptr_gray_sync1 = '0;
    (* ASYNC_REG = "TRUE" *) logic [ADDR_WIDTH:0] rd_ptr_gray_sync2 = '0;
    (* ASYNC_REG = "TRUE" *) logic [ADDR_WIDTH:0] wr_ptr_gray_sync1 = '0;
    (* ASYNC_REG = "TRUE" *) logic [ADDR_WIDTH:0] wr_ptr_gray_sync2 = '0;
    
    logic [ADDR_WIDTH:0] rd_ptr_bin_sync;
    logic [ADDR_WIDTH:0] wr_ptr_bin_sync;
    logic [ADDR_WIDTH:0] wr_fill_count;
    logic [ADDR_WIDTH:0] rd_fill_count;

    logic full_flag, empty_flag;
    logic wr_en, rd_en;

    function automatic logic [ADDR_WIDTH:0] bin2gray(input logic [ADDR_WIDTH:0] b);
        return (b >> 1) ^ b;
    endfunction

    function automatic logic [ADDR_WIDTH:0] gray2bin(input logic [ADDR_WIDTH:0] g);
        logic [ADDR_WIDTH:0] b;
        b[ADDR_WIDTH] = g[ADDR_WIDTH];
        for (int i = ADDR_WIDTH - 1; i >= 0; i--) begin
            b[i] = b[i+1] ^ g[i];
        end
        return b;
    endfunction

    // Write Domain Logic (4-state === 1'b1 prevents X propagation during reset release)
    assign s_axis_tready    = ~full_flag;
    assign wr_en            = s_axis_tvalid && s_axis_tready;
    assign wr_ptr_bin_next  = wr_ptr_bin + (wr_en ? 1'b1 : 1'b0);
    assign wr_ptr_gray_next = bin2gray(wr_ptr_bin_next);

    assign full_flag = (wr_ptr_gray == {~rd_ptr_gray_sync2[ADDR_WIDTH:ADDR_WIDTH-1],
                                         rd_ptr_gray_sync2[ADDR_WIDTH-2:0]});
    // TEMPORARY BUG #1: Only inverting 1 MSB instead of top 2 MSBs
    /*assign full_flag = (wr_ptr_gray == {~rd_ptr_gray_sync2[ADDR_WIDTH],
                                         rd_ptr_gray_sync2[ADDR_WIDTH-1:0]});*/                                     

    assign rd_ptr_bin_sync = gray2bin(rd_ptr_gray_sync2);
    assign wr_fill_count   = wr_ptr_bin - rd_ptr_bin_sync;
    assign prog_full       = (wr_fill_count >= PROG_FULL_THRESH[ADDR_WIDTH:0]);

    always_ff @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wr_ptr_bin        <= '0;
            wr_ptr_gray       <= '0;
            rd_ptr_gray_sync1 <= '0;
            rd_ptr_gray_sync2 <= '0;
        end else begin
            wr_ptr_bin        <= wr_ptr_bin_next;
            wr_ptr_gray       <= wr_ptr_gray_next;
            rd_ptr_gray_sync1 <= rd_ptr_gray;
            rd_ptr_gray_sync2 <= rd_ptr_gray_sync1;
            if (wr_en) begin
                mem[wr_ptr_bin[ADDR_WIDTH-1:0]] <= s_axis_tdata;
            end
        end
    end

    // Read Domain Logic (FWFT / Active-Valid Style)
    assign m_axis_tvalid    = ~empty_flag;
    assign rd_en            = m_axis_tvalid && m_axis_tready;
    assign rd_ptr_bin_next  = rd_ptr_bin + (rd_en ? 1'b1 : 1'b0);
    assign rd_ptr_gray_next = bin2gray(rd_ptr_bin_next);

    assign empty_flag       = (rd_ptr_gray == wr_ptr_gray_sync2);
    assign m_axis_tdata     = mem[rd_ptr_bin[ADDR_WIDTH-1:0]];

    assign wr_ptr_bin_sync  = gray2bin(wr_ptr_gray_sync2);
    assign rd_fill_count    = wr_ptr_bin_sync - rd_ptr_bin;
    assign prog_empty       = (rd_fill_count <= PROG_EMPTY_THRESH[ADDR_WIDTH:0]);

    always_ff @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rd_ptr_bin        <= '0;
            rd_ptr_gray       <= '0;
            wr_ptr_gray_sync1 <= '0;
            wr_ptr_gray_sync2 <= '0;
        end else begin
            rd_ptr_bin        <= rd_ptr_bin_next;
            rd_ptr_gray       <= rd_ptr_gray_next;
            wr_ptr_gray_sync1 <= wr_ptr_gray;
            wr_ptr_gray_sync2 <= wr_ptr_gray_sync1;
        end
    end

endmodule