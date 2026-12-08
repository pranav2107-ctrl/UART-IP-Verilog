`timescale 1ns / 1ps
// Loopback test of uart_top: txd is wired to rxd; every byte sent must come back.
module tb_uart_top;

    reg        clk, rst, tx_start;
    reg  [7:0] tx_data;
    wire       txd, rx_done, tx_done, tx_busy, rx_error;
    wire [7:0] rx_data;

    integer errors, rx_cnt, i;
    reg [7:0] list [0:7];
    reg [7:0] rcv  [0:7];

    uart_top #(.FREQ(1536000), .BAUD_RATE(9600)) dut
    (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .rxd(txd), .txd(txd), .rx_data(rx_data), .rx_done(rx_done),
        .tx_done(tx_done), .tx_busy(tx_busy), .rx_error(rx_error)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rx_done) begin
            if (rx_cnt < 8) rcv[rx_cnt] = rx_data;
            rx_cnt = rx_cnt + 1;
        end
        if (rx_error) begin
            errors = errors + 1;
            $display("FAIL: framing error in loopback");
        end
    end

    initial begin
        $dumpfile("tb_uart_top.vcd");
        $dumpvars(0, tb_uart_top);
    end

    initial begin
        errors = 0; rx_cnt = 0;
        list[0] = 8'h55; list[1] = 8'hA5; list[2] = 8'h00; list[3] = 8'hFF;
        list[4] = 8'h01; list[5] = 8'h80; list[6] = 8'h3C; list[7] = 8'hC3;
        clk = 0; rst = 1; tx_start = 0; tx_data = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (5) @(posedge clk);

        for (i = 0; i < 8; i = i + 1) begin
            repeat (2 + 11 * i) @(posedge clk);
            #1 tx_data = list[i]; tx_start = 1;
            @(posedge clk);
            #1 tx_start = 0;
            @(posedge tx_done);
        end
        repeat (3 * 160) @(posedge clk);

        if (rx_cnt != 8) begin
            errors = errors + 1;
            $display("FAIL: received %0d bytes, expected 8", rx_cnt);
        end
        for (i = 0; i < 8; i = i + 1)
            if (rcv[i] !== list[i]) begin
                errors = errors + 1;
                $display("FAIL: byte %0d sent %h received %h", i, list[i], rcv[i]);
            end

        if (errors == 0) $display("tb_uart_top: PASS (8 bytes through the loopback)");
        else             $display("tb_uart_top: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
