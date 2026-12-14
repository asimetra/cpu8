`timescale  1ns/1ps

/*
Decoder bloğu
IR[7:0] / opcode
↓
Instruction Decoder
↓
valid | uses_operand | memory read/write | ALU | branch | I/O | HALT | alu_sel
*/
module instruction_decoder(
    input  wire [7:0] opcode,
    output reg        valid,
    output reg        uses_operand,
    output reg        is_memory_read,
    output reg        is_memory_write,
    output reg        is_alu,
    output reg        is_branch,
    output reg        is_io,
    output reg        is_halt,
    output reg  [3:0] alu_sel
);

    always @(*) begin
        valid           = 1'b1;
        uses_operand    = 1'b0;
        is_memory_read  = 1'b0;
        is_memory_write = 1'b0;
        is_alu          = 1'b0;
        is_branch       = 1'b0;
        is_io           = 1'b0;
        is_halt         = 1'b0;
        alu_sel         = 4'hF;

        case (opcode)
            8'h10: begin uses_operand = 1'b1; end
            8'h11: begin uses_operand = 1'b1; is_memory_read = 1'b1; end
            8'h20: begin uses_operand = 1'b1; is_memory_read = 1'b1; is_alu = 1'b1; alu_sel = 4'h0; end
            8'h21: begin uses_operand = 1'b1; is_memory_read = 1'b1; is_alu = 1'b1; alu_sel = 4'h1; end
            8'h22: begin uses_operand = 1'b1; is_memory_read = 1'b1; is_alu = 1'b1; alu_sel = 4'h2; end
            8'h23: begin uses_operand = 1'b1; is_memory_read = 1'b1; is_alu = 1'b1; alu_sel = 4'h3; end
            8'h24: begin uses_operand = 1'b1; is_memory_read = 1'b1; is_alu = 1'b1; alu_sel = 4'h4; end
            8'h25: begin is_alu = 1'b1; alu_sel = 4'h5; end
            8'h26: begin is_alu = 1'b1; alu_sel = 4'h8; end
            8'h27: begin is_alu = 1'b1; alu_sel = 4'h9; end
            8'h30: begin uses_operand = 1'b1; is_memory_write = 1'b1; end
            8'h40: begin uses_operand = 1'b1; is_branch = 1'b1; end
            8'h41: begin uses_operand = 1'b1; is_branch = 1'b1; end
            8'h42: begin uses_operand = 1'b1; is_branch = 1'b1; end
            8'h50: begin is_io = 1'b1; end
            8'h51: begin is_io = 1'b1; end
            8'hF0: begin is_halt = 1'b1; end
            default: valid = 1'b0;
        endcase
    end

endmodule
