# SPDX-FileCopyrightText: © 2024 Steven Xie
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

CLK_NS = 20
MAGIC = 0x2856A7BC
END_PROG = 0x30000000
CS_HIGH = 0x02  # ui_in[1] = 1 (cs_n idle), sclk = 0

# OPCODES (2-bit opcode groups + 4-bit sub-opcodes)
NOP, LDI, LOAD, STORE, BR, JAL, JALR, HALT_OP, OUT, MOV = range(10)
ADD, ADC, SUB, CMP, AND, OR, XOR, NOT, SHL, SHR, ASR = range(11)
EQ, NE, LT = 0, 1, 10

enc  = lambda op, sub, rd=0, rs1=0, rs2=0, imm=0: ((op & 3) << 30) | ((sub & 0xF) << 26) | ((rd & 0xF) << 22) | ((rs1 & 0xF) << 18) | ((rs2 & 0xF) << 14) | (imm & 0x3FFF)
ctrl = lambda sub, rd=0, rs1=0, rs2=0, imm=0: enc(0, sub, rd, rs1, rs2, imm)
alu  = lambda sub, rd=0, rs1=0, rs2=0:        enc(1, sub, rd, rs1, rs2, 0)
alui = lambda sub, rd=0, rs1=0, imm=0:        enc(2, sub, rd, rs1, 0, imm)
HALT = ctrl(HALT_OP)

def qspi_miso(dut):
    return int(dut.uo_out.value) & 0xF

def qspi_active(dut):
    return (int(dut.uo_out.value) >> 4) & 1

async def reset(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_NS, unit="ns").start())
    dut.ena.value = 1
    dut.uio_in.value = 0
    dut.ui_in.value = CS_HIGH
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

async def qspi_word(dut, word=0):
    # Shift 8 nibbles MSB-first with CS=0 (and capture MISO), then raise CS=1 while SRAM writes
    rx = 0
    dut.ui_in.value = 0x00
    await ClockCycles(dut.clk, 4)
    for shift in range(28, -1, -4):
        nib = (word >> shift) & 0xF
        dut.ui_in.value = (nib << 2)
        await ClockCycles(dut.clk, 4)
        rx = (rx << 4) | qspi_miso(dut)
        dut.ui_in.value = (nib << 2) | 1
        await ClockCycles(dut.clk, 4)
    dut.ui_in.value = 0x00
    await ClockCycles(dut.clk, 4)
    dut.ui_in.value = CS_HIGH
    await ClockCycles(dut.clk, 4)
    return rx

async def run_program(dut, program, n_outputs):
    await reset(dut)
    seen = []

    for word in [MAGIC] + program + [END_PROG]:
        await qspi_word(dut, word)

    await ClockCycles(dut.clk, 60 * len(program) + 100)
    try:
        dut._log.info(
            f"top_state={dut.user_project.state.value} "
            f"cpu_en={dut.user_project.cpu_en.value} "
            f"core_state={dut.user_project.core16_inst.state.value} "
            f"pc={dut.user_project.core16_inst.PC.value} "
            f"instr={dut.user_project.instruction.value} "
            f"tx_req={dut.user_project.tx_req.value} "
            f"tx_data={dut.user_project.tx_data.value}"
        )
    except Exception as e:
        dut._log.info(f"debug probe unavailable: {e}")

    for _ in range(n_outputs):
        # Drop CS=0 and capture 8 nibbles from MISO for each OUT
        seen.append(await qspi_word(dut, 0))
        await ClockCycles(dut.clk, 60)

    await ClockCycles(dut.clk, 40)
    return seen

@cocotb.test()
async def test_reset_idle(dut):
    await reset(dut)
    await ClockCycles(dut.clk, 20)
    assert int(dut.uio_oe.value) == 0x00 and int(dut.uo_out.value) == 0x00

@cocotb.test()
async def test_isa_and_memory(dut):
    prog = [
        ctrl(LDI, 1, imm=0x2000),
        alui(SHL, 1, 1, 2),                   # R1 = 0x8000
        alui(ASR, 2, 1, 4),                   # R2 = 0xF800
        alui(SHR, 3, 1, 4),                   # R3 = 0x0800
        alu(ADD, 1, 2, 3),                    # R1 = 0x0000, C=1
        alui(ADC, 1, 1, 10),                  # R1 = 0x000B (tests carry)
        alu(NOT, 2, 1),                       # R2 = 0xFFF4
        ctrl(OUT, rs1=1, rs2=2),              # -> 0xFFF4000B
        alui(OR, 2, 2, 3),                    # R2 = 0xFFF7
        alui(AND, 2, 2, 0x0FF0),              # R2 = 0x0FF0
        alui(XOR, 1, 2, 0x0555),              # R1 = 0x0AA5
        alui(SUB, 3, 1, 0x0500),              # R3 = 0x05A5
        ctrl(MOV, 4, rs1=3),                  # R4 = 0x05A5
        ctrl(OUT, rs1=1, rs2=4),              # -> 0x05A50AA5
        ctrl(STORE, rs1=0, rs2=1, imm=200),   # SRAM[200] bank 0
        ctrl(LDI, 7, imm=250),
        ctrl(STORE, rs1=7, rs2=4, imm=50),    # SRAM[300] bank 1
        ctrl(LOAD, 5, rs1=0, imm=200),
        ctrl(LOAD, 6, rs1=7, imm=50),
        ctrl(LDI, 0, imm=99),                 # verify R0 stays 0
        alu(ADD, 0, 1, 4),                    # verify R0 stays 0
        alu(ADD, 5, 5, 0),
        ctrl(OUT, rs1=5, rs2=6),              # -> 0x05A50AA5
        HALT,
    ]
    assert await run_program(dut, prog, 3) == [0xFFF4000B, 0x05A50AA5, 0x05A50AA5]

@cocotb.test()
async def test_branches_and_halt(dut):
    prog = [
        ctrl(LDI, 1, imm=3),
        ctrl(LDI, 2, imm=0),
        ctrl(JAL, 15, imm=10),                # call sub at 12, R15 = 3
        alui(SUB, 1, 1, 1),
        ctrl(BR, NE, imm=2),                  # loop while R1 != 0
        ctrl(BR, EQ, imm=7),                  # taken -> 7
        ctrl(LDI, 2, imm=0),                  # skipped
        alui(SUB, 3, 0, 1),                   # 0 - 1 = 0xFFFF (N=1, V=0)
        ctrl(BR, LT, imm=10),                 # signed LT taken -> 10
        ctrl(LDI, 2, imm=0),                  # skipped
        ctrl(OUT, rs1=2, rs2=1),              # -> 0x0000001E
        HALT,
        alui(ADD, 2, 2, 10),                  # subroutine: R2 += 10
        ctrl(JALR, 0, rs1=15),                # return to R15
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
    prog = [ctrl(LDI, 1, imm=0x1234)] * 253 + [ctrl(OUT, rs1=1, rs2=1), HALT]
    assert await run_program(dut, prog, 1) == [0x12341234]