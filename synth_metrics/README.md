# Synthesis Metrics
## Area report and static timing analysis

The script provided in this folder requires the [Yosys synthesis tool](https://yosyshq.net/yosys/) and the [OpenSTA timing analyser](https://github.com/The-OpenROAD-Project/OpenSTA). A standard-cell library .lib file from the open-source [Google/SkyWater Open Source PDK](https://github.com/google/skywater-pdk) is used to provide components for synthesis. To setup your environment, run
```
./setupEnv.sh
```

Before running the analysis tools, we use GHDL to generate a Verilog synthesis netlist from our VHDL source code. To do this, run
```
./generate_verilog_netlist.sh
```

Finally, we can collect synthesis metrics from the Verilog netlist. To do this, run
```
./get_synth_metrics.sh
```

**OBS:** We purposefuly avoid the use of Yosys *opt* commands in order to keep wire names in the final netlist as close as possible to the original HDL code.
