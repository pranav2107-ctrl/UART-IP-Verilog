`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// uart_tx: 8N1 transmitter
//   Pulse tx_start for one clock with tx_data valid while tx_busy is low.
//   The start bit begins on a baud_tick, so every bit lasts exactly one bit
//   period. tx_done pulses for one clock at the end of the stop bit.
// -----------------------------------------------------------------------------
module uart_tx
(
    input            clk,
    input            rst,
    input            baud_tick,
    input            tx_start,
    input      [7:0] tx_data,
    output reg       tx_done,
    output reg       txd,
    output reg       tx_busy
);

    localparam IDLE  = 3'd0;
    localparam WAIT  = 3'd1;   // wait for the next baud tick to begin the start bit
    localparam START = 3'd2;
    localparam DATA  = 3'd3;
    localparam STOP  = 3'd4;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= IDLE;
            shift_reg   <= 0;
            bit_counter <= 0;
            txd         <= 1;
            tx_done     <= 0;
            tx_busy     <= 0;
        end
        else begin
            tx_done <= 0;

            case (state)
                IDLE: begin
                    txd <= 1;
                    if (tx_start) begin
                        shift_reg <= tx_data;
                        tx_busy   <= 1;
                        state     <= WAIT;
                    end
                end

                WAIT: begin
                    if (baud_tick) begin
                        txd   <= 0;                       // start bit begins here
                        state <= START;
                    end
                end

                START: begin
                    if (baud_tick) begin                  // start bit lasted one bit period
                        txd         <= shift_reg[0];      // data bit 0
                        shift_reg   <= {1'b0, shift_reg[7:1]};
                        bit_counter <= 0;
                        state       <= DATA;
                    end
                end

                DATA: begin
                    if (baud_tick) begin
                        if (bit_counter == 7) begin
                            txd   <= 1;                   // stop bit
                            state <= STOP;
                        end
                        else begin
                            txd         <= shift_reg[0];
                            shift_reg   <= {1'b0, shift_reg[7:1]};
                            bit_counter <= bit_counter + 1;
                        end
                    end
                end

                STOP: begin
                    if (baud_tick) begin                  // stop bit lasted one bit period
                        tx_done <= 1;
                        tx_busy <= 0;
                        state   <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
