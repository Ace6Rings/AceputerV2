/*
 * Copyright (c) 2024 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module QSPI (
    input wire                  clk,    // system clock
    input wire                 sclk,    // SPI CLOCK should be 4x-8x slower than clk
    input wire                 cs_n,    // SPI Chip Select (active low)
    input wire                rst_n,    // RESET (active low)
    input wire  [3:0]          mosi,    // SPI Master Out Slave In
    output wire [3:0]          miso,    // SPI Master In Slave Out

    input wire               rx_req,    // CPU wants to receive something via SPI
    input wire             rx_ready,    //SPI is able to receive
    input wire               rx_ack,    //acknowledge signal to indicate that data has been received
    output reg             rx_valid,    //data valid signal to indicate that rx_data is valid
    output reg  [31:0]      rx_data,    //data to cpu from spi
    
    
    input  wire              tx_req,    // CPU wants to output something via SPI
    output wire              tx_ack,    //acknowledge to indicate that data has been sent
    output wire            tx_ready,    //SPI is able to transmit
    input  wire [31:0]      tx_data,    //data from cpu to spi
    output wire          spi_active    //!cs_n, indicate that SPI is active
);

// SYNC DECLARATIONS
// MISC SYNC
reg [2:0] sclk_sync;
reg [1:0] cs_n_sync;
// RX SYNC
reg [1:0] rx_sync [3:0]; //MOSI BUFFER



// SYNC LOGIC
always @(posedge clk) begin
    sclk_sync[0] <= sclk;
    sclk_sync[1] <= sclk_sync[0];
    sclk_sync[2] <= sclk_sync[1];

    mosi <= rx_sync[0];
    rx_sync[1] <= rx_sync[0];

    cs_n_sync[0] <= cs_n;
    cs_n_sync[1] <= cs_n_sync[0];
end

//CONDITIONS

//OUTPUTS
assign spi_active = !cs_n_sync[1];



// REAL LOGIC
reg [31:0] shift_reg;
reg [2:0]  rx_counter;
reg [2:0]  tx_counter;

always @(posedge clk) begin
    if (!rst_n) begin
        //fill ts out later
    end
    else begin
        if (rx_ack) begin
            rx_valid <= 1'b0; //reset rx_valid to false
        end
        if (cs_n_sync[1]) begin
            rx_counter <= 3'd0; //reset
        end
        else if (!rx_valid) begin




        end
    end
end
endmodule