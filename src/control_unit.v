`include "defines.vh"

module Control_Unit (
    input  wire [31:0] instruction,
    input  wire [3:0]   curr_flags,

    output reg             alui_en,
    output reg              alu_en,
    output reg            mem_read, 
    output reg           mem_write,
    output reg          flag_write,
    output reg        branch_taken,
    output reg              is_jal,
    output reg             is_jalr,
    output reg              is_out,
    output reg             is_halt,
    output reg            is_accel
);

//opcodes
wire [1:0] opcode;
wire [3:0] sub_op;
wire [3:0] rd, rs1, rs2;
wire [13:0] imm14;
wire [15:0] imm16;
reg [2:0] instr_type;
reg alu_en, alui_en;

assign opcode = instruction[31:30];
assign sub_op = instruction[29:26];

//source and destination registers. for opcode = alu
assign rd = instruction[25:22];
assign rs1 = instruction[21:18];
assign rs2 = instruction[17:14];
assign imm14 = instruction[13:0]; //imm14 is unsed for alu, but is useful for opcode =ctrl

// opcode = alui
//otherwise same as alu. rs2 is unused and [17:16] is unused too
//assign wire [15:0] imm16 = instruction [15:0];
assign imm16 = instruction[15:0];



always @(*) begin
    instr_type = 3'b000;
    case (opcode)
    `OP_CTRL:  begin
        instr_type = 3'b100;
        case (sub_op)
            `DATA_NOP: instr_type = 3'b000; //do nothing
            `DATA_LDI: begin
                
            end
        endcase
    end
    `OP_ALU:   begin
        instr_type = 3'b001;
        alu_en = 1'b1; //set to true
    end
    `OP_ALUI:  begin
        instr_type = 3'b010;
        alui_en = 1'b1; //set to true
    end

    `OP_ACCEL: begin
        instr_type = 3'b101;
    end  

    endcase
end
endmodule