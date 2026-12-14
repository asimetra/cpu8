`timescale  1ns/1ps

module tb_instruction_decoder;

    reg  [7:0] opcode;

    wire       valid, uses_operand, is_memory_read, is_memory_write;
    wire       is_alu, is_branch, is_io, is_halt;
    wire [3:0] alu_sel;

    wire [7:0] flags = {valid, uses_operand, is_memory_read, is_memory_write,
                        is_alu, is_branch, is_io, is_halt};

    integer error = 0;

    instruction_decoder dut(
        .opcode(opcode),
        .valid(valid),
        .uses_operand(uses_operand),
        .is_memory_read(is_memory_read),
        .is_memory_write(is_memory_write),
        .is_alu(is_alu),
        .is_branch(is_branch),
        .is_io(is_io),
        .is_halt(is_halt),
        .alu_sel(alu_sel)
    );

    initial begin
        $dumpfile("tb_instruction_decoder.vcd");
        $dumpvars(0, tb_instruction_decoder);

        opcode = 8'h10;
        #5;
        if (flags == 8'b1100_0000 && alu_sel == 4'hF) begin
            $display("PASS: LDA #imm");
        end else begin
            $display("FAIL: LDA #imm, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h11;
        #5;
        if (flags == 8'b1110_0000 && alu_sel == 4'hF) begin
            $display("PASS: LDA addr");
        end else begin
            $display("FAIL: LDA addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h20;
        #5;
        if (flags == 8'b1110_1000 && alu_sel == 4'h0) begin
            $display("PASS: ADD addr");
        end else begin
            $display("FAIL: ADD addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h21;
        #5;
        if (flags == 8'b1110_1000 && alu_sel == 4'h1) begin
            $display("PASS: SUB addr");
        end else begin
            $display("FAIL: SUB addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h22;
        #5;
        if (flags == 8'b1110_1000 && alu_sel == 4'h2) begin
            $display("PASS: AND addr");
        end else begin
            $display("FAIL: AND addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h23;
        #5;
        if (flags == 8'b1110_1000 && alu_sel == 4'h3) begin
            $display("PASS: OR addr");
        end else begin
            $display("FAIL: OR addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h24;
        #5;
        if (flags == 8'b1110_1000 && alu_sel == 4'h4) begin
            $display("PASS: XOR addr");
        end else begin
            $display("FAIL: XOR addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h25;
        #5;
        if (flags == 8'b1000_1000 && alu_sel == 4'h5) begin
            $display("PASS: NOT");
        end else begin
            $display("FAIL: NOT, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h26;
        #5;
        if (flags == 8'b1000_1000 && alu_sel == 4'h8) begin
            $display("PASS: INC");
        end else begin
            $display("FAIL: INC, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h27;
        #5;
        if (flags == 8'b1000_1000 && alu_sel == 4'h9) begin
            $display("PASS: DEC");
        end else begin
            $display("FAIL: DEC, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h30;
        #5;
        if (flags == 8'b1101_0000 && alu_sel == 4'hF) begin
            $display("PASS: STA addr");
        end else begin
            $display("FAIL: STA addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h40;
        #5;
        if (flags == 8'b1100_0100 && alu_sel == 4'hF) begin
            $display("PASS: JMP addr");
        end else begin
            $display("FAIL: JMP addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h41;
        #5;
        if (flags == 8'b1100_0100 && alu_sel == 4'hF) begin
            $display("PASS: JZ addr");
        end else begin
            $display("FAIL: JZ addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h42;
        #5;
        if (flags == 8'b1100_0100 && alu_sel == 4'hF) begin
            $display("PASS: JC addr");
        end else begin
            $display("FAIL: JC addr, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h50;
        #5;
        if (flags == 8'b1000_0010 && alu_sel == 4'hF) begin
            $display("PASS: IN");
        end else begin
            $display("FAIL: IN, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h51;
        #5;
        if (flags == 8'b1000_0010 && alu_sel == 4'hF) begin
            $display("PASS: OUT");
        end else begin
            $display("FAIL: OUT, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'hF0;
        #5;
        if (flags == 8'b1000_0001 && alu_sel == 4'hF) begin
            $display("PASS: HALT");
        end else begin
            $display("FAIL: HALT, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'hFF;
        #5;
        if (flags == 8'b0000_0000 && alu_sel == 4'hF) begin
            $display("PASS: INVALID");
        end else begin
            $display("FAIL: INVALID, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

        opcode = 8'h00;
        #5;
        if (flags == 8'b0000_0000 && alu_sel == 4'hF) begin
            $display("PASS: INVALID");
        end else begin
            $display("FAIL: INVALID, flags=%b, alu_sel=%h", flags, alu_sel);
            error = error + 1;
        end

    end

endmodule
