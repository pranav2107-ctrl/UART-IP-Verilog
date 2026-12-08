#!/usr/bin/env bash
# Runs every testbench with Icarus Verilog (iverilog + vvp).   Usage:  ./sim/run_all.sh
# Waveforms (*.vcd) are written to sim/build and can be opened with GTKWave.
set -u
cd "$(dirname "$0")/.."
mkdir -p sim/build
fail=0

run() {                       # run <top module> <source files...>
    top=$1; shift
    if ! iverilog -g2005 -s "$top" -o "sim/build/$top.vvp" "$@"; then
        echo "$top: COMPILE ERROR"; fail=1; return
    fi
    out=$(cd sim/build && vvp "$top.vvp")
    echo "$out" | grep -E "PASS|FAIL" || { echo "$top: no result line"; fail=1; }
    echo "$out" | grep -q "FAIL" && fail=1
}

run tb_baud_gen       rtl/baud_gen.v tb/tb_baud_gen.v
run tb_fifo           rtl/tx_fifo.v tb/tb_fifo.v
run tb_uart_tx        rtl/baud_gen.v rtl/uart_tx.v tb/tb_uart_tx.v
run tb_uart_rx        rtl/baud_gen.v rtl/uart_rx.v tb/tb_uart_rx.v
run tb_uart_top       rtl/baud_gen.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v tb/tb_uart_top.v
run tb_uart_fifo_top  rtl/baud_gen.v rtl/uart_tx.v rtl/uart_rx.v rtl/tx_fifo.v rtl/rx_fifo.v rtl/uart_fifo_top.v tb/tb_uart_fifo_top.v

if [ $fail -eq 0 ]; then echo "ALL TESTBENCHES PASSED"; else echo "SOME TESTBENCHES FAILED"; fi
exit $fail
