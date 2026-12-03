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
# vivado -mode batch -source create_project.tcl

# Project name and directories
set project_name wfa_project
set project_dir   vivado_project
set rtl_dir       ../rtl/src
set tb_dir        ../rtl/tb

# Create project
create_project $project_name $project_dir -part xcvu37p-fsvh2892-1-e -force

# Add design sources
add_files -fileset sources_1 [glob -nocomplain "$rtl_dir/*.vhd"]
add_files -fileset sources_1 [glob -nocomplain "$rtl_dir/MEMs/*.vhd"]

# Add testbench sources
add_files -fileset sim_1 [glob -nocomplain "$tb_dir/*.sv"]
add_files -fileset sim_1 [glob -nocomplain "$tb_dir/txt_files/*.txt"]

# Set the top module for simulation
set_property top tb_top [get_filesets sim_1]

# Update compile order
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Vivado project '$project_name' created in $project_dir"
