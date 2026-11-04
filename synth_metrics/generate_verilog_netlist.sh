#!/bin/bash

SRC="../src"

# VHDL in order of dependency
FILES=(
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
    $(SRC)/datapath/PISO.vhd \
    $(SRC)/datapath/SIPO.vhd \
    $(SRC)/datapath/input_buffer.vhd \
    $(SRC)/datapath/output_buffer.vhd \
    $(SRC)/datapath/decoupling_buffer.vhd \
    $(SRC)/datapath/PADDING.vhd \
    $(SRC)/datapath/input_processing_stage.vhd \
    $(SRC)/keccak_core/simplified_keccak_round_constants_gen.vhd \
    $(SRC)/keccak_core/k_state_pipeline_reg.vhd \
    $(SRC)/keccak_core/keccak_round_subpipelined.vhd \
    $(SRC)/datapath/state_to_array.vhd \
    $(SRC)/datapath/array_to_state.vhd \
    $(SRC)/datapath/round_counter_subpipelined.vhd \
    $(SRC)/datapath/KeccakF1600_round_subpipelined.vhd \
    $(SRC)/datapath/VSX.vhd \
    $(SRC)/datapath/keccak_permutation_stage.vhd \
    $(SRC)/datapath/datapath.vhd \
    $(SRC)/control_unit/control_unit.vhd \
    $(SRC)/wrapper/LOCO_SHA3.vhd
)

TOP_MODULE="LOCO_SHA3"
INTERMEDIATE_VHDL="synth_LOCO_SHA3.vhd"
OUTPUT_VERILOG="LOCO_SHA3.v"

echo "--- Step 1: Analyzing VHDL files ---"
for file in "${FILES[@]}"; do
    ghdl -a --std=08 -fsynopsys "$file"
    if [ $? -ne 0 ]; then
        echo "Error: GHDL failed to analyze $file"
        exit 1
    fi
done

echo "--- Step 2: Synthesizing to VHDL Netlist ---"
# goal: generate a simplified VHDL file that Yosys can parse more easily
ghdl --synth --std=08 -fsynopsys ${TOP_MODULE} > ${INTERMEDIATE_VHDL}

if [ ! -s ${INTERMEDIATE_VHDL} ]; then
    echo "Error: Synthesis output is empty."
    exit 1
fi

echo "--- Step 3: Converting Netlist to Verilog via Yosys ---"
yosys -p "
    hierarchy -top ${TOP_MODULE};
    proc;
    opt;
    write_verilog -norename ${OUTPUT_VERILOG}
"

ghdl --synth --std=08 -fsynopsys --out=verilog ${TOP_MODULE} > ${OUTPUT_VERILOG}
if [ $? -eq 0 ] && [ -s ${OUTPUT_VERILOG} ]; then
    echo "LOCO_SHA3.v generated successfully!"
else
    echo "verilog generation failed"
    exit 1
fi