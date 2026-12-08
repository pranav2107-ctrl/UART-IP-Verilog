`timescale 1ns / 1ps
// Checks the baud generator timing with a scaled-down clock (one 16x tick every 10 clocks).
module tb_baud_gen;

    localparam FREQ = 1536000, BAUD = 9600;
    localparam DIV16 = 10;              // clocks between 16x ticks
    localparam BIT   = 160;             // clocks between 1x ticks

    reg  clk, rst;
    wire baud_tick, baud_tick_16x;
    integer cyc, last16, lastb, n16, nb, errors;
    reg     have16, haveb;

    baud_gen #(.FREQ(FREQ), .BAUD_RATE(BAUD)) dut
    (
        .clk(clk), .rst(rst), .baud_tick(baud_tick), .baud_tick_16x(baud_tick_16x)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        cyc <= cyc + 1;
        if (baud_tick_16x) begin
            n16 <= n16 + 1;
            if (have16 && (cyc - last16) != DIV16) begin
                errors = errors + 1;
                $display("FAIL: 16x tick gap = %0d clocks (expected %0d)", cyc - last16, DIV16);
            end
            last16 <= cyc;
            have16 <= 1;
        end
        if (baud_tick) begin
            nb <= nb + 1;
            if (!baud_tick_16x) begin
                errors = errors + 1;
                $display("FAIL: baud_tick without a 16x tick");
            end
            if (haveb && (cyc - lastb) != BIT) begin
                errors = errors + 1;
                $display("FAIL: baud tick gap = %0d clocks (expected %0d)", cyc - lastb, BIT);
            end
            lastb <= cyc;
            haveb <= 1;
        end
    end

    initial begin
        $dumpfile("tb_baud_gen.vcd");
        $dumpvars(0, tb_baud_gen);
    end

    initial begin
        errors = 0; cyc = 0; last16 = 0; lastb = 0; n16 = 0; nb = 0; have16 = 0; haveb = 0;
        clk = 0; rst = 1;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (4000) @(posedge clk);
        if (n16 < 390 || nb < 24) begin
            errors = errors + 1;
            $display("FAIL: too few ticks (16x=%0d, 1x=%0d)", n16, nb);
        end
        if (errors == 0) $display("tb_baud_gen: PASS (16x ticks=%0d, 1x ticks=%0d)", n16, nb);
        else             $display("tb_baud_gen: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
