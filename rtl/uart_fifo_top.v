`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// uart_fifo_top: UART with an 8-byte TX FIFO and an 8-byte RX FIFO
//   Host side : write bytes with wr_en/wr_data (stalls when tx_full),
//               read bytes with rd_en; rd_data is valid one clock after rd_en.
//   A small controller moves bytes from the TX FIFO into the transmitter.
//   Received bytes are written into the RX FIFO (dropped if it is full).
// -----------------------------------------------------------------------------
module uart_fifo_top
#(
    parameter FREQ      = 100000000,
    parameter BAUD_RATE = 9600
)
(
    input        clk,
    input        rst,
    // host side
    input        wr_en,
    input  [7:0] wr_data,
    output       tx_full,
    output       tx_empty,
    input        rd_en,
    output [7:0] rd_data,
    output       rx_full,
    output       rx_empty,
    // serial side
    input        rxd,
    output       txd,
    output       rx_error
);

    wire       baud_tick;
    wire       baud_tick_16x;
    wire       tx_busy;
    wire       tx_done;
    wire       rx_done;
    wire [7:0] rx_data;
    wire [7:0] tx_fifo_dout;

    reg        tx_fifo_rd;
    reg        tx_start;
    reg [1:0]  txc;

    baud_gen #(.FREQ(FREQ), .BAUD_RATE(BAUD_RATE)) baud
    (
        .clk(clk), .rst(rst),
        .baud_tick(baud_tick), .baud_tick_16x(baud_tick_16x)
    );

    tx_fifo txf
    (
        .clk(clk), .rst(rst),
        .wr_en(wr_en), .rd_en(tx_fifo_rd),
        .data_in(wr_data), .data_out(tx_fifo_dout),
        .full(tx_full), .empty(tx_empty)
    );

    uart_tx tx
    (
        .clk(clk), .rst(rst), .baud_tick(baud_tick),
        .tx_start(tx_start), .tx_data(tx_fifo_dout),
        .tx_done(tx_done), .txd(txd), .tx_busy(tx_busy)
    );

    uart_rx rx
    (
        .clk(clk), .rst(rst), .rxd(rxd), .baud_tick_16x(baud_tick_16x),
        .rx_done(rx_done), .rx_data(rx_data), .rx_error(rx_error)
    );

    rx_fifo rxf
    (
        .clk(clk), .rst(rst),
        .wr_en(rx_done), .rd_en(rd_en),
        .data_in(rx_data), .data_out(rd_data),
        .full(rx_full), .empty(rx_empty)
    );

    // TX controller: pop a byte from the FIFO and hand it to the transmitter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            txc        <= 0;
            tx_fifo_rd <= 0;
            tx_start   <= 0;
        end
        else begin
            case (txc)
                2'd0: begin                               // idle: look for a byte
                    if (!tx_empty && !tx_busy && !tx_start) begin
                        tx_fifo_rd <= 1;
                        txc        <= 2'd1;
                    end
                end
                2'd1: begin                               // FIFO read in progress
                    tx_fifo_rd <= 0;
                    txc        <= 2'd2;
                end
                2'd2: begin                               // data_out is now valid
                    tx_start <= 1;
                    txc      <= 2'd3;
                end
                2'd3: begin                               // transmitter has latched the byte
                    tx_start <= 0;
                    txc      <= 2'd0;
                end
            endcase
        end
    end

endmodule
