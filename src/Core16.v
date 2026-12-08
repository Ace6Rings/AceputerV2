`include "defines.vh"
`default_nettype none 

module Core16 (
    input wire  [31:0]  instruction, 
    input wire  [3:0]    next_flags,
    output reg  [3:0]    curr_flags, //Note: next flags are from alu. curr flags are driven by cpu core and it only updates when it says so. condition is from write_flag from control unit
    input wire  [8:0]      cu_flags, //control unit flags


    //SPI
    input wire  [31:0]      rx_data,
    input wire             rx_valid,
    output reg               rx_ack,

    output reg               tx_req,
    output reg  [31:0]      tx_data,  //realistically it is prolly going to have to be extended or programmer have to concatenate two registers togetherr. figure ts out later
    input wire           spi_active,
    input wire               tx_ack,
    input wire             tx_ready,

    //sram
    output reg             sram_req, //active high
    output reg  [8:0]     sram_addr, 
    output reg  [1:0] sram_req_type,
    output reg  [31:0]  sram_w_data,
    output reg  [15:0]      sram_in, //data to sram

    input wire  [31:0]     sram_out, //data from sram
    input wire             sram_rdy,
    input wire         sram_dat_rdy, 


    //alu note:alu_op is connected directly from cu to alu
    input wire  [15:0]   alu_result, //data from alu
    output reg  [15:0]     alu_val1,
    output reg  [15:0]     alu_val2, //really controled by alu_b_sel

    //control unit
    input wire             mem_read, //yes ik its the same name as control unit. js handle ts on top level mod
    input wire            mem_write,
    input wire           flag_write,  //for alu
    input wire         branch_taken,
    input wire               is_jal, 
    input wire              is_jalr,
    input wire               is_out,
    input wire              is_halt,
    input wire             is_accel, //currently unused cuz no accelerator
    input wire [1:0]      alu_b_sel,  //does stuff to alu_val
);






                 





endmodule