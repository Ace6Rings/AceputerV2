`include "defines.vh"

module Control_Unit (
    input  wire [31:0] instruction,
    input  wire [3:0]   curr_flags,

    output reg            mem_read, 
    output reg           mem_write,
    output reg          flag_write,

    output reg [2:0]    instr_type, //000 = nothing, 001 = ALU, 010 = ALUI, 100 = data, 101 = accelerator

    output reg [3:0]        sub_op,
    output reg [1:0]         alu_a,
    output reg [1:0]         alu_b,
    
    
);

//opcodes 
assign wire [1:0] opcode = instruction[31:30];
assign  sub_op = instruction [29:26];

//source and destination registers. for opcode = alu
assign  rd  = instruction[25:22],
        rs1 = instruction[21:18],
        rs2 = instruction[17:14];
assign  imm14 = instruction[13:0]; //imm14 is unsed for alu, but is useful for opcode =ctrl
// opcode = alui
//otherwise same as alu. rs2 is unused and [17:16] is unused too
//assign wire [15:0] imm16 = instruction [15:0];



always @(*) begin
    instr_type = 3'b000;
    case (opcode)
    `OP_CTRL:  begin
        instr_type = 3'b100;
        case (sub_op)
            `DATA_NOP: instr_type = 3'000; //do nothing
            `DATA_LDI: begin
                
            end


        endcase
    end
    `OP_ALU:   begin
        instr_type = 3'b001;
        alu_en = 1'b1; //set to true
        sub_op = instruction[29:26];
        rd     = instruction[25:22];
        rs1    = instruction[21:18];
        rs2    = instruction[17:14];
    end
    `OP_ALUI:  begin
        instr_type = 3'b010;
        alui_en = 1'b1; //set to true
        sub_op = instruction[29:26];
        rd     = instruction[25:22];
        rs1    = instruction[21:18];
        imm16  = instruction[15:0];
    end

    `OP_ACCEL: begin
        instr_type = 3'b101;
    end  

    endcase
end
endmodule