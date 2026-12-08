`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// uart_top: baud generator + transmitter + receiver
// -----------------------------------------------------------------------------
module uart_top
#(
    parameter FREQ      = 100000000,
    parameter BAUD_RATE = 9600
)
(
    input        clk,
    input        rst,
    input        tx_start,
    input  [7:0] tx_data,
    input        rxd,
    output       txd,
    output [7:0] rx_data,
    output       rx_done,
    output       tx_done,
    output       tx_busy,
    output       rx_error
);

    wire baud_tick;
    wire baud_tick_16x;

    baud_gen #(.FREQ(FREQ), .BAUD_RATE(BAUD_RATE)) baud
    (
        .clk(clk),
        .rst(rst),
        .baud_tick(baud_tick),
        .baud_tick_16x(baud_tick_16x)
    );

    uart_tx tx
    (
        .clk(clk),
        .rst(rst),
        .baud_tick(baud_tick),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_done(tx_done),
        .txd(txd),
        .tx_busy(tx_busy)
    );

    uart_rx rx
    (
        .clk(clk),
        .rst(rst),
        .rxd(rxd),
        .baud_tick_16x(baud_tick_16x),
        .rx_done(rx_done),
        .rx_data(rx_data),
        .rx_error(rx_error)
    );

endmodule
