.DEFAULT_GOAL := sim

ROOT_DIR = ..
SRC = $(ROOT_DIR)/../src

# Build shared library from C sources in parent directory
C_SRC  = $(wildcard $(ROOT_DIR)/lib/*.c) $(wildcard $(ROOT_DIR)/include/*.c)
CFLAGS = -I$(ROOT_DIR)/include -I$(ROOT_DIR)/lib -fPIC -O2

# Build rule for the shared library
libgolden.so: $(C_SRC)
	gcc $(CFLAGS) -shared -o $@ $^

sim: libgolden.so

############ COCOTB MAKEFILE ############
SIM ?= ghdl
TOPLEVEL_LANG ?= vhdl

SIM_ARGS += --vcd=wave.vcd
EXTRA_ARGS += --std=08 -fsynopsys

SRC = ../../src

VHDL_SOURCES += \
    $(SRC)/keccak_core/keccak_globals.vhd \
    $(SRC)/wrapper/sha3_globals.vhd \
    $(SRC)/basic_circuits/reg.vhd \
    $(SRC)/basic_circuits/decoupling_buffer_reg.vhd \
    $(SRC)/basic_circuits/mux21.vhd \
    $(SRC)/basic_circuits/mux31.vhd \
    $(SRC)/basic_circuits/nmux21.vhd \
    $(SRC)/basic_circuits/nxor.vhd \
    $(SRC)/basic_circuits/rising_edge_detector.vhd \
    $(SRC)/datapath/indexed_FF_chain.vhd \
    $(SRC)/datapath_SHAKE/PISO.vhd \
    $(SRC)/datapath_SHAKE/SIPO.vhd \
    $(SRC)/datapath_SHAKE/input_buffer.vhd \
    $(SRC)/datapath_SHAKE/output_buffer.vhd \
    $(SRC)/datapath/decoupling_buffer_input.vhd \
    $(SRC)/datapath_SHAKE/decoupling_buffer_output_SHAKE.vhd \
    $(SRC)/datapath_SHAKE/PADDING.vhd \
    $(SRC)/datapath_SHAKE/input_processing_stage.vhd \
    $(SRC)/keccak_core/simplified_keccak_round_constants_gen.vhd \
    $(SRC)/keccak_core/k_state_pipeline_reg.vhd \
    $(SRC)/keccak_core/keccak_round_subpipelined_SHAKE.vhd \
    $(SRC)/datapath/state_to_array.vhd \
    $(SRC)/datapath/array_to_state.vhd \
    $(SRC)/datapath_SHAKE/round_counter_subpipelined.vhd \
    $(SRC)/datapath_SHAKE/KeccakF1600_round_subpipelined.vhd \
    $(SRC)/datapath_SHAKE/VSX.vhd \
    $(SRC)/datapath_SHAKE/keccak_permutation_stage.vhd \
    $(SRC)/datapath_SHAKE/datapath.vhd \
    $(SRC)/control_unit/control_unit.vhd \
    $(SRC)/wrapper/LOCO_SHAKE.vhd

# COCOTB_TOPLEVEL is the name of the toplevel module in your Verilog or VHDL file
TOPLEVEL = loco_shake #lowercase name for GHDL
COCOTB_TOPLEVEL = LOCO_SHAKE

# COCOTB_TEST_MODULES is the basename of the Python test file(s)
COCOTB_TEST_MODULES = main

# default log level of all "cocotb" Python loggers
COCOTB_LOG_LEVEL = INFO

# Enable waveform generation
WAVES = 1

# include cocotb's make rules to take care of the simulator setup
include $(shell cocotb-config --makefiles)/Makefile.sim