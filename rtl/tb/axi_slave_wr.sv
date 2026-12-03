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


module axi_slave_wr
    import axi_slave_pkg::*;
#(
    parameter ON_FLY_WR_NUM = 4
)
(
    // AXI Write Signals
    input  wire                         S_AXI_ACLK      ,
    input  wire                         S_AXI_ARESETN   ,

    // Main write addr signals ----------------------
    output reg                          S_AXI_AWREADY   ,
    input  wire [AXI_ADDR_WIDTH-1:0]    S_AXI_AWADDR    ,
    input  wire                         S_AXI_AWVALID   ,
    input  wire [AXI_LEN_WIDTH-1:0]     S_AXI_AWLEN     ,
    input  wire [AXI_SIZE_WIDTH-1:0]    S_AXI_AWSIZE    ,
    // ----------------------------------------------

    input  wire  [AXI_ID_WIDTH-1:0]     S_AXI_AWID      ,
    input  wire  [AXI_BURST_WIDTH-1:0]  S_AXI_AWBURST   ,
    input  wire                         S_AXI_AWLOCK    ,
    input  wire  [AXI_CACHE_WIDTH-1:0]  S_AXI_AWCACHE   ,
    input  wire  [AXI_PROT_WIDTH-1:0]   S_AXI_AWPROT    ,
    input  wire  [AXI_QOS_WIDTH-1:0]    S_AXI_AWQOS     ,
    input  wire  [AXI_USER_WIDTH-1:0]   S_AXI_AWUSER    ,

    // Main write data signals ----------------------
    output wire                         S_AXI_WREADY    ,
    input  wire                         S_AXI_WVALID    ,
    input  wire  [AXI_DATA_WIDTH-1:0]   S_AXI_WDATA     ,
    input  wire  [AXI_WSTRB_WIDTH-1:0]  S_AXI_WSTRB     ,
    input  wire                         S_AXI_WLAST     ,

    output reg                          S_AXI_BVALID    ,
    input  wire                         S_AXI_BREADY    ,
    // ----------------------------------------------

    input  wire  [AXI_USER_WIDTH-1:0]   S_AXI_WUSER     ,
    output reg   [AXI_ID_WIDTH-1:0]     S_AXI_BID       ,
    output wire  [AXI_RESP_WIDTH-1:0]   S_AXI_BRESP     ,
    output wire  [AXI_USER_WIDTH-1:0]   S_AXI_BUSER     
);

integer fd;

initial begin
   fd = $fopen("../rtl/tb/txt_files/backtrace_data.txt", "w");
   if (fd == 0) begin
      $display("ERROR: Failed to open file.");
      $finish;
   end   
end
   
assign S_AXI_WREADY  = 1;
assign S_AXI_AWREADY = 1;
assign S_AXI_BVALID  = 1;

always_ff @(posedge S_AXI_ACLK) begin
   if (S_AXI_WVALID) begin
      $fdisplay(fd,"%0256x", S_AXI_WDATA);
      $fflush(fd);
   end
end


endmodule


