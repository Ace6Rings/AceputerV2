/*
 * Copyright (c) 2026 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module sram_wrapper (
    input wire                   clk,
    input wire                 rst_n,
    
    input wire              sram_req, //request to read/write from sram
    input wire   [8:0] req_sram_addr, //address
    input wire  [31:0]   sram_w_data, //write data
    input wire   [1:0] sram_req_type, //request type, pretty much the same as v1

    output reg              sram_rdy,
    output reg          sram_dat_rdy,
    output reg  [31:0]      sram_out
);

gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst0 (
  .CLK  (clk),  // clock
  .A    (sram_addr),  // address
  .D    (sram_din[0]),  // put data from register a into sram
  .Q    (sram_dout[0]),
  .CEN  (!(sram_str[0] || sram_read[0])),  // sram en, active low
  .GWEN (!(sram_str[0])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst1 (
  .CLK  (clk),  // clock
  .A    (sram_addr),  // address
  .D    (sram_din[1]),  // put data from register a into sram
  .Q    (sram_dout[1]),
  .CEN  (!(sram_str[1] || sram_read[1])),  // sram en, active low
  .GWEN (!(sram_str[1])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst2 (
  .CLK  (clk),  // clock
  .A    (sram_addr),  // address
  .D    (sram_din[2]),  // put data from register a into sram
  .Q    (sram_dout[2]),
  .CEN  (!(sram_str[2] || sram_read[2])),  // sram en, active low
  .GWEN (!(sram_str[2])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst3 (
  .CLK  (clk),  // clock
  .A    (sram_addr),  // address
  .D    (sram_din[3]),  // put data from register a into sram
  .Q    (sram_dout[3]),
  .CEN  (!(sram_str[3] || sram_read[3])),  // sram en, active low
  .GWEN (!(sram_str[3])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);

// req_type
localparam [1:0]   READ_32  = 2'b00, //a word is 32 bits
                   WRITE_32 = 2'b01,
                   READ_16  = 2'b10,
                   WRITE_16 = 2'b11; 
//states
reg  state, next_state;
localparam   READ_CAPTURE = 1'b0,
             IDLE         = 1'b1;


//registers
    reg sram_addr_latch;
    reg[3:0]  sram_read;
    reg[3:0]   sram_str;
    reg[7:0]  sram_addr;
    reg[1:0]  saved_req;
    reg[7:0]  sram_din  [3:0];
    wire[7:0] sram_dout [3:0];
//combinational block


always @(*) begin
    sram_read = 4'b0000;
    sram_str  = 4'b0000;
    sram_addr = 8'h00;
    sram_din[0] = 8'd0;
    sram_din[1] = 8'd0;
    sram_din[2] = 8'd0;
    sram_din[3] = 8'd0;
    next_state = state;
    sram_rdy = (state == IDLE);

    if (sram_req == 1'b1 && sram_rdy == 1'b1) begin

        sram_addr = req_sram_addr[7:0]; //just combinationally drive address and data in

         case (sram_req_type)
             READ_32: begin
                 sram_read[3:0] = {4{1'b1}};
                 next_state = READ_CAPTURE;
             end

             WRITE_32: begin
                 sram_str[3:0] = {4{1'b1}};
                 sram_din[3] = sram_w_data[31:24];
                 sram_din[2] = sram_w_data[23:16];
                 sram_din[1] = sram_w_data [15:8];
                 sram_din[0] = sram_w_data  [7:0];
                 next_state = IDLE;
             end

             READ_16: begin
                 case (req_sram_addr[8])
                    1'b0: begin
                        sram_read[1:0] = {2{1'b1}};
                    end
                    1'b1: begin
                        sram_read[3:2] = {2{1'b1}};
                    end
                 endcase
                 next_state = READ_CAPTURE;
             end
             WRITE_16: begin
                 case (req_sram_addr[8])
                    1'b0: begin
                        sram_str[1:0] = {2{1'b1}};
                        sram_din[1] = sram_w_data [15:8];
                        sram_din[0] = sram_w_data  [7:0];
                        
                    end
                    1'b1: begin
                        sram_str[3:2] = {2{1'b1}};
                        sram_din[3] = sram_w_data [15:8];
                        sram_din[2] = sram_w_data  [7:0];
                    end
                 endcase
                 next_state = IDLE;
             end
         endcase
    end
    else begin
        next_state = IDLE;
    end

end


//real logic
always @(posedge clk) begin
    if (!rst_n) begin
        state           <= IDLE;
        sram_dat_rdy    <= 1'b0;
        sram_out        <= 32'd0;
        saved_req       <= READ_32;
        sram_addr_latch <= 1'b0;
    end
    else begin
        sram_dat_rdy <= 1'b0;

        case (state) 
            READ_CAPTURE: begin
                case (saved_req)
                    READ_16: begin
                        case (sram_addr_latch)
                            1'b0: sram_out[31:0] <= {16'd0, sram_dout[1], sram_dout[0]};
                            1'b1: sram_out[31:0] <= {16'd0, sram_dout[3], sram_dout[2]};
                        endcase
                    end
                    READ_32: begin
                        sram_out[31:0] <= {sram_dout[3], sram_dout[2], sram_dout[1], sram_dout[0]};
                    end
                endcase
                state <= IDLE;
                sram_dat_rdy <= 1'b1;
            end
            IDLE: begin
                if (sram_req == 1'b1) begin
                    saved_req <= sram_req_type;
                    sram_addr_latch <= req_sram_addr[8];
                end
                //do jackshit for now
            end
            default: state <= IDLE;
        endcase
        state <= next_state;
    end
end
endmodule
