# Randomized verification tests for LOCO-SHA3 and LOCO-SHAKE with cocotb

The goal of the testbench presented here, [using the cocotb Python package](https://www.cocotb.org/), is to test **LOCO-SHA3** and the **LOCO-SHAKE** variant against C reference code with random input patterns.

The C reference functions are taken from the **csprng_hash**, **fips202** files from the [CROSS digital signature scheme's C reference implementation](https://github.com/CROSS-signature/CROSS-implementation).

## Setup

To setup your Python venv and install the **cocotb** package, run
```
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```
then to run the randomized tests, run
```
cd LOCO_SHA3/
make &> LOCO_SHA3_tests.log
```
or
```
cd LOCO_SHAKE/
make &> LOCO_SHAKE_tests.log
```
note that a waveform file **.vcd** is generated from the testbench run.

The Makefile compiles the golden C code and generates an executable that is used to compare the **LOCO-SHA3**/**LOCO-SHAKE** generated output during the testbench run.