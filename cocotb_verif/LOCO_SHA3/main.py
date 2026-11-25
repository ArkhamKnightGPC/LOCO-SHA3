import ctypes
import os
import random
import math

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

######################## C goldenlib ########################
lib_path = os.path.abspath("./libgolden.so")
libgolden = ctypes.CDLL(lib_path)

# argument and return types for type safety
libgolden.golden_LOCO_SHA3.argtypes = [
    ctypes.c_int,                     # sha3_mode
    ctypes.POINTER(ctypes.c_uint8),  # input words
    ctypes.c_size_t,                  # inputWordLen
    ctypes.c_size_t,                  # outputWordLen
    ctypes.POINTER(ctypes.c_uint8)   # output words
]
libgolden.golden_LOCO_SHA3.restype = None

def get_golden_reference(sha3_mode, din_words, inputWordLen, outputWordLen):

    c_input = (ctypes.c_uint8 * inputWordLen)(*din_words)
    c_output = (ctypes.c_uint8 * outputWordLen)()

    libgolden.golden_LOCO_SHA3(sha3_mode, c_input, inputWordLen, outputWordLen, c_output)
    return list(c_output)
############################################################

NUM_TEST_CASES = 10
CLOCK_PERIOD_NS = 20 # 50MHz clock

#@cocotb.test(timeout_time=50000000000, timeout_unit="fs")
@cocotb.test()
async def randomized_tests(dut):
    random.seed(4) #can be use to remake a test to check fixes OR change test entirely!

    cocotb.start_soon(Clock(dut.clk, CLOCK_PERIOD_NS, unit="ns").start())

    # init with '0' on all inputs
    dut.rst_n.value = 0
    dut.clock_en.value = 0
    dut.clear.value = 0
    dut.sha3_mode.value = 0
    dut.output_length.value = 0
    dut.din.value = 0x00
    dut.din_valid.value = 0
    dut.last_block.value = 0
    await Timer(5*CLOCK_PERIOD_NS, unit="ns")
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    dut.clock_en.value = 1
    await RisingEdge(dut.clk)

    for test_idx in range(NUM_TEST_CASES):
        # in binary: 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        sha3_mode = random.choice([0, 1, 2, 3, 4, 5])

        if sha3_mode <= 3:
            # if sha3_mode is a hash, outputByteLen is fixed and input represents a large message
            inputByteLen = random.choice(range(1024, 4096))
            outputByteLen = 224//8 if sha3_mode==0 else (256//8 if sha3_mode==1 else (384//8 if sha3_mode==2 else 512//8))
        else:
            # if sha3_mode is a XOF, outputByteLen can be arbitrarily large and input represents a small seed
            inputByteLen = random.choice(range(32, 64))
            outputByteLen = random.choice(range(1024, 8192))

        dut.sha3_mode.value = sha3_mode
        dut.output_length.value = 8*outputByteLen ## 8-bit words

        dut.clear.value = 1 # clear='1' pulse sends state machine back to IDLE
        await RisingEdge(dut.clk)
        dut.clear.value = 0
        await RisingEdge(dut.clk)

        cocotb.log.info(f"--- TEST {test_idx}: {'SHA3-224' if sha3_mode==0 else 'SHA3-256' if sha3_mode==1 else 'SHA3-384' if sha3_mode==2 else 'SHA3-512' if sha3_mode==3 else 'SHAKE128' if sha3_mode == 4 else 'SHAKE256'} ---")

        din = [ random.getrandbits(8) for i in range(inputByteLen)]
        cocotb.log.info(f"TEST {test_idx} din ({inputByteLen} input words)")
        for din_word in din:
            cocotb.log.info(f"0x{din_word:02X}")

        for i in range(inputByteLen):
            assert dut.ready_to_receive_data.value == 1, ("LOCO_SHA3 should be ready to receive message")
            dut.din_valid.value = 1
            dut.din.value = din[i]
            dut.last_block.value = 0
            await RisingEdge(dut.clk)

            # to replicate NEORV32 SLINK performance in LOCO-SoC, add a small delay between words in input stream
            dut.din_valid.value = 0
            dut.last_block.value = 0
            await RisingEdge(dut.clk)
            await RisingEdge(dut.clk)

        ######################################################
        if sha3_mode <= 3:
            # Final byte containing HASH domain separation (10 = 0x2)
            # and the start of Keccak 10*1 padding to complete a full byte -> 0x06
            assert dut.ready_to_receive_data.value == 1, ("LOCO_SHA3 should be ready to receive domain separation")
            dut.din_valid.value = 1
            dut.din.value = 0x06
            dut.last_block.value = 1  # This is the final input word
            await RisingEdge(dut.clk)

            dut.din_valid.value = 0
            dut.last_block.value = 0
            await RisingEdge(dut.clk)
            await RisingEdge(dut.clk)
        else:
            # Final byte containing XOF domain separation (1111 = 0xF)
            # and the start of Keccak 10*1 padding to complete a full byte -> 0x1F
            assert dut.ready_to_receive_data.value == 1, ("LOCO_SHA3 should be ready to receive domain separation")
            dut.din_valid.value = 1
            dut.din.value = 0x1F
            dut.last_block.value = 1  # This is the final input word
            await RisingEdge(dut.clk)

            dut.din_valid.value = 0
            dut.last_block.value = 0
            await RisingEdge(dut.clk)
            await RisingEdge(dut.clk)
        ######################################################

        dut.din_valid.value = 0
        dut.din.value = 0x00
        dut.last_block.value = 0

        WARMUP_CYCLES = 20000   # 0% chance of stalls before this cycle
        MAX_STALL_PROB = 1/20000 # 1 stall every 20000 cycles
        RAMP_RATE = 1e-5

        cocotb.log.info(f"TEST {test_idx} OUTPUT")
        output_words = []
        cycle = 0
        while dut.done.value == 0: # len(output_words) < outputWordLen:
            cycle += 1

            await RisingEdge(dut.clk)
            if dut.serial_out_valid.value == 1:
                serial_out_int = int(dut.serial_out.value)
                output_words.append(serial_out_int)
                cocotb.log.info(f"0x{serial_out_int:02X}")

            # to replicate NEORV32 SLINK performance, add clock disables when receiving buffer at the output gets full
            # we use a simulated-annealing approach, disables are random and get more frequent as time progresses
            if cycle > WARMUP_CYCLES:
                stall_prob = MAX_STALL_PROB * (1 - math.exp(-RAMP_RATE*(cycle - WARMUP_CYCLES)))
                if random.random() < stall_prob:
                    dut.clock_en.value = 0
                    for i in range(100):
                        cycle += 1
                        await RisingEdge(dut.clk)
                    dut.clock_en.value = 1

        assert dut.done.value == 1, ("LOCO_SHA3 should be done squeezing")

        golden_words = get_golden_reference(dut.sha3_mode.value, din, inputByteLen, outputByteLen)

        cocotb.log.info(f"TEST {test_idx} GOLDEN")
        for golden_word in golden_words:
            cocotb.log.info(f"0x{golden_word:02X}")

        assert golden_words == output_words, (
            f"Mismatch in Test {test_idx}!\n"
            f"Expected: {[hex(x) for x in golden_words]}\n"
            f"Got:      {[hex(x) for x in output_words]}"
        )

    cocotb.log.info("Simulation completed!")