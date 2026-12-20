read_liberty $::env(LIB)
read_verilog results/risc8_uart_top.synth.v
link_design risc8_uart_top
read_sdc constraints/risc8_uart.sdc
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold 0.40 [get_clocks clk]
report_checks -sort_by_slack -path_delay min -format full_clock_expanded -group_path_count 1
report_worst_slack -max
report_worst_slack -min
