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

gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst (
  .CLK  (clk),  // clock
  .A    (sram_addr0),  // address
  .D    (sram_din0),  // put data from register a into sram
  .Q    (sram_dout0),
  .CEN  (!(sram_str0 || sram_read0)),  // sram en, active low
  .GWEN (!(sram_str0)),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst (
  .CLK  (clk),  // clock
  .A    (sram_addr1),  // address
  .D    (sram_din1),  // put data from register a into sram
  .Q    (sram_dout1),
  .CEN  (!(sram_str1 || sram_read1)),  // sram en, active low
  .GWEN (!(sram_str1)),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst (
  .CLK  (clk),  // clock
  .A    (sram_addr2),  // address
  .D    (sram_din2),  // put data from register a into sram
  .Q    (sram_dout2),
  .CEN  (!(sram_str2 || sram_read2)),  // sram en, active low
  .GWEN (!(sram_str2)),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst (
  .CLK  (clk),  // clock
  .A    (sram_addr3),  // address
  .D    (sram_din3),  // put data from register a into sram
  .Q    (sram_dout3),
  .CEN  (!(sram_str3 || sram_read3)),  // sram en, active low
  .GWEN (!(sram_str3)),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);


endmodule