/*
* Copyright 2025 Abbas Haghi <abbas.haghi@bsc.es>
*
* Licensed under the Apache License, Version 2.0 (the "License");
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an "AS IS" BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/

package axi_slave_pkg;

// ==== AXI Parameters =================================================    
localparam AXI_DATA_WIDTH        = 1024;
localparam LOG2_BYTE_WIDTH       = $clog2 (AXI_DATA_WIDTH/8);    
localparam AXI_ADDR_WIDTH        = 64;
localparam AXI_ID_WIDTH          = 5;
localparam AXI_PROT_WIDTH        = 3;
localparam AXI_QOS_WIDTH         = 4;
localparam AXI_LEN_WIDTH         = 8;
localparam AXI_CACHE_WIDTH       = 4;
localparam AXI_BURST_WIDTH       = 2;
localparam AXI_SIZE_WIDTH        = 3;
localparam AXI_RESP_WIDTH        = 2;
localparam AXI_USER_WIDTH        = 1;
localparam AXI_WSTRB_WIDTH       = AXI_DATA_WIDTH/8;

endpackage
