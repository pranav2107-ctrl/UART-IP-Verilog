`timescale 1ns / 1ps
// Checks the receiver: valid frames at different phases, back-to-back frames,
// a framing error and a false start (glitch).
module tb_uart_rx;

    localparam BIT = 160;

    reg        clk, rst, rxd;
    wire       baud_tick, baud_tick_16x, rx_done, rx_error;
    wire [7:0] rx_data;

    integer errors, done_cnt, err_cnt, i;
    reg [7:0] last_data;

    baud_gen #(.FREQ(1536000), .BAUD_RATE(9600)) bg
    (
        .clk(clk), .rst(rst), .baud_tick(baud_tick), .baud_tick_16x(baud_tick_16x)
    );

    uart_rx dut
    (
        .clk(clk), .rst(rst), .rxd(rxd), .baud_tick_16x(baud_tick_16x),
        .rx_done(rx_done), .rx_data(rx_data), .rx_error(rx_error)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rx_done)  begin done_cnt = done_cnt + 1; last_data = rx_data; end
        if (rx_error) err_cnt = err_cnt + 1;
    end

    // drive one frame; 'stop' is the level of the stop bit
    task send_frame;
        input [7:0] data;
        input       stop;
        integer k;
        begin
            #1 rxd = 0;                                  // start bit
            repeat (BIT) @(posedge clk);
            for (k = 0; k < 8; k = k + 1) begin
                #1 rxd = data[k];
                repeat (BIT) @(posedge clk);
            end
            #1 rxd = stop;
            repeat (BIT) @(posedge clk);
        end
    endtask

    task expect_byte;
        input [7:0] data;
        input [31:0] count_after;
        begin
            repeat (4) @(posedge clk);
            if (done_cnt != count_after || last_data !== data) begin
                errors = errors + 1;
                $display("FAIL: expected byte %h (count %0d), got %h (count %0d)",
                         data, count_after, last_data, done_cnt);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_uart_rx.vcd");
        $dumpvars(0, tb_uart_rx);
    end

    initial begin
        errors = 0; done_cnt = 0; err_cnt = 0; last_data = 0;
        clk = 0; rst = 1; rxd = 1;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (10) @(posedge clk);

        // frames at different phases against the 16x ticks
        repeat (3) @(posedge clk);       send_frame(8'hA5, 1);  expect_byte(8'hA5, 1);
        repeat (7) @(posedge clk);       send_frame(8'h01, 1);  expect_byte(8'h01, 2);
        repeat (13) @(posedge clk);      send_frame(8'h80, 1);  expect_byte(8'h80, 3);
        repeat (29) @(posedge clk);      send_frame(8'h3C, 1);  expect_byte(8'h3C, 4);

        // back-to-back frames: next start bit right after the stop bit
        send_frame(8'h5A, 1);
        send_frame(8'hC3, 1);
        expect_byte(8'hC3, 6);

        // framing error: stop bit low -> rx_error, no rx_done
        repeat (11) @(posedge clk);
        send_frame(8'hFF, 0);
        #1 rxd = 1;
        repeat (BIT) @(posedge clk);
        if (err_cnt != 1 || done_cnt != 6) begin
            errors = errors + 1;
            $display("FAIL: framing error not reported correctly (err=%0d done=%0d)", err_cnt, done_cnt);
        end

        // false start: a 3-clock glitch must be ignored
        repeat (20) @(posedge clk);
        #1 rxd = 0;
        repeat (3) @(posedge clk);
        #1 rxd = 1;
        repeat (3 * BIT) @(posedge clk);
        if (done_cnt != 6 || err_cnt != 1) begin
            errors = errors + 1;
            $display("FAIL: glitch was accepted as data (done=%0d err=%0d)", done_cnt, err_cnt);
        end

        // still works afterwards
        send_frame(8'h96, 1);
        expect_byte(8'h96, 7);

        if (errors == 0) $display("tb_uart_rx: PASS (7 valid frames, 1 framing error, 1 glitch)");
        else             $display("tb_uart_rx: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
