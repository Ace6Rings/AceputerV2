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


class Program:
    """Two-pass builder supporting symbolic labels for BRANCH and forward JAL."""
    def __init__(self):
        self.ops = []
        self.labels = {}

    def label(self, name):
        self.labels[name] = len(self.ops)

    def emit(self, fn):
        self.ops.append(fn)

    def nop(self):                          self.emit(lambda pc: enc(OP_CTRL, DATA_NOP))
    def ldi(self, rd, imm16):               self.emit(lambda pc: enc16(OP_CTRL, DATA_LDI, rd=rd, imm16=imm16))
    def mov(self, rd, rs1):                 self.emit(lambda pc: enc(OP_CTRL, DATA_MOV, rd=rd, rs1=rs1))
    def load(self, rd, rs1, imm=0):         self.emit(lambda pc: enc(OP_CTRL, DATA_LOAD, rd=rd, rs1=rs1, imm=imm))
    def store(self, rs2, rs1, imm=0):       self.emit(lambda pc: enc(OP_CTRL, DATA_STORE, rs1=rs1, rs2=rs2, imm=imm))
    def out(self, rs1, rs2=0):              self.emit(lambda pc: enc(OP_CTRL, DATA_OUT, rs1=rs1, rs2=rs2))
    def halt(self):                         self.emit(lambda pc: enc(OP_CTRL, DATA_HALT))
    def alu(self, sub, rd, rs1, rs2=0):     self.emit(lambda pc: enc(OP_ALU, sub, rd=rd, rs1=rs1, rs2=rs2))
    def alui(self, sub, rd, rs1, imm16):    self.emit(lambda pc: enc16(OP_ALUI, sub, rd=rd, rs1=rs1, imm16=imm16))
    def cmp(self, rs1, rs2):                self.alu(ALU_CMP, 0, rs1, rs2)
    def cmpi(self, rs1, imm16):             self.alui(ALU_CMP, 0, rs1, imm16)
    def branch(self, cond, target):         self.emit(lambda pc: enc16(OP_CTRL, DATA_BRANCH, rd=COND[cond], imm16=self.labels[target]))
    def jal(self, rd, target):              self.emit(lambda pc: enc16(OP_CTRL, DATA_JAL, rd=rd, imm16=self.labels[target] - pc))
    def jalr(self, rd, rs1, imm=0):         self.emit(lambda pc: enc(OP_CTRL, DATA_JALR, rd=rd, rs1=rs1, imm=imm))

    def build(self):
        return [fn(pc) for pc, fn in enumerate(self.ops)]

    def pack_ui(sclk, cs_n, mosi=0):
        return ((mosi & 0xF) << 2) | ((cs_n & 1) << 1) | (sclk & 1)

async def qspi_xfer32(dut, word):
    rx = 0
    dut.ui_in.value = pack_ui(sclk=0, cs_n=0, mosi=(word >> 28) & 0xF)
    await ClockCycles(dut.clk, 8)  # settle 3-FF cs_n_sync

    for i in range(8):
        nib_out = (word >> (28 - 4 * i)) & 0xF
        dut.ui_in.value = pack_ui(sclk=0, cs_n=0, mosi=nib_out)
        await ClockCycles(dut.clk, 8)
        nib_in = int(dut.uo_out.value) & 0xF  # sample MISO before/at rising sclk
        dut.ui_in.value = pack_ui(sclk=1, cs_n=0, mosi=nib_out)
        await ClockCycles(dut.clk, 8)
        dut.ui_in.value = pack_ui(sclk=0, cs_n=0, mosi=nib_out)
        await ClockCycles(dut.clk, 8)
        rx = ((rx << 4) | nib_in) & 0xFFFFFFFF