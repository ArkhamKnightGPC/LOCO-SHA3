# LOCO-SHA3: a LOosely-COupled data-stream coprocessor for SHA-3 hash and extendable-output functions

This repository contains the VHDL code for **LOCO-SHA3**, a dedicated digital hardware architecture for [SHA-3 hash and extendable-output functions](https://csrc.nist.gov/pubs/fips/202/final) designed to be used as a loosely-coupled hardware accelerator.

A variant of the **LOCO-SHA3** coprocessor, called **LOCO-SHAKE**, is also provided and implements only the SHA-3 extendable-output functions SHAKE128 and SHAKE256, which are sufficent to accelerate PQC schemes such as the [CROSS](https://cross-crypto.com/) and [SPHINCS+](https://sphincs.org/) digital signature schemes.

Verification for **LOCO-SHA3** uses randomized tests with the [cocotb Python package](https://www.cocotb.org/) comparing the RTL generated output against output from [a C reference implementation](https://github.com/CROSS-signature/CROSS-implementation/tree/main). For more details, please check the *cocotb_verif/* folder.

## LOCO-SHA3 datapath

![](LOCO_SHA3_datapath.png)

Scripts for early ASIC synthesis metrics are provided using the [Yosys synthesis tool](https://yosyshq.net/yosys/) and the [OpenSTA static timing analyser](https://github.com/The-OpenROAD-Project/OpenSTA). A standard-cell library .lib file from the open-source [Google/SkyWater Open Source PDK](https://github.com/google/skywater-pdk) is used to provide components for synthesis.

## About the 8-bit stream interface width

In this project, a 32-bit stream interface width was initially considered for integration on a 32-bit RISC-V system. To maximize data throughput on a 32-bit system bus, the 32-bit stream interface is the way to go. The problem that motivated the switch to 8-bits was how to apply padding on the 32-bit version. The applications targeted for acceleration used the *uint8_t* data type for the input message and message lengths in general were not multiples of 4. So to use a SHA-3 coprocessor with a 32-bit I/O interface, casting from *uint8_t* to *uint32_t* was necessary at both the absorbing and squeezing phases of the sponge function and padding had to be handled entirely in software.

Because the initial design goal was to offload as much as possible to hardware and keep the driver code as lean as possible, we opted to move to 8-bit interfaces. The decoupled three stage structure of **LOCO-SHA3** with intensive use of VHDL generics for word size dependant parameters means that to support a different I/O data stream width it is necessary to (1) modify the values assigned to VHDL generics at component instantiations, (2) adjust sub-pipelining to balance the throughputs of each stage and (3) adjust the size of the decoupling buffers. Once worked out on paper, these adjustments are quick to make on code. That being said, **for compatibility with software implementations where input and output vectors are 8-bit *uint8_t* elements, the 8-bit word size was preferred**.

**OBS**:  The implementation proposed here implements an intra-round sub-pipelined version of the *keccak_round* component from the [Keccak Team's high-speed core](https://keccak.team/hardware.html).