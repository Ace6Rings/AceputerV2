/*
 * Copyright (c) 2024 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_example (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);
//check if programming is done
reg cpu_en; //active high

//connections
wire [3:0] spi_miso;
wire [31:0] rx_data;
wire rx_valid;
wire rx_ack;
wire tx_req;
wire [31:0] tx_data;
wire tx_ack;
wire tx_ready;
wire spi_active;

wire sram_req;
wire [8:0] sram_addr;
wire [1:0] sram_req_type;
wire [31:0] sram_w_data;
wire [31:0] sram_out;
wire [31:0] instruction;
wire sram_rdy;
wire sram_dat_rdy;

assign uo_out = {3'b000, spi_active, spi_miso};
assign uio_out = 8'b0;
assign uio_oe = 8'b0;
assign instruction = sram_out;

Core16 core16_inst (
    .clk(clk),
    .rst_n(rst_n),
    .cpu_en(cpu_en),
    .instruction_in(instruction),
    .rx_data(rx_data),
    .rx_valid(rx_valid),
    .rx_ack(rx_ack),
    .tx_req(tx_req),
    .tx_data(tx_data),
    .spi_active(spi_active),
    .tx_ack(tx_ack),
    .tx_ready(tx_ready),
    .sram_req(sram_req),
    .sram_addr(sram_addr),
    .sram_req_type(sram_req_type),
    .sram_w_data(sram_w_data),
    .sram_out(sram_out),
    .sram_rdy(sram_rdy),
    .sram_dat_rdy(sram_dat_rdy)
);

QSPI spi_ctrl_inst (
    .clk(clk),
    .sclk(ui_in[0]),
    .cs_n(ui_in[1]),
    .rst_n(rst_n),
    .mosi(ui_in[5:2]),
    .miso(spi_miso),
    .rx_ack(rx_ack),
    .rx_valid(rx_valid),
    .rx_data(rx_data),
    .tx_req(tx_req),
    .tx_ack(tx_ack),
    .tx_ready(tx_ready),
    .tx_data(tx_data),
    .spi_active(spi_active)
);

sram_wrapper sram_wrapper_inst (
    .clk(clk),
    .rst_n(rst_n),
    .sram_req(sram_req),
    .req_sram_addr(sram_addr),
    .sram_w_data(sram_w_data),
    .sram_req_type(sram_req_type),
    .sram_rdy(sram_rdy),
    .sram_dat_rdy(sram_dat_rdy),
    .sram_out(sram_out)
);
endmodule


