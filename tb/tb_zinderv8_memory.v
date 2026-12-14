`timescale  1ns/1ps

module tb_zinderv8_memory;

    reg         clk;
    reg [7:0]   address, data_in;
    reg         write_enable;

    wire [7:0]  data_out;

    integer error = 0;

    zinderv8_memory dut(
        .clk(clk),
        .address(address),
        .data_in(data_in),
        .write_enable(write_enable),
        .data_out(data_out)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_zinderv8_memory.vcd");
        $dumpvars(0, tb_zinderv8_memory);

        clk = 0;
        address = 8'h00;
        data_in = 8'h00;
        write_enable = 0;

        write_enable = 1;

        address = 8'h00; data_in = 8'h10; @(negedge clk); /* LDA #05 */
        address = 8'h01; data_in = 8'h05; @(negedge clk); /* operand */
        address = 8'h02; data_in = 8'h20; @(negedge clk); /* ADD $80 */
        address = 8'h03; data_in = 8'h80; @(negedge clk); /* operand */
        address = 8'h04; data_in = 8'h30; @(negedge clk); /* STA $85 */
        address = 8'h05; data_in = 8'h85; @(negedge clk); /* operand */
        address = 8'h06; data_in = 8'hF0; @(negedge clk); /* HALT    */
        address = 8'h80; data_in = 8'h03; @(negedge clk); /* data    */

        write_enable = 0;

        address = 8'h00;
        #1;
        if (data_out == 8'h10) begin
            $display("PASS: mem[00] = %h", data_out);
        end else begin
            $display("FAIL: mem[00] = %h, expected 10", data_out);
            error = error + 1;
        end

        address = 8'h01;
        #1;
        if (data_out == 8'h05) begin
            $display("PASS: mem[01] = %h", data_out);
        end else begin
            $display("FAIL: mem[01] = %h, expected 05", data_out);
            error = error + 1;
        end

        address = 8'h02;
        #1;
        if (data_out == 8'h20) begin
            $display("PASS: mem[02] = %h", data_out);
        end else begin
            $display("FAIL: mem[02] = %h, expected 20", data_out);
            error = error + 1;
        end

        address = 8'h03;
        #1;
        if (data_out == 8'h80) begin
            $display("PASS: mem[03] = %h", data_out);
        end else begin
            $display("FAIL: mem[03] = %h, expected 80", data_out);
            error = error + 1;
        end

        address = 8'h04;
        #1;
        if (data_out == 8'h30) begin
            $display("PASS: mem[04] = %h", data_out);
        end else begin
            $display("FAIL: mem[04] = %h, expected 30", data_out);
            error = error + 1;
        end

        address = 8'h05;
        #1;
        if (data_out == 8'h85) begin
            $display("PASS: mem[05] = %h", data_out);
        end else begin
            $display("FAIL: mem[05] = %h, expected 85", data_out);
            error = error + 1;
        end

        address = 8'h06;
        #1;
        if (data_out == 8'hF0) begin
            $display("PASS: mem[06] = %h", data_out);
        end else begin
            $display("FAIL: mem[06] = %h, expected F0", data_out);
            error = error + 1;
        end

        address = 8'h80;
        #1;
        if (data_out == 8'h03) begin
            $display("PASS: mem[80] = %h", data_out);
        end else begin
            $display("FAIL: mem[80] = %h, expected 03", data_out);
            error = error + 1;
        end

        /* ---------- 3) write_enable=0 iken clock gelse de yazmamalı ---------- */
        address = 8'h00;
        data_in = 8'hFF;
        @(negedge clk);
        if (data_out == 8'h10) begin
            $display("PASS: write_enable=0, mem[00] unchanged");
        end else begin
            $display("FAIL: write_enable=0, mem[00] = %h, expected 10", data_out);
            error = error + 1;
        end

        if (error == 0) $display("ALL PASS");
        else $display("FAIL: %0d errors", error);

        $finish;
    end

endmodule
