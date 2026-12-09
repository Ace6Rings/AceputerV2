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
    input wire            reg_write,
    input wire           reg_wr_sel,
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
    input wire               alu_en,
    
);

wire [3:0] alu_op;

Control_Unit control_unit_inst (
    .instruction(instruction),
    .curr_flags(curr_flags),
    .reg_write(reg_write),
    .reg_wr_sel(reg_wr_sel),
    .alu_en(alu_en),
    .mem_read(mem_read),
    .mem_write(mem_write),
    .flag_write(flag_write),
    .branch_taken(branch_taken),
    .branch_instr(),
    .is_jal(is_jal),
    .is_jalr(is_jalr),
    .is_out(is_out),
    .is_halt(is_halt),
    .is_accel(is_accel),
    .alu_op(alu_op),
    .alu_b_sel(alu_b_sel)
);

ALU alu_inst (
    .alu_op(alu_op),
    .val1(alu_val1),
    .val2(alu_val2),
    .curr_flags(curr_flags),
    .result(alu_result),
    .next_flags(next_flags)
);

//general purpose stuff
reg [15:0] register_file [0:15]; //register_file [0] is READ ONLY

wire [3:0] rd, rs1, rs2, cond;
wire [13:0] imm14;
wire [15:0] imm16;
//basic definitions
assign rd  = instruction [25:22];
assign rs1 = instruction [21:18];
assign rs2 = instruction [17:14];
assign cond = instruction[25:22];


//ALU LOGIC
//this is for alu_b_sel
localparam [1:0]   none = 2'b00,
                    rs2 = 2'b01,
                  imm14 = 2'b10,
                  imm16 = 2'b11;

always @(*) begin
    if (alu_en = 1'b1) begin
        if (flag_write = 1'b1) 
            curr_flags = next_flags;
        case (alu_b_sel) 
            none:  alu_val2 = 15'd0; 
            rs2:   alu_val2 = register_file[rs2];
            imm14: alu_val2 = imm14;
            imm16: alu_val2 = imm16;
        endcase     
        register_file[rd] = alu_result;
        alu_val1 = rs1;
    end
    else begin
        //do jack shit
    end
end
//data movement and stuff


localparam [1:0] param_alu_result = 2'b00,
                      param_imm16 = 2'b01,
                   param_sram_out = 2'b10,
                param_return_addr = 2'b11; 



/*always @(*) begin
    case (reg_write)
        1'b0: ; //do jack shit cuz ur not writing stuff
        1'b1: begin
            case (reg_wr_sel)
                alu_result:  register_file[rd] = alu_result;
                param_imm16: register_file[rd] = imm16;
                param_sram_out: begin
                    if (mem_read == 1'b1) begin
                    end
                end 
                param_return_addr: begin
                    if (branch_taken == 1'b1) begin
                        PC = imm16;
                    end
                    if (is_jal == 1'b1) begin
                        register_file[rd] = PC + 1;
                        PC = PC + imm16;
                    end
                    if (is_jalr == 1'b1) begin
                        register_file[rd] = PC + 1;
                        PC = register_file[rs1] + imm16;
                    end
                end; //same here, gotta do stuff
            endcase

        end
    endcase
end
*/



// sequential logic
reg [1:0] state;

localparam [1:0] HALT    = 2'b00, //might be enough? halt can just be held as a general purpose thing for waiting for sram reads and accelerators, etc.
                 PROGRAM = 2'b01,
                 EXECUTE = 2'b10,
                 TX      = 2'b11; //out

always @(posedge clk) begin



end

                 





endmodule