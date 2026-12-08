`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// uart_rx: 8N1 receiver with 16x oversampling
//   Detects the falling edge of the start bit, samples in the middle of every
//   bit, and checks the stop bit. rx_done pulses for one clock when a byte with
//   a valid stop bit has been received. rx_error pulses on a framing error.
//   rxd is passed through a two-flop synchroniser.
// -----------------------------------------------------------------------------
module uart_rx
(
    input            clk,
    input            rst,
    input            rxd,
    input            baud_tick_16x,
    output reg       rx_done,
    output reg [7:0] rx_data,
    output reg       rx_error
);

    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0] state;
    reg       rxd_sync1;
    reg       rxd_sync2;
    reg       rxd_prev;
    reg [7:0] shift_reg;
    reg [2:0] bit_count;
    reg [3:0] sample_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= IDLE;
            rxd_sync1    <= 1;
            rxd_sync2    <= 1;
            rxd_prev     <= 1;
            shift_reg    <= 0;
            bit_count    <= 0;
            sample_count <= 0;
            rx_data      <= 0;
            rx_done      <= 0;
            rx_error     <= 0;
        end
        else begin
            rxd_sync1 <= rxd;
            rxd_sync2 <= rxd_sync1;
            rxd_prev  <= rxd_sync2;
            rx_done   <= 0;
            rx_error  <= 0;

            case (state)
                IDLE: begin
                    if (rxd_prev == 1'b1 && rxd_sync2 == 1'b0) begin   // falling edge
                        state        <= START;
                        sample_count <= 0;
                    end
                end

                START: begin
                    if (baud_tick_16x) begin
                        if (sample_count == 4'd7) begin                // middle of start bit
                            if (rxd_sync2 == 1'b0) begin
                                bit_count    <= 0;
                                sample_count <= 0;
                                state        <= DATA;
                            end
                            else begin
                                state <= IDLE;                         // false start
                            end
                        end
                        else begin
                            sample_count <= sample_count + 1;
                        end
                    end
                end

                DATA: begin
                    if (baud_tick_16x) begin
                        if (sample_count == 4'd15) begin               // middle of data bit
                            shift_reg    <= {rxd_sync2, shift_reg[7:1]};
                            sample_count <= 0;
                            if (bit_count == 3'd7)
                                state <= STOP;
                            else
                                bit_count <= bit_count + 1;
                        end
                        else begin
                            sample_count <= sample_count + 1;
                        end
                    end
                end

                STOP: begin
                    if (baud_tick_16x) begin
                        if (sample_count == 4'd15) begin               // middle of stop bit
                            if (rxd_sync2 == 1'b1) begin
                                rx_data <= shift_reg;
                                rx_done <= 1;
                            end
                            else begin
                                rx_error <= 1;                         // framing error
                            end
                            state        <= IDLE;
                            sample_count <= 0;
                        end
                        else begin
                            sample_count <= sample_count + 1;
                        end
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
