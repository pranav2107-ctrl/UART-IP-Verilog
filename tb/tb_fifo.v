`timescale 1ns / 1ps
// Checks tx_fifo (rx_fifo is identical): order, full/empty flags, overflow/underflow, simultaneous read+write.
module tb_fifo;

    reg        clk, rst, wr_en, rd_en;
    reg  [7:0] data_in;
    wire [7:0] data_out;
    wire       full, empty;
    integer errors, i;

    tx_fifo dut
    (
        .clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
        .data_in(data_in), .data_out(data_out), .full(full), .empty(empty)
    );

    always #5 clk = ~clk;

    task push;
        input [7:0] d;
        begin
            #1 wr_en = 1; data_in = d;
            @(posedge clk);
            #1 wr_en = 0;
        end
    endtask

    task pop_check;
        input [7:0] expected;
        begin
            #1 rd_en = 1;
            @(posedge clk);
            #1 rd_en = 0;
            @(posedge clk);
            if (data_out !== expected) begin
                errors = errors + 1;
                $display("FAIL: popped %h, expected %h", data_out, expected);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_fifo.vcd");
        $dumpvars(0, tb_fifo);
    end

    initial begin
        errors = 0;
        clk = 0; rst = 1; wr_en = 0; rd_en = 0; data_in = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        @(posedge clk);
        if (empty !== 1'b1 || full !== 1'b0) begin errors = errors + 1; $display("FAIL: flags after reset"); end

        for (i = 0; i < 8; i = i + 1) push(8'hA0 + i);
        #1 if (full !== 1'b1 || empty !== 1'b0) begin errors = errors + 1; $display("FAIL: not full after 8 writes"); end
        push(8'hEE);                                    // overflow: must be ignored
        for (i = 0; i < 8; i = i + 1) pop_check(8'hA0 + i);
        #1 if (empty !== 1'b1 || full !== 1'b0) begin errors = errors + 1; $display("FAIL: not empty after 8 reads"); end
        #1 rd_en = 1; @(posedge clk); #1 rd_en = 0;      // underflow: must be ignored
        @(posedge clk);
        #1 if (empty !== 1'b1) begin errors = errors + 1; $display("FAIL: underflow changed the state"); end

        // simultaneous read and write keeps the count
        push(8'h11); push(8'h22);
        #1 wr_en = 1; rd_en = 1; data_in = 8'h33;
        @(posedge clk);
        #1 wr_en = 0; rd_en = 0;
        @(posedge clk);
        if (data_out !== 8'h11) begin errors = errors + 1; $display("FAIL: simultaneous read returned %h", data_out); end
        pop_check(8'h22);
        pop_check(8'h33);
        #1 if (empty !== 1'b1) begin errors = errors + 1; $display("FAIL: not empty at the end"); end

        if (errors == 0) $display("tb_fifo: PASS");
        else             $display("tb_fifo: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
