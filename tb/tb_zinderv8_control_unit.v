`timescale  1ns/1ps

/*
Control Unit testbench
IR (tb) → instruction_decoder → zinderv8_control_unit
Her komut için state, step ve kontrol sinyalleri clock clock kontrol edilir.
*/
module tb_zinderv8_control_unit;

    reg        clk, reset;
    reg  [7:0] ir;        // IR modeli: FETCH_IR'da ir_load ile yüklenir
    reg  [7:0] next_op;   // bellekten gelecek opcode
    reg        z_flag, c_flag;

    // Decoder çıkışları
    wire       valid, uses_operand, is_memory_read, is_memory_write;
    wire       is_alu, is_branch, is_io, is_halt;
    wire [3:0] alu_sel;

    // Control unit çıkışları
    wire [2:0] bus_sel;
    wire       pc_load, pc_inc, ar_load, ir_load, dr_load;
    wire       ac_load, ac_alu_load, cr_load;
    wire [3:0] alu_control;
    wire       mem_write, io_in, io_out;
    wire [2:0] state;

    // Bütün kontrol sinyalleri tek vektörde
    wire [13:0] ctrl = {bus_sel, pc_load, pc_inc, ar_load, ir_load, dr_load,
                        ac_load, ac_alu_load, cr_load, mem_write, io_in, io_out};

    localparam [13:0] BUS_PC  = {3'b000, 11'b0},
                      BUS_DR  = {3'b010, 11'b0},
                      BUS_MEM = {3'b100, 11'b0},
                      PC_LOAD = 14'd1 << 10,
                      PC_INC  = 14'd1 << 9,
                      AR_LOAD = 14'd1 << 8,
                      IR_LOAD = 14'd1 << 7,
                      DR_LOAD = 14'd1 << 6,
                      AC_LOAD = 14'd1 << 5,
                      AC_ALU  = 14'd1 << 4,
                      CR_LOAD = 14'd1 << 3,
                      MEM_WR  = 14'd1 << 2,
                      IO_IN   = 14'd1 << 1,
                      IO_OUT  = 14'd1 << 0,
                      NONE    = 14'd0;

    localparam [2:0] S_FETCH_AR = 3'd0,
                     S_FETCH_IR = 3'd1,
                     S_DECODE   = 3'd2,
                     S_OPERAND  = 3'd3,
                     S_EXEC     = 3'd4,
                     S_HALT     = 3'd5;

    integer error = 0;
    integer instr_error;

    instruction_decoder u_dec(
        .opcode(ir),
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

    zinderv8_control_unit dut(
        .clk(clk),
        .reset(reset),
        .valid(valid),
        .uses_operand(uses_operand),
        .is_memory_read(is_memory_read),
        .is_memory_write(is_memory_write),
        .is_alu(is_alu),
        .is_branch(is_branch),
        .is_io(is_io),
        .is_halt(is_halt),
        .alu_sel(alu_sel),
        .opcode(ir),
        .z_flag(z_flag),
        .c_flag(c_flag),
        .bus_sel(bus_sel),
        .pc_load(pc_load),
        .pc_inc(pc_inc),
        .ar_load(ar_load),
        .ir_load(ir_load),
        .dr_load(dr_load),
        .ac_load(ac_load),
        .ac_alu_load(ac_alu_load),
        .cr_load(cr_load),
        .alu_control(alu_control),
        .mem_write(mem_write),
        .io_in(io_in),
        .io_out(io_out),
        .state(state)
    );

    always #5 clk = ~clk;

    // IR, datapath'teki gibi sadece ir_load ile değişir
    always @(posedge clk) begin
        if (reset)        ir <= 8'h00;
        else if (ir_load) ir <= next_op;
    end

    // Bir clock'u kontrol et: state, step, sinyaller; sonra sonraki clock'a geç
    task expect_clk(input [2:0] exp_state, input [1:0] exp_step, input [13:0] exp_ctrl);
        begin
            if (state !== exp_state || dut.step !== exp_step || ctrl !== exp_ctrl) begin
                $display("  FAIL: state=%0d.%0d ctrl=%b, beklenen %0d.%0d ctrl=%b",
                         state, dut.step, ctrl, exp_state, exp_step, exp_ctrl);
                instr_error = instr_error + 1;
            end
            @(negedge clk);
        end
    endtask

    task check_alu(input [3:0] exp_alu);
        begin
            if (alu_control !== exp_alu) begin
                $display("  FAIL: alu_control=%h, beklenen %h", alu_control, exp_alu);
                instr_error = instr_error + 1;
            end
        end
    endtask

    task begin_instr(input [7:0] op);
        begin
            next_op = op;
            instr_error = 0;
        end
    endtask

    task end_instr(input [8*16-1:0] name);
        begin
            if (instr_error == 0) begin
                $display("PASS: %0s", name);
            end else begin
                $display("FAIL: %0s", name);
                error = error + 1;
            end
        end
    endtask

    // Ortak adımlar
    task fetch_decode;
        begin
            expect_clk(S_FETCH_AR, 2'd0, BUS_PC  | AR_LOAD);
            expect_clk(S_FETCH_IR, 2'd0, BUS_MEM | IR_LOAD | PC_INC);
            expect_clk(S_DECODE,   2'd0, NONE);
        end
    endtask

    task operand_fetch;
        begin
            expect_clk(S_OPERAND, 2'd0, BUS_PC  | AR_LOAD);
            expect_clk(S_OPERAND, 2'd1, BUS_MEM | DR_LOAD | PC_INC);
        end
    endtask

    task do_reset;
        begin
            reset = 1;
            @(negedge clk);
            reset = 0;
        end
    endtask

    // ADD/SUB/AND/OR/XOR addr
    task alu_addr(input [7:0] op, input [3:0] sel, input [8*16-1:0] name);
        begin
            begin_instr(op);
            fetch_decode;
            operand_fetch;
            expect_clk(S_EXEC, 2'd0, BUS_DR  | AR_LOAD);
            expect_clk(S_EXEC, 2'd1, BUS_MEM | DR_LOAD);
            check_alu(sel);
            expect_clk(S_EXEC, 2'd2, AC_ALU  | CR_LOAD);
            end_instr(name);
        end
    endtask

    // NOT/INC/DEC
    task alu_single(input [7:0] op, input [3:0] sel, input [8*16-1:0] name);
        begin
            begin_instr(op);
            fetch_decode;
            check_alu(sel);
            expect_clk(S_EXEC, 2'd0, AC_ALU | CR_LOAD);
            end_instr(name);
        end
    endtask

    // JMP/JZ/JC
    task branch(input [7:0] op, input z, input c, input taken, input [8*16-1:0] name);
        begin
            begin_instr(op);
            z_flag = z;
            c_flag = c;
            fetch_decode;
            operand_fetch;
            expect_clk(S_EXEC, 2'd0, taken ? (BUS_DR | PC_LOAD) : BUS_DR);
            end_instr(name);
            z_flag = 0;
            c_flag = 0;
        end
    endtask

    // HALT / geçersiz opcode: DECODE'dan HALT'a gider ve orada kalır
    task halt_case(input [7:0] op, input [8*16-1:0] name);
        begin
            begin_instr(op);
            fetch_decode;
            repeat (3) expect_clk(S_HALT, 2'd0, NONE);
            end_instr(name);
            do_reset;
        end
    endtask

    initial begin
        $dumpfile("tb_zinderv8_control_unit.vcd");
        $dumpvars(0, tb_zinderv8_control_unit);

        clk = 0;
        reset = 1;
        next_op = 8'h00;
        z_flag = 0;
        c_flag = 0;

        @(negedge clk);
        reset = 0;
        if (state === S_FETCH_AR && dut.step === 2'd0) begin
            $display("PASS: Reset");
        end else begin
            $display("FAIL: Reset, state=%0d step=%0d", state, dut.step);
            error = error + 1;
        end

        // LDA #imm: AC <- DR
        begin_instr(8'h10);
        fetch_decode;
        operand_fetch;
        expect_clk(S_EXEC, 2'd0, BUS_DR | AC_LOAD);
        end_instr("LDA #imm");

        // LDA addr: AR <- DR, AC <- M[AR]
        begin_instr(8'h11);
        fetch_decode;
        operand_fetch;
        expect_clk(S_EXEC, 2'd0, BUS_DR  | AR_LOAD);
        expect_clk(S_EXEC, 2'd1, BUS_MEM | AC_LOAD);
        end_instr("LDA addr");

        alu_addr(8'h20, 4'h0, "ADD addr");
        alu_addr(8'h21, 4'h1, "SUB addr");
        alu_addr(8'h22, 4'h2, "AND addr");
        alu_addr(8'h23, 4'h3, "OR addr");
        alu_addr(8'h24, 4'h4, "XOR addr");

        alu_single(8'h25, 4'h5, "NOT");
        alu_single(8'h26, 4'h8, "INC");
        alu_single(8'h27, 4'h9, "DEC");

        // STA addr: AR <- DR, M[AR] <- AC
        begin_instr(8'h30);
        fetch_decode;
        operand_fetch;
        expect_clk(S_EXEC, 2'd0, BUS_DR | AR_LOAD);
        expect_clk(S_EXEC, 2'd1, MEM_WR);
        end_instr("STA addr");

        branch(8'h40, 1'b0, 1'b0, 1'b1, "JMP");
        branch(8'h41, 1'b1, 1'b0, 1'b1, "JZ (Z=1)");
        branch(8'h41, 1'b0, 1'b1, 1'b0, "JZ (Z=0)");
        branch(8'h42, 1'b0, 1'b1, 1'b1, "JC (C=1)");
        branch(8'h42, 1'b1, 1'b0, 1'b0, "JC (C=0)");

        // IN / OUT
        begin_instr(8'h50);
        fetch_decode;
        expect_clk(S_EXEC, 2'd0, IO_IN);
        end_instr("IN");

        begin_instr(8'h51);
        fetch_decode;
        expect_clk(S_EXEC, 2'd0, IO_OUT);
        end_instr("OUT");

        halt_case(8'hF0, "HALT");
        halt_case(8'hFF, "INVALID FF");
        halt_case(8'h00, "INVALID 00");

        if (error == 0) $display("PASS");
        else $display("FAIL: %0d errors", error);

        $finish;
    end

endmodule
