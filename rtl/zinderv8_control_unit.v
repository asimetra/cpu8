`timescale  1ns/1ps

/*
Control Unit (FSM)
IR → Instruction Decoder → Control Unit → Datapath kontrol sinyalleri
FETCH_AR → FETCH_IR → DECODE → [OPERAND] → EXEC → FETCH_AR
*/
module zinderv8_control_unit(
    input  wire       clk,
    input  wire       reset,

    // LAB 5 instruction decoder çıkışları
    input  wire       valid,
    input  wire       uses_operand,
    input  wire       is_memory_read,
    input  wire       is_memory_write,
    input  wire       is_alu,
    input  wire       is_branch,
    input  wire       is_io,
    input  wire       is_halt,
    input  wire [3:0] alu_sel,

    // JMP/JZ/JC ve IN/OUT ayrımı için
    input  wire [7:0] opcode,

    // CR flag'leri (cr = {N,Z,V,C})
    input  wire       z_flag,
    input  wire       c_flag,

    // Datapath kontrol sinyalleri (LAB 4 arayüzü)
    output reg  [2:0] bus_sel,
    output reg        pc_load,
    output reg        pc_inc,
    output reg        ar_load,
    output reg        ir_load,
    output reg        dr_load,
    output reg        ac_load,
    output reg        ac_alu_load,
    output reg        cr_load,
    output reg  [3:0] alu_control,

    // Bellek ve G/Ç zamanlaması
    output reg        mem_write,
    output reg        io_in,
    output reg        io_out,

    // Debug / testbench
    output reg  [2:0] state
);

    localparam S_FETCH_AR = 3'd0,
               S_FETCH_IR = 3'd1,
               S_DECODE   = 3'd2,
               S_OPERAND  = 3'd3,
               S_EXEC     = 3'd4,
               S_HALT     = 3'd5;

    // Datapath bus_sel kodları
    localparam BUS_PC  = 3'b000,
               BUS_DR  = 3'b010,
               BUS_MEM = 3'b100;

    // Decoder'ın ayırmadığı opcode'lar
    localparam OP_JMP = 8'h40,
               OP_JZ  = 8'h41,
               OP_JC  = 8'h42,
               OP_IN  = 8'h50,
               OP_OUT = 8'h51;

    reg [2:0] next_state;
    reg [1:0] step;       // state içindeki mikro-adım (T)
    reg [1:0] exec_last;  // EXEC'in son adımı

    // EXEC kaç clock sürer? (bellek sadece AR ile adreslenir)
    always @(*) begin
        if (is_memory_read && is_alu)
            exec_last = 2'd2;  // AR<-DR, DR<-M[AR], AC<-ALU
        else if (is_memory_read || is_memory_write)
            exec_last = 2'd1;  // AR<-DR, AC<-M[AR] / M[AR]<-AC
        else
            exec_last = 2'd0;  // tek clock
    end

    // State ve step register'ları
    always @(posedge clk) begin
        if (reset) begin
            state <= S_FETCH_AR;
            step  <= 2'd0;
        end else begin
            if (next_state != state)       // state değişecek mi?
                step <= 2'd0;              //   evet: yeni state 0. adımdan başlar
            else if (state != S_HALT)
                step <= step + 2'd1;       //   hayır: sonraki adım

            state <= next_state;
        end
    end

    // Next-state mantığı
    always @(*) begin
        next_state = state;
        case (state)
            S_FETCH_AR: next_state = S_FETCH_IR;
            S_FETCH_IR: next_state = S_DECODE;
            S_DECODE: begin
                if (!valid || is_halt)
                    next_state = S_HALT;
                else if (uses_operand)
                    next_state = S_OPERAND;
                else
                    next_state = S_EXEC;
            end
            S_OPERAND: if (step == 2'd1) next_state = S_EXEC;       // AR<-PC, DR<-M[AR]
            S_EXEC:    if (step == exec_last) next_state = S_FETCH_AR;
            S_HALT:    next_state = S_HALT;
            default:   next_state = S_FETCH_AR;
        endcase
    end

    // Kontrol çıkışları: state + step + komut bilgisi
    always @(*) begin
        bus_sel     = 3'b000;
        pc_load     = 1'b0;
        pc_inc      = 1'b0;
        ar_load     = 1'b0;
        ir_load     = 1'b0;
        dr_load     = 1'b0;
        ac_load     = 1'b0;
        ac_alu_load = 1'b0;
        cr_load     = 1'b0;
        alu_control = alu_sel;
        mem_write   = 1'b0;
        io_in       = 1'b0;
        io_out      = 1'b0;

        case (state)
            // AR <- PC
            S_FETCH_AR: begin
                bus_sel = BUS_PC;
                ar_load = 1'b1;
            end

            // IR <- M[AR], PC <- PC + 1
            S_FETCH_IR: begin
                bus_sel = BUS_MEM;
                ir_load = 1'b1;
                pc_inc  = 1'b1;
            end

            // Register değişimi yok, sadece next_state kararı
            S_DECODE: ;

            // T0: AR <- PC
            // T1: DR <- M[AR], PC <- PC + 1
            S_OPERAND: begin
                if (step == 2'd0) begin
                    bus_sel = BUS_PC;
                    ar_load = 1'b1;
                end else begin
                    bus_sel = BUS_MEM;
                    dr_load = 1'b1;
                    pc_inc  = 1'b1;
                end
            end

            S_EXEC: begin
                if (is_memory_read || is_memory_write) begin
                    // LDA addr / ADD..XOR addr / STA addr
                    case (step)
                        2'd0: begin                 // AR <- DR (operand = adres)
                            bus_sel = BUS_DR;
                            ar_load = 1'b1;
                        end
                        2'd1: begin
                            if (is_memory_write) begin
                                mem_write = 1'b1;   // STA: M[AR] <- AC
                            end else if (is_alu) begin
                                bus_sel = BUS_MEM;  // ALU: DR <- M[AR]
                                dr_load = 1'b1;
                            end else begin
                                bus_sel = BUS_MEM;  // LDA addr: AC <- M[AR]
                                ac_load = 1'b1;
                            end
                        end
                        default: begin              // ALU: AC <- ALU(AC, DR)
                            ac_alu_load = 1'b1;
                            cr_load     = 1'b1;
                        end
                    endcase
                end else if (is_alu) begin
                    // NOT / INC / DEC: AC <- ALU(AC)
                    ac_alu_load = 1'b1;
                    cr_load     = 1'b1;
                end else if (is_branch) begin
                    // JMP / JZ / JC: PC <- DR
                    bus_sel = BUS_DR;
                    case (opcode)
                        OP_JMP:  pc_load = 1'b1;
                        OP_JZ:   pc_load = z_flag;
                        OP_JC:   pc_load = c_flag;
                        default: pc_load = 1'b0;
                    endcase
                end else if (is_io) begin
                    // IN / OUT
                    io_in  = (opcode == OP_IN);
                    io_out = (opcode == OP_OUT);
                end else if (uses_operand) begin
                    // LDA #imm: AC <- DR
                    bus_sel = BUS_DR;
                    ac_load = 1'b1;
                end
            end

            // S_HALT: hiçbir sinyal aktif değil
            default: ;
        endcase
    end

endmodule
