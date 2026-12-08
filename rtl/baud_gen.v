`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// baud_gen: baud-rate generator
//   baud_tick      : one-clock pulse every bit period (1x baud rate)
//   baud_tick_16x  : one-clock pulse 16 times per bit period (RX oversampling)
// Both ticks come from the same counter, so the TX bit timing and the RX
// sampling stay aligned.
// -----------------------------------------------------------------------------
module baud_gen
#(
    parameter FREQ      = 100000000,   // system clock frequency in Hz
    parameter BAUD_RATE = 9600
)
(
    input      clk,
    input      rst,
    output reg baud_tick,
    output reg baud_tick_16x
);

    localparam DIV16 = FREQ / (BAUD_RATE * 16);   // clock cycles per 16x tick

    reg [15:0] counter;
    reg [3:0]  phase;                              // counts 16x ticks, 0..15

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter       <= 0;
            phase         <= 0;
            baud_tick     <= 0;
            baud_tick_16x <= 0;
        end
        else begin
            baud_tick     <= 0;
            baud_tick_16x <= 0;
            if (counter == DIV16 - 1) begin
                counter       <= 0;
                baud_tick_16x <= 1;
                phase         <= phase + 1;
                if (phase == 15)
                    baud_tick <= 1;
            end
            else begin
                counter <= counter + 1;
            end
        end
    end

endmodule
