/*
 * Copyright (c) 2026 Steven Xie
 * SPDX-License-Identifier: Apache-2.0
 */
`include "defines.vh"
`default_nettype none

module sram_wrapper (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        sram_req,
    input  wire [8:0]  req_sram_addr,
    input  wire [31:0] sram_w_data,
    input  wire [1:0]  sram_req_type,

    output wire        sram_rdy,
    output reg         sram_dat_rdy,
    output reg  [31:0] sram_out
);

    reg  [2:0] state;
    localparam [2:0] IDLE         = 3'd0,
                     READ_ACTIVE  = 3'd1,
                     READ_CAPTURE = 3'd2,
                     WRITE_ACTIVE = 3'd3,
                     WRITE_HOLD   = 3'd4;

    reg        sram_addr_latch;
    reg  [3:0] sram_read;
    reg  [3:0] sram_str;
    reg  [7:0] sram_addr;
    reg  [1:0] saved_req;
    reg  [7:0] sram_din  [3:0];
    wire [7:0] sram_dout [3:0];

    gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst0 (
        .CLK  (clk),
        .A    (sram_addr),
        .D    (sram_din[0]),
        .Q    (sram_dout[0]),
        .CEN  (!(sram_str[0] || sram_read[0])),
        .GWEN (!(sram_str[0])),
        .WEN  (8'b00000000)
    );
    gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst1 (
        .CLK  (clk),
        .A    (sram_addr),
        .D    (sram_din[1]),
        .Q    (sram_dout[1]),
        .CEN  (!(sram_str[1] || sram_read[1])),
        .GWEN (!(sram_str[1])),
        .WEN  (8'b00000000)
    );
    gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst2 (
        .CLK  (clk),
        .A    (sram_addr),
        .D    (sram_din[2]),
        .Q    (sram_dout[2]),
        .CEN  (!(sram_str[2] || sram_read[2])),
        .GWEN (!(sram_str[2])),
        .WEN  (8'b00000000)
    );
    gf180mcu_ocd_ip_sram__sram256x8m8wm1 sram_inst3 (
        .CLK  (clk),
        .A    (sram_addr),
        .D    (sram_din[3]),
        .Q    (sram_dout[3]),
        .CEN  (!(sram_str[3] || sram_read[3])),
        .GWEN (!(sram_str[3])),
        .WEN  (8'b00000000)
    );

    assign sram_rdy = (state == IDLE);

    always @(posedge clk) begin
        if (!rst_n) begin
            state           <= IDLE;
            sram_dat_rdy    <= 1'b0;
            sram_out        <= 32'd0;
            saved_req       <= `SRAM_READ_32;
            sram_addr_latch <= 1'b0;
            sram_read       <= 4'b0000;
            sram_str        <= 4'b0000;
            sram_addr       <= 8'h00;
            sram_din[0]     <= 8'd0;
            sram_din[1]     <= 8'd0;
            sram_din[2]     <= 8'd0;
            sram_din[3]     <= 8'd0;
        end else begin
            sram_dat_rdy <= 1'b0;

            case (state)
                IDLE: begin
                    sram_read <= 4'b0000;
                    sram_str  <= 4'b0000;
                    if (sram_req == 1'b1) begin
                        saved_req       <= sram_req_type;
                        sram_addr_latch <= req_sram_addr[8];
                        sram_addr       <= req_sram_addr[7:0];

                        case (sram_req_type)
                            `SRAM_READ_32: begin
                                sram_read <= 4'b1111;
                                state     <= READ_ACTIVE;
                            end
                            `SRAM_READ_16: begin
                                sram_read <= req_sram_addr[8] ? 4'b1100 : 4'b0011;
                                state     <= READ_ACTIVE;
                            end
                            `SRAM_WRITE_32: begin
                                sram_str    <= 4'b1111;
                                sram_din[3] <= sram_w_data[31:24];
                                sram_din[2] <= sram_w_data[23:16];
                                sram_din[1] <= sram_w_data[15:8];
                                sram_din[0] <= sram_w_data[7:0];
                                state       <= WRITE_ACTIVE;
                            end
                            `SRAM_WRITE_16: begin
                                if (req_sram_addr[8] == 1'b0) begin
                                    sram_str    <= 4'b0011;
                                    sram_din[1] <= sram_w_data[15:8];
                                    sram_din[0] <= sram_w_data[7:0];
                                end else begin
                                    sram_str    <= 4'b1100;
                                    sram_din[3] <= sram_w_data[15:8];
                                    sram_din[2] <= sram_w_data[7:0];
                                end
                                state <= WRITE_ACTIVE;
                            end
                        endcase
                    end
                end

                READ_ACTIVE: begin
                    state <= READ_CAPTURE;
                end

                READ_CAPTURE: begin
                    case (saved_req)
                        `SRAM_READ_16: begin
                            case (sram_addr_latch)
                                1'b0: sram_out <= {16'd0, sram_dout[1], sram_dout[0]};
                                1'b1: sram_out <= {16'd0, sram_dout[3], sram_dout[2]};
                            endcase
                        end
                        `SRAM_READ_32: begin
                            sram_out <= {sram_dout[3], sram_dout[2], sram_dout[1], sram_dout[0]};
                        end
                    endcase
                    sram_read    <= 4'b0000;
                    sram_dat_rdy <= 1'b1;
                    state        <= IDLE;
                end

                WRITE_ACTIVE: begin
                    state <= WRITE_HOLD;
                end

                WRITE_HOLD: begin
                    sram_str <= 4'b0000;
                    state    <= IDLE;
                end

                default: begin
                    sram_read <= 4'b0000;
                    sram_str  <= 4'b0000;
                    state     <= IDLE;
                end
            endcase
        end
    end
endmodule