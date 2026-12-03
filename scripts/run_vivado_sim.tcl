# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# Copyright 2025 Abbas Haghi <abbas.haghi@bsc.es>


# Usage in terminal:
# vivado -mode batch -source run_simulation.tcl

# Open project
open_project ./vivado_project/wfa_project.xpr

# Lunch simulation
launch_simulation -simset sim_1 -mode behavioral

# Run and quit
run all; quit
