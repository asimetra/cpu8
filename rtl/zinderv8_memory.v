`timescale  1ns/1ps

/*
┌──────────────┬────────┬──────────┐
│     Port     │  Yön   │ Genişlik │
├──────────────┼────────┼──────────┤
│ clk          │ input  │ 1        │
├──────────────┼────────┼──────────┤
│ address      │ input  │ 8        │
├──────────────┼────────┼──────────┤
│ data_in      │ input  │ 8        │
├──────────────┼────────┼──────────┤
│ write_enable │ input  │ 1        │
├──────────────┼────────┼──────────┤
│ data_out     │ output │ 8

*/
module zinderv8_memory(
    input wire          clk,
    input wire [7:0]    address,
    input wire [7:0]    data_in,
    input wire          write_enable,
    output wire [7:0]   data_out
);

reg [7:0] mem [0:255];

assign data_out = mem[address];

always @ (posedge clk) begin
    if (write_enable) begin
        mem[address] <= data_in;
    end
end

endmodule
