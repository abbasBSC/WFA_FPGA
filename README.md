# WFA FPGA Accelerator for Long DNA Sequences

This work implements an FPGA accelerator of the software version of [WFA](https://github.com/smarco/WFA-paper).  
This design is tailored to efficiently align pairs of sequences ≥ 5kbases. However, it can align shorter ones.

For more details about the system architecture, capabilities and limitations please refer to our [paper](https://www.sciencedirect.com/science/article/abs/pii/S0167739X2300256X).

## Simulation
Currently we only support vivado simulator (xsim).
1. Put your desired pairs of sequences in the `input_sequences` folder using the format provided in the example dataset.  
   You can generate your desired dataset using the tool provided [here](https://github.com/smarco/WFA-paper#42-generate-dataset-tool-command-line-and-options).
2. Set configuration in `config.txt`.
3. Export your vivado path.
4. For the first time:  
   ```
   make build
   ```
5. To start simulation:  
   ```
   make run
   ```
6. If you change the `config.txt`: 
   ```
   make c
   make run
   ```

## Licensing
Licensed under the Apache License, Version 2.0. See the [LICENSE](LICENSE) file for details.
