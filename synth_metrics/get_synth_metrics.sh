#!/usr/bin/env bash

set -e

echo "Starting synth_metrics analysis for sha3_core..."

mkdir -p ./metrics
mkdir -p ./synth_outputs

yosys -s ./synthesize_LOCO_SHA3.ys
sta ./grade_timing.sta

echo "Metrics are available in the ./metrics/ directory."