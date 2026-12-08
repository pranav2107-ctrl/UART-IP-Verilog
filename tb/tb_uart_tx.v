`timescale 1ns / 1ps
// Checks the transmitter: correct 8N1 frame, every edge on a bit boundary, busy/done flags.
module tb_uart_tx;

    localparam BIT   = 160;               // clocks per bit (scaled-down clock)
    localparam BITNS = BIT * 10;          // ns per bit

    reg        clk, rst, tx_start;
    reg  [7:0] tx_data;
    wire       baud_tick, baud_tick_16x, txd, tx_done, tx_busy;

    integer errors, done_cnt, i, j, t_first, first;
    reg [7:0] got;
    reg [7:0] list [0:5];

    baud_gen #(.FREQ(1536000), .BAUD_RATE(9600)) bg
    (
        .clk(clk), .rst(rst), .baud_tick(baud_tick), .baud_tick_16x(baud_tick_16x)
    );

    uart_tx dut
    (
        .clk(clk), .rst(rst), .baud_tick(baud_tick), .tx_start(tx_start),
        .tx_data(tx_data), .tx_done(tx_done), .txd(txd), .tx_busy(tx_busy)
    );

    always #5 clk = ~clk;

    // tx_done must come exactly 10 bit periods after the start bit began (the stop bit lasts a full bit);
    // the +10 ns is the clock in which this block samples the registered pulse
    always @(posedge clk) begin
        if (tx_done) begin
            done_cnt = done_cnt + 1;
            if (($time - t_first) != (10 * BITNS + 10)) begin
                errors = errors + 1;
                $display("FAIL: tx_done came %0d ns after the start bit (expected %0d)", $time - t_first, 10 * BITNS + 10);
            end
        end
    end

    // every change on txd must fall on a bit boundary counted from the first falling edge
    always @(txd) begin
        if (first) begin
            t_first = $time;
            first = 0;
        end
        else if ((($time - t_first) % BITNS) != 0) begin
            errors = errors + 1;
            $display("FAIL: txd changed off a bit boundary at %0d ns", $time);
        end
    end

    initial begin
        $dumpfile("tb_uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);
    end

    initial begin
        errors = 0; done_cnt = 0; first = 0; t_first = 0;
        list[0] = 8'hA5; list[1] = 8'h01; list[2] = 8'h3C;
        list[3] = 8'hFF; list[4] = 8'h00; list[5] = 8'h80;
        clk = 0; rst = 1; tx_start = 0; tx_data = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (5) @(posedge clk);

        if (txd !== 1'b1 || tx_busy !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: line must idle high and not busy");
        end

        for (i = 0; i < 6; i = i + 1) begin
            repeat (3 + 29 * i) @(posedge clk);            // different phase against the baud ticks
            #1 tx_data = list[i]; tx_start = 1;
            @(posedge clk);
            #1 tx_start = 0;
            first = 1;
            @(negedge txd);
            repeat (BIT / 2) @(posedge clk);                // middle of start bit
            if (txd !== 1'b0) begin
                errors = errors + 1;
                $display("FAIL: start bit not low (byte %h)", list[i]);
            end
            if (tx_busy !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: tx_busy not high during frame");
            end
            for (j = 0; j < 8; j = j + 1) begin
                repeat (BIT) @(posedge clk);
                got[j] = txd;
            end
            repeat (BIT) @(posedge clk);                    // middle of stop bit
            if (txd !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: stop bit not high (byte %h)", list[i]);
            end
            if (got !== list[i]) begin
                errors = errors + 1;
                $display("FAIL: sent %h but frame carries %h", list[i], got);
            end
            repeat (BIT) @(posedge clk);
            if (done_cnt != i + 1 || tx_busy !== 1'b0) begin
                errors = errors + 1;
                $display("FAIL: done pulses = %0d (expected %0d), busy = %b", done_cnt, i + 1, tx_busy);
            end
            first = 0;
        end

        if (errors == 0) $display("tb_uart_tx: PASS (6 frames)");
        else             $display("tb_uart_tx: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
