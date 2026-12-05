/*
 * Copyright (c) 2026 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module sram_wrapper (
    input wire                   clk,
    input wire                 rst_n,
    
    input wire              sram_req,  //request to read/write from sram
    input wire   [8:0] req_sram_addr, //address
    input wire  [31:0]   sram_w_data, //write data
    input wire   [1:0] sram_req_type, //request type, pretty much the same as v1

    output reg              sram_rdy,
    output reg          sram_dat_rdy,
    output reg  [31:0]      sram_out
);

gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst0 (
  .CLK  (clk),  // clock
  .A    (sram_addr[0]),  // address
  .D    (sram_din[0]),  // put data from register a into sram
  .Q    (sram_dout[0]),
  .CEN  (!(sram_str[0] || sram_read[0])),  // sram en, active low
  .GWEN (!(sram_str[0])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst1 (
  .CLK  (clk),  // clock
  .A    (sram_addr[1]),  // address
  .D    (sram_din[1]),  // put data from register a into sram
  .Q    (sram_dout[1]),
  .CEN  (!(sram_str[1] || sram_read[1])),  // sram en, active low
  .GWEN (!(sram_str[1])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst2 (
  .CLK  (clk),  // clock
  .A    (sram_addr[2]),  // address
  .D    (sram_din[2]),  // put data from register a into sram
  .Q    (sram_dout[2]),
  .CEN  (!(sram_str[2] || sram_read[2])),  // sram en, active low
  .GWEN (!(sram_str[2])),  // sram write en, active low
  .WEN  (8'b00000000)  // might change this, allows rewriting of all bits
);
gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst3 (
  .CLK  (clk),  // clock
  .A    (sram_addr[3]),  // address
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
reg [1:0] state, next_state;
localparam [1:0]  READ_CAPTURE = 2'b00,
                  WRITE        = 2'b01,
                  IDLE         = 2'b10;
                  fucking_around = 2'b11;

//registers
    reg[3:0] sram_read;
    reg[3:0] sram_str;
    reg[3:0] sram_addr;
    reg[7:0] sram_din [3:0];
    reg[7:0] sram_dout [3:0];
//combinational block
            
always @(*) begin
    
    if (sram_req == 1'b1 && sram_rdy == 1'b1) begin

        sram_addr[3:0] = {4{req_sram_addr[7:0]}}; //just combinationally drive address and data in
        sram_din[31:0] = {4{sram_w_data[31:0]}};

         case (sram_req_type)
             READ_32: begin
                 sram_read[3:0] = {4{1'b1}};
                 next_state = READ_CAPTURE;
             end

             WRITE_32: begin
                 sram_str[3:0] = {4{1'b1}};
                 next_state = WRITE;
             end

             READ_16: begin
                 case (sram_addr[8])
                    1'b0: begin
                        sram_read[1:0] = {2{1'b1}}
                    end
                    1'b1: begin
                        sram_read[3:2] = {2{1'b1}}
                    end
                 endcase
                 next_state <= READ;
             end
             WRITE_16: begin
                 case (sram_addr[8])
                    1'b0: begin
                        sram_str[1:0] = {2{1'b1}}
                    end
                    1'b1: begin
                        sram_str[3:2] = {2{1'b1}}
                    end
                 endcase
                 next_state <= WRITE;
             end
         endcase
    end
    else begin
        next_state <= IDLE;
    end
end


//real logic
always @(posedge clk) begin
    if (!rst_n) begin
        //fill ts out later
    end
    else begin
        case (state) 
            READ_CAPTURE: begin
                case (req_type)
                    READ_16: begin
                        case (sram_addr[8]) 
                            1'b0: sram_out[15:0] <= {sram_dout1, sram_dout0};
                            1'b1: sram_out[15:0] <= {sram_dout3, sram_dout2};
                        endcase
                    end
                    READ_32: begin
                        sram_out[31:0] <= {sram_dout3, sram_dout2, sram_dout1, sram_dout0};
                    end
                endcase
                state <= IDLE;
            end

            WRITE: begin
                case (req_type)
                    WRITE_16: begin
                        case (sram_addr[8])
                            1'b0: begin
                                sram_din1 <= sram_w_data [15:8];
                                sram_din0 <= sram_w_data  [7:0];
                            end
                            1'b1: begin
                                sram_din3 <= sram_w_data [15:8];
                                sram_din2 <= sram_w_data  [7:0];
                            end
                        endcase
                    end
                    WRITE_32: begin
                        sram_din3 <= sram_w_data[31:24];
                        sram_din2 <= sram_w_data[23:16];
                        sram_din1 <= sram_w_data [15:8];
                        sram_din0 <= sram_w_data  [7:0];
                    end
                endcase
                state <= IDLE;
            end
            IDLE: begin
                //do jackshit for now
            end

            fucking_around: begin
                state <= IDLE;
            end
            default state <= IDLE;
        endcase
    end
    state <= next_state;
end
endmodule
