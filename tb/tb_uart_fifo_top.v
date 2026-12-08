`timescale 1ns / 1ps
// Loopback test of uart_fifo_top: 8 bytes are written into the TX FIFO in a burst,
// travel through the serial loop, and are read back from the RX FIFO.
module tb_uart_fifo_top;

    reg        clk, rst, wr_en, rd_en;
    reg  [7:0] wr_data;
    wire [7:0] rd_data;
    wire       tx_full, tx_empty, rx_full, rx_empty, txd, rx_error;

    integer errors, n, i, timeout;
    reg [7:0] got [0:7];

    uart_fifo_top #(.FREQ(1536000), .BAUD_RATE(9600)) dut
    (
        .clk(clk), .rst(rst),
        .wr_en(wr_en), .wr_data(wr_data), .tx_full(tx_full), .tx_empty(tx_empty),
        .rd_en(rd_en), .rd_data(rd_data), .rx_full(rx_full), .rx_empty(rx_empty),
        .rxd(txd), .txd(txd), .rx_error(rx_error)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_uart_fifo_top.vcd");
        $dumpvars(0, tb_uart_fifo_top);
    end

    initial begin
        errors = 0; n = 0; timeout = 0;
        clk = 0; rst = 1; wr_en = 0; rd_en = 0; wr_data = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (5) @(posedge clk);

        if (tx_empty !== 1'b1 || rx_empty !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL: FIFOs must be empty after reset");
        end

        // burst write: 8 bytes, one per clock
        for (i = 0; i < 8; i = i + 1) begin
            #1 wr_en = 1; wr_data = 8'h10 + (i * 8'h11);
            @(posedge clk);
        end
        #1 wr_en = 0;

        // read the bytes back as they arrive
        while (n < 8 && timeout < 40000) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (!rx_empty) begin
                #1 rd_en = 1;
                @(posedge clk);
                #1 rd_en = 0;
                @(posedge clk);
                got[n] = rd_data;
                n = n + 1;
            end
        end

        if (n != 8) begin
            errors = errors + 1;
            $display("FAIL: only %0d of 8 bytes arrived", n);
        end
        for (i = 0; i < 8; i = i + 1)
            if (n > i && got[i] !== (8'h10 + (i * 8'h11))) begin
                errors = errors + 1;
                $display("FAIL: byte %0d expected %h got %h", i, 8'h10 + (i * 8'h11), got[i]);
            end

        repeat (400) @(posedge clk);
        if (tx_empty !== 1'b1 || rx_empty !== 1'b1 || rx_error !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: FIFOs must be empty at the end (tx_empty=%b rx_empty=%b)", tx_empty, rx_empty);
        end

        if (errors == 0) $display("tb_uart_fifo_top: PASS (8 bytes through TX FIFO, UART loop, RX FIFO)");
        else             $display("tb_uart_fifo_top: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
