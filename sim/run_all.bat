@echo off
rem Runs every testbench with Icarus Verilog (iverilog + vvp). Usage: sim\run_all.bat (from anywhere)
rem Waveforms (*.vcd) are written to sim\build and can be opened with GTKWave.
cd /d "%~dp0\.."
if not exist sim\build mkdir sim\build

call :run tb_baud_gen       rtl\baud_gen.v tb\tb_baud_gen.v
call :run tb_fifo           rtl\tx_fifo.v tb\tb_fifo.v
call :run tb_uart_tx        rtl\baud_gen.v rtl\uart_tx.v tb\tb_uart_tx.v
call :run tb_uart_rx        rtl\baud_gen.v rtl\uart_rx.v tb\tb_uart_rx.v
call :run tb_uart_top       rtl\baud_gen.v rtl\uart_tx.v rtl\uart_rx.v rtl\uart_top.v tb\tb_uart_top.v
call :run tb_uart_fifo_top  rtl\baud_gen.v rtl\uart_tx.v rtl\uart_rx.v rtl\tx_fifo.v rtl\rx_fifo.v rtl\uart_fifo_top.v tb\tb_uart_fifo_top.v
goto :eof

:run
set TOP=%1
shift
iverilog -g2005 -s %TOP% -o sim\build\%TOP%.vvp %1 %2 %3 %4 %5 %6 %7 %8
if errorlevel 1 (echo %TOP%: COMPILE ERROR & goto :eof)
pushd sim\build
vvp %TOP%.vvp | findstr /C:"PASS" /C:"FAIL"
popd
goto :eof
