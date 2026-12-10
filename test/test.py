import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

MAGIC = 0x2856E1CC

def enc(op, sub, rd=0, rs1=0, rs2=0, imm=0):
    return ((op & 3) << 30) | ((sub & 0xF) << 26) | ((rd & 0xF) << 22) | \
           ((rs1 & 0xF) << 18) | ((rs2 & 0xF) << 14) | (imm & 0x3FFF)
