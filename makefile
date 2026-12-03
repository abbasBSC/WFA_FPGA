# Variables
VIVADO      = vivado
PROJ_TCL    = scripts/create_vivado_prj.tcl
SIM_TCL     = scripts/run_vivado_sim.tcl
LOG_DIR     = vivado
C_DIR       = c
SCRIPTS_DIR = scripts
PY_SCRIPT   = data_parser.py    
EXECUTABLE  = backtrace      

.PHONY: project sim sim-gui c py build run

# Default target
all: build run

# Create project
project:
	mkdir -p $(LOG_DIR)
	cd $(LOG_DIR) && $(VIVADO) -mode batch -source ../$(PROJ_TCL)

# Run simulation
sim:
	mkdir -p $(LOG_DIR)
	cd $(LOG_DIR) && $(VIVADO) -mode batch -source ../$(SIM_TCL)

# Run simulation with GUI
sim-gui:
	mkdir -p $(LOG_DIR)
	cd $(LOG_DIR) && $(VIVADO) -mode gui -source ../$(SIM_TCL)

# run python code
py:
	cd $(SCRIPTS_DIR) && python3 $(PY_SCRIPT)
   
# Compile C code in c/ folder
c: py
	$(MAKE) -C $(C_DIR)

# Build = project + C compile
build: project c

# Run = simulation + execute compiled program
run: sim
	cd $(C_DIR) && ./$(EXECUTABLE)

# Clean all generated files
clean:
	rm -rf $(LOG_DIR)
	$(MAKE) -C $(C_DIR) clean

