# SPDX-FileCopyrightText: © 2024 Steven Xie
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

CLK_NS = 20

# OPCODES (2-bit opcode groups + 4-bit sub-opcodes)
NOP, LDI, LOAD, STORE, BR, JAL, JALR, HALT_OP, OUT, MOV = range(10)
ADD, ADC, SUB, CMP, AND, OR, XOR, NOT, SHL, SHR, ASR = range(11)
CORDIC_SINCOS, CORDIC_ATAN, CORDIC_MAG, CORDIC_ROT, CORDIC_MUL, CORDIC_DIV = range(6)
CORDIC_ACCEL = 0
EQ, NE, MI, VS, LT = 0, 1, 4, 6, 10

enc   = lambda op, sub, rd=0, rs1=0, rs2=0, imm=0: ((op & 3) << 30) | ((sub & 0xF) << 26) | ((rd & 0xF) << 22) | ((rs1 & 0xF) << 18) | ((rs2 & 0xF) << 14) | (imm & 0x3FFF)
ctrl  = lambda sub, rd=0, rs1=0, rs2=0, imm=0: enc(0, sub, rd, rs1, rs2, imm)
alu   = lambda sub, rd=0, rs1=0, rs2=0:        enc(1, sub, rd, rs1, rs2, 0)
alui  = lambda sub, rd=0, rs1=0, imm=0:        enc(2, sub, rd, rs1, 0, imm)
accel = lambda sub, rd1=0, rs1=0, rs2=0, rd2=0, rs3=0, aid=CORDIC_ACCEL: enc(
    3, sub, rd1, rs1, rs2, ((rd2 & 0xF) << 10) | ((rs3 & 0xF) << 6) | (aid & 0x3)
)
HALT = ctrl(HALT_OP)

MAGIC    = 0x2856A7BC  # 676767676: start upload (IDLE -> PROGRAM)
END_PROG = 0x30000000  # end upload (PROGRAM -> ACTIVE)
CS_HIGH  = 0x02        # ui_in[1] = 1 (idle)

def qspi_miso(dut):
    return int(dut.uo_out.value) & 0xF

async def reset(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_NS, unit="ns").start())
    dut.ena.value = 1
    dut.uio_in.value = 0
    dut.ui_in.value = CS_HIGH
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

async def send_word(dut, word=0):
    # Shift 8 nibbles MSB-first with CS=0, then raise CS=1 while SRAM writes
    rx = 0
    dut.ui_in.value = 0x00
    await ClockCycles(dut.clk, 4)
    for shift in range(28, -1, -4):
        nib = (word >> shift) & 0xF
        dut.ui_in.value = (nib << 2) | 0x00
        await ClockCycles(dut.clk, 4)
        rx = (rx << 4) | qspi_miso(dut)
        dut.ui_in.value = (nib << 2) | 0x01
        await ClockCycles(dut.clk, 4)
    dut.ui_in.value = CS_HIGH
    await ClockCycles(dut.clk, 6)
    return rx

async def run_program(dut, program, n_outputs):
    await reset(dut)
    seen = []

    for word in [MAGIC] + program + [END_PROG]:
        await send_word(dut, word)

    for i in range(n_outputs):
        # Wait for the CPU to execute up to OUT (TX_WAIT holds tx_data until QSPI clocks it out)
        wait = (45 * len(program) + 200) if i == 0 else max(250, 45 * len(program))
        await ClockCycles(dut.clk, wait)
        seen.append(await send_word(dut))

    await ClockCycles(dut.clk, 40)
    if seen:
        assert int(dut.uo_out.value) == (seen[-1] & 0xF)
    return seen

@cocotb.test()
async def test_reset_idle(dut):
    await reset(dut)
    await ClockCycles(dut.clk, 20)
    assert int(dut.uio_oe.value) == 0x00 and int(dut.uo_out.value) == 0x00

@cocotb.test()
async def test_isa_and_memory(dut):
    prog = [
        ctrl(LDI, 1, imm=8),
        ctrl(LDI, 2, imm=3),
        alu(ADD, 3, 1, 2),
        alui(SUB, 4, 2, imm=15),
        ctrl(OUT, rs1=3, rs2=4),
        ctrl(LDI, 5, imm=0x0AA5),
        ctrl(LDI, 6, imm=0x0F00),
        alu(XOR, 7, 5, 6),
        ctrl(MOV, 8, rs1=5),
        alu(AND, 9, 8, 5),
        alu(OR, 10, 7, 0),
        ctrl(LDI, 11, imm=1),
        alu(SHL, 10, 10, 11),
        alu(SHR, 10, 10, 11),
        ctrl(OUT, rs1=9, rs2=10),
        ctrl(STORE, rs1=0, rs2=9, imm=0x080),   # low 16-bit SRAM bank (addr[8]=0)
        ctrl(STORE, rs1=0, rs2=10, imm=0x180),  # high 16-bit SRAM bank (addr[8]=1)
        ctrl(LOAD, 12, rs1=0, imm=0x080),
        ctrl(LOAD, 13, rs1=0, imm=0x180),
        ctrl(OUT, rs1=12, rs2=13),
        HALT,
    ]
    assert await run_program(dut, prog, 3) == [0xFFF4000B, 0x05A50AA5, 0x05A50AA5]

@cocotb.test()
async def test_branches_and_halt(dut):
    prog = [
        ctrl(LDI, 1, imm=3),
        ctrl(LDI, 2, imm=0),
        alui(ADD, 2, 2, imm=10),
        alui(SUB, 1, 1, imm=1),
        ctrl(BR, rd=NE, imm=2),
        alu(CMP, rs1=2, rs2=1),
        ctrl(BR, rd=LT, imm=9),
        ctrl(OUT, rs1=2, rs2=0),
        HALT,
        ctrl(LDI, 2, imm=0xEE),
        ctrl(OUT, rs1=2, rs2=0),
    ]
    assert await run_program(dut, prog, 1) == [0x0000001E]

@cocotb.test()
async def test_back_to_back_out(dut):
    prog = [
        ctrl(LDI, 1, imm=0x1234),  # loads
        ctrl(LDI, 2, imm=0x2BCD),
        ctrl(LDI, 3, imm=0x0055),
        ctrl(OUT, rs1=1, rs2=2),   # 1st back-to-back OUT -> 0x2BCD1234
        ctrl(OUT, rs1=2, rs2=3),   # 2nd back-to-back OUT -> 0x00552BCD
        ctrl(OUT, rs1=3, rs2=1),   # 3rd consecutive OUT  -> 0x12340055
        HALT,
    ]
    assert await run_program(dut, prog, 3) == [0x2BCD1234, 0x00552BCD, 0x12340055]

@cocotb.test()
async def test_max_program(dut):
    # Max upload before write_pointer == 255 auto-activates on src/project.v is 255 words
    prog = [ctrl(LDI, 1, imm=0x1234)] * 253 + [ctrl(OUT, rs1=1, rs2=1), HALT]
    assert await run_program(dut, prog, 1) == [0x12341234]

@cocotb.test()
async def test_cordic_trig(dut):
    prog = [
        ctrl(LDI, 1, imm=0x2000),                           # r1 = 0.5 / 45 deg
        ctrl(LDI, 2, imm=0x1800),                           # r2 = 0.375
        alu(ADD, 3, 1, 1),                                  # r3 = 1.0 / 90 deg (0x4000)
        alu(ADD, 4, 1, 3),                                  # r4 = 135 deg (0x6000)
        alui(SUB, 5, 0, imm=0x2000),                        # r5 = -0.5 (0xE000)
        accel(CORDIC_SINCOS, rd1=6, rs1=1, rd2=7),          # cos(45)=0x2D41, sin(45)=0x2D41
        ctrl(OUT, rs1=6, rs2=7),
        accel(CORDIC_SINCOS, rd1=6, rs1=4, rd2=7),          # cos(135)=0xD2BF, sin(135)=0x2D41
        ctrl(OUT, rs1=6, rs2=7),
        accel(CORDIC_ATAN, rd1=6, rs1=5, rs2=1, rd2=7),     # atan2(0.5, -0.5)=0x6000, unscaled mag=0x4A86
        ctrl(OUT, rs1=6, rs2=7),
        accel(CORDIC_MAG, rd1=6, rs1=2, rs2=1, rd2=7),      # mag(0.375, 0.5)=0x2800 (0.625), angle=0x25C8
        ctrl(OUT, rs1=6, rs2=7),
        accel(CORDIC_ROT, rd1=6, rs1=1, rs2=0, rd2=7, rs3=3), # rot((0.5, 0), 90 deg) -> (0x0000, 0x34B3)
        ctrl(OUT, rs1=6, rs2=7),
        HALT,
    ]
    assert await run_program(dut, prog, 5) == [
        0x2D412D41,
        0x2D41D2BF,
        0x4A866000,
        0x25C82800,
        0x34B30000,
    ]

@cocotb.test()
async def test_cordic_linear(dut):
    prog = [
        ctrl(LDI, 1, imm=0x2000),                           # r1 = 0.5
        ctrl(LDI, 2, imm=0x3000),                           # r2 = 0.75
        alui(SUB, 3, 0, imm=0x2000),                        # r3 = -0.5 (0xE000)
        alu(ADD, 4, 1, 1),                                  # r4 = 1.0  (0x4000)
        accel(CORDIC_MUL, rd1=5, rs1=1, rs2=2),             # 0.5 * 0.75 = 0.375 (0x1800)
        accel(CORDIC_MUL, rd1=6, rs1=3, rs2=1),             # -0.5 * 0.5 = -0.25 (0xF000), N=1
        ctrl(BR, rd=MI, imm=8),
        ctrl(LDI, 6, imm=0x0BAD),
        ctrl(OUT, rs1=5, rs2=6),
        accel(CORDIC_DIV, rd1=7, rs1=2, rs2=1),             # 0.75 / 0.5 = 1.5 (0x6001)
        accel(CORDIC_DIV, rd1=8, rs1=3, rs2=4),             # -0.5 / 1.0 = -0.5 (0xE001)
        ctrl(OUT, rs1=7, rs2=8),
        accel(CORDIC_DIV, rd1=9, rs1=1, rs2=0),             # 0.5 / 0 -> 0x0000, V=1 Z=1
        ctrl(BR, rd=VS, imm=15),
        ctrl(LDI, 9, imm=0x0BAD),
        ctrl(OUT, rs1=9, rs2=0),
        HALT,
    ]
    assert await run_program(dut, prog, 3) == [
        0xF0001800,
        0xE0016001,
        0x00000000,
    ]