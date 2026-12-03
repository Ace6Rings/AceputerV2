/*
 * Copyright (c) 2024 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module QSPI (
    input wire                 sclk,    // SPI CLOCK
    input wire                 cs_n,    // SPI Chip Select (active low)
    input wire                rst_n,    // RESET (active low)
    input wire  [3:0]          mosi,    // SPI Master Out Slave In
    output wire [3:0]          miso,    // SPI Master In Slave Out

    input wire               in_ack,    //acknowledge signal to indicate that data has been received
    output reg           data_valid,    //data valid signal to indicate that data_out is valid
    output reg  [31:0]     data_out,    //data output 
    
    
    input wire              req_out,    // CPU wants to output something via SPI
    output wire             out_ack,    //acknowledge to indicate that data has been sent
    output wire           SPI_ready,    //SPI is able to transmit
    input reg   [31:0]      data_in,    //data input to be sent via SPI
);










endmodule