import _collections_abcfrrom
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

MAGIC = 676767676 


#defines and stuff
OP_CTRL, OP_ALU, OP_ALUI = 0, 1, 2
DATA_NOP, DATA_LDI, DATA_LOAD, DATA_STORE, DATA_BRANCH, DATA_JAL, DATA_JALR, DATA_HALT, DATA_OUT, DATA_MOV = range(10)
ALU_ADD, ALU_ADC, ALU_SUB, ALU_CMP, ALU_AND, ALU_OR, ALU_XOR, ALU_NOT, ALU_SHL, ALU_SHR, ALU_ASR = range(11)
COND = {
    "EQ": 0x0, "NE": 0x1, "CS": 0x2, "CC": 0x3,
    "MI": 0x4, "PL": 0x5, "VS": 0x6, "VC": 0x7,
    "HI": 0x8, "LS": 0x9, "LT": 0xA, "GE": 0xB,
    "GT": 0xC, "LE": 0xD, "AL": 0xE,
}


def enc(op, sub, rd=0, rs1=0, rs2=0, imm=0):
    return ((op & 3) << 30) | ((sub & 0xF) << 26) | ((rd & 0xF) << 22) | ((rs1 & 0xF) << 18) | ((rs2 & 0xF) << 14) | (imm & 0x3FFF)

def enc16(op, sub, rd=0, rs1=0, imm16=0):
    return ((op & 3) << 30) | ((sub & 0xF) << 26) | ((rd & 0xF) << 22) | ((rs1 & 0xF) << 18) | (imm16 & 0xFFFF)