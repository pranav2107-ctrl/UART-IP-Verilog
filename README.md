# UART IP Core in Verilog

A synthesizable 8N1 UART in plain Verilog-2001: baud-rate generator, transmitter, receiver with 16x oversampling, and optional 8-byte TX and RX FIFOs. Includes self-checking testbenches.

**Author:** Bapanapalle Pranav

---

![UART architecture](docs/uart_architecture.png)

![UART frame](docs/uart_frame.png)

## Modules

`baud_gen` produces `baud_tick` (once per bit) and `baud_tick_16x` (16 times per bit) from one counter, so TX timing and RX sampling stay aligned. The divider is `FREQ / (BAUD_RATE * 16)`, rounded down, so the actual baud rate is slightly off. At 100 MHz the error is 0.006 % at 9600 baud and 0.47 % at 115200 baud; very high baud rates need a faster clock.

| Module | Purpose |
| --- | --- |
| `baud_gen` | Baud-rate generator, parameters `FREQ` (default 100 MHz) and `BAUD_RATE` (default 9600) |
| `uart_tx` | Transmitter. Pulse `tx_start` with `tx_data` while `tx_busy` is low. The start bit begins on a baud tick, so every bit lasts exactly one bit period. `tx_done` pulses at the end of the stop bit |
| `uart_rx` | Receiver. Detects the start bit, samples in the middle of each bit and checks the stop bit. `rx_done` pulses with `rx_data`, `rx_error` pulses on a framing error. `rxd` goes through a two-flop synchroniser |
| `tx_fifo`, `rx_fifo` | 8 x 8 synchronous FIFOs, `data_out` is valid one clock after `rd_en` |
| `uart_top` | `baud_gen` + `uart_tx` + `uart_rx` |
| `uart_fifo_top` | `uart_top` plus both FIFOs and a TX controller: write bytes with `wr_en`, read bytes with `rd_en` |

Example:

```verilog
uart_top #(.FREQ(100000000), .BAUD_RATE(115200)) u_uart (
    .clk(clk), .rst(rst),
    .tx_start(tx_start), .tx_data(tx_data), .tx_busy(tx_busy), .tx_done(tx_done), .txd(uart_txd),
    .rxd(uart_rxd), .rx_data(rx_data), .rx_done(rx_done), .rx_error(rx_error)
);
```

## Repository structure

```
UART-IP-Verilog/
├── README.md
├── LICENSE
├── .gitignore
├── rtl/   baud_gen.v  uart_tx.v  uart_rx.v  tx_fifo.v  rx_fifo.v  uart_top.v  uart_fifo_top.v
├── tb/    tb_baud_gen.v  tb_uart_tx.v  tb_uart_rx.v  tb_uart_top.v  tb_uart_fifo_top.v  tb_fifo.v
├── sim/   run_all.sh  run_all.bat
└── docs/  uart_architecture.png  uart_frame.png
```

## How to simulate

Install [Icarus Verilog](https://bleyer.org/icarus/) (Windows) or `sudo apt install iverilog gtkwave` (Linux), then run every testbench:

```bash
./sim/run_all.sh        # Linux / macOS / Git Bash
sim\run_all.bat         # Windows
```

Each testbench prints one `PASS` or `FAIL` line. To run one by hand, for example the loopback test:

```bash
iverilog -g2005 -s tb_uart_top -o tb_uart_top.vvp rtl/baud_gen.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v tb/tb_uart_top.v
vvp tb_uart_top.vvp
```

Every testbench dumps a `.vcd` waveform that opens in GTKWave. In Vivado or Questa, add `rtl/*` as design sources, a testbench as a simulation source, and set it as the top module.

The testbenches use a scaled-down clock (`FREQ = 1536000`), so a bit takes 160 clocks instead of 10,417. The core itself defaults to a 100 MHz clock.

| Testbench | What it checks |
| --- | --- |
| `tb_baud_gen` | 16x tick every 10 clocks, 1x tick every 160 clocks, ticks aligned |
| `tb_uart_tx` | correct 8N1 frame, every edge on a bit boundary, stop bit length, busy and done flags |
| `tb_uart_rx` | frames at different phases, back-to-back frames, framing error, glitch rejection |
| `tb_uart_top` | 8 bytes through a TX to RX loopback |
| `tb_uart_fifo_top` | 8-byte burst through the TX FIFO, serial loop and RX FIFO |
| `tb_fifo` | order, full and empty flags, overflow, underflow, simultaneous read and write |

## Limitations

- 8N1 only: no parity, no hardware flow control
- The testbenches check functionality at a scaled clock, not timing on a specific FPGA

## License

Released under the [MIT License](LICENSE).
