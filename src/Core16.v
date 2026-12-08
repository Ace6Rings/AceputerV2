`include "defines.vh"
`default_nettype none 

module Core16 (
    input wire  [31:0] instruction,
    input wire  [3:0]   next_flags,
    output reg  [3:0]   curr_flags, //Note: next flags are from alu. curr flags are driven by cpu core and it only updates when it says so. condition is from write_flag from control unit
    input wire  [8:0]     cu_flags, //control unit flags

    input wire  [31:0]    sram_out, //data from sram
    output reg  [15:0]     sram_in, //data to sram
    
    input wire  [15:0]  alu_result, //data from alu
    output reg  [15:0]    alu_val1,
    output reg  [15:0]    alu_val2, //really controled by alu_b_sel

    input wire            mem_read, //yes ik its the same name as control unit. js handle ts on top level mod
    input wire           mem_write,
    input wire          flag_write,
    input wire        branch_taken,
    input wire              is_jal, 
    input wire             is_jalr,
    input wire              is_out,
    input wire             is_halt,
    input wire            is_accel, //currently unused cuz no accelerator
    input wire [1:0]     alu_b_sel,
    input wire [3:0]        alu_op, //could feed directly to alu, but i don't want to
    
);

    




                 





endmodule