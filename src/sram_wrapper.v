/*
 * Copyright (c) 2026 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module sram_wrapper {
    input wire         clk,
    input wire       rst_n,
    
    input wire              sram_req,  //request to read/write from sram
    input wire  [15:0]     sram_addr, //address
    input wire  [31:0]   sram_w_data, //write data
    input wire  [1:0]  sram_req_type, //request type, pretty much the same as v1

    output reg              sram_rdy,
    output reg          sram_dat_rdy,
    output reg  [31:0]      sram_out
};


endmodule