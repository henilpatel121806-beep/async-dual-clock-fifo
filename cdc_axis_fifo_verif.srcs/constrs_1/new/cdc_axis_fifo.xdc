# Asynchronous Clocks: 100 MHz Write (10.0 ns) & 66.67 MHz Read (15.0 ns)
create_clock -period 10.000 -name wr_clk [get_ports wr_clk]
create_clock -period 15.000 -name rd_clk [get_ports rd_clk]

# Isolate Asynchronous Clock Domains
set_clock_groups -asynchronous \
    -group [get_clocks wr_clk] \
    -group [get_clocks rd_clk]

# Constrain Gray-Code CDC Bus Skew (< 1 Destination Clock Period)
set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *wr_ptr_gray_reg*}] \
                             -to   [get_cells -hier -filter {NAME =~ *wr_ptr_gray_sync1_reg*}] 10.000
set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *rd_ptr_gray_reg*}] \
                             -to   [get_cells -hier -filter {NAME =~ *rd_ptr_gray_sync1_reg*}] 10.000