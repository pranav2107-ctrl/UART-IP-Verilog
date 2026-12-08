`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// tx_fifo: 8-deep, 8-bit synchronous FIFO (transmit side)
//   data_out is registered: it is valid one clock after rd_en.
// -----------------------------------------------------------------------------
module tx_fifo
(
    input            clk,
    input            rst,
    input            wr_en,
    input            rd_en,
    input      [7:0] data_in,
    output reg [7:0] data_out,
    output           full,
    output           empty
);

    reg [7:0] mem [0:7];
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;
    reg [3:0] count;

    assign empty = (count == 0);
    assign full  = (count == 8);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_ptr   <= 0;
            rd_ptr   <= 0;
            count    <= 0;
            data_out <= 0;
        end
        else begin
            if (wr_en && !full && !(rd_en && !empty)) begin          // write only
                mem[wr_ptr] <= data_in;
                wr_ptr      <= wr_ptr + 1;
                count       <= count + 1;
            end
            else if (rd_en && !empty && !(wr_en && !full)) begin     // read only
                data_out <= mem[rd_ptr];
                rd_ptr   <= rd_ptr + 1;
                count    <= count - 1;
            end
            else if (wr_en && !full && rd_en && !empty) begin       // read and write
                mem[wr_ptr] <= data_in;
                data_out    <= mem[rd_ptr];
                wr_ptr      <= wr_ptr + 1;
                rd_ptr      <= rd_ptr + 1;
                count       <= count;
            end
        end
    end

endmodule
