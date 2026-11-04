# LOCO-SHA3: a LOosely-COupled data-stream coprocessor for SHA-3 hash and extendable-output functions

This repository contains the VHDL code for **LOCO-SHA3**, a dedicated digital hardware architecture for [SHA-3 hash and extendable-output functions](https://csrc.nist.gov/pubs/fips/202/final) designed to be used as a loosely-coupled hardware accelerator.

A variant of the **LOCO-SHA3** coprocessor, called **LOCO-SHAKE**, is also provided and implements only the SHA-3 extendable-output functions SHAKE128 and SHAKE256, which are sufficent to accelerate PQC schemes such as the [CROSS](https://cross-crypto.com/) and [SPHINCS+](https://sphincs.org/) digital signature schemes.

The decoupled three stage structure of **LOCO-SHA3** means that the only modifications necessart to support different I/O data stream widths are the values to VHDL generics, in particular the size of the decoupling buffers. That being said, **for compatibility with software implementations where input and output vectors are 8-bit *uint8_t* elements, the 8-bit word size was preferred**.

Verification for **LOCO-SHA3** uses randomized tests with the [cocotb Python package](https://www.cocotb.org/) comparing the RTL generated output against output from [a C reference implementation](https://github.com/CROSS-signature/CROSS-implementation/tree/main). For more details, please check the *cocotb_verif/* folder.

## LOCO-SHA3 datapath

![](LOCO_SHA3_datapath.png)

Scripts for early ASIC synthesis metrics are provided using the [Yosys synthesis tool](https://yosyshq.net/yosys/) and the [OpenSTA static timing analyser](https://github.com/The-OpenROAD-Project/OpenSTA). A standard-cell library .lib file from the open-source [Google/SkyWater Open Source PDK](https://github.com/google/skywater-pdk) is used to provide components for synthesis.

**OBS**:  The implementation proposed here uses an intra-round sub-pipelined version of the *keccak_round* component from the [Keccak Team's high-speed core](https://keccak.team/hardware.html).