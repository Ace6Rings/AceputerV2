`include "defines.vh"

module Control_Unit (
    input  wire [31:0] instruction,
    input  wire [3:0]   curr_flags,

    output wire           mem_read, 
    output wire          mem_write,
    output wire           read_alu, //1 = read, 0 = don't

    output wire [3:0]       opcode,
    output wire [3:0]           rd,
    output wire [3:0]          rs1,
    output wire [3:0]          rs2,
    output wire [15:0]       imm16,
    output wire [15:0]   sxt_imm14,
);

//opcodes 
wire [1:0] opcode = instruction[31:30];
wire [3:0] sub_op = instruction [29:26];

//source and destination registers. for opcode = alu

wire [3:0]  rd  = instruction[25:22],
            rs1 = instruction[21:18],
            rs2 = instruction[17:14];
wire [13:0] imm14 = instruction[13:0]; //imm14 is unsed for alu, but is useful for opcode =ctrl
// opcode = alui
//otherwise same as alu. rs2 is unused and [17:16] is unused too
wire [15:0] imm16 = instruction [15:0];



always @(*) begin
    case (opcode)
    `OP_CTRL:  begin



    end
    `OP_ALU:   begin
        
    end
    `OP_ALUI:  begin

    end

    `OP_ACCEL: begin

    end  











    endcase



end
















endmodule