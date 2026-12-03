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

module tb_top;

   // Clocks & Reset
   logic clk;
   logic rst_n;
   logic start;

   initial begin
      clk = 0;
      forever #5 clk = ~clk;
   end

   initial begin
      rst_n = 0;
      start = 0;
      #100 
      rst_n = 1;
      #20
      start = 1;
      #20
      start = 0;
      
   end

   // AXI-Lite signals between axi_lite_master and Action_TOP
   logic [31:0]   axi_lite_awaddr;
   logic          axi_lite_awvalid;
   logic          axi_lite_awready;
   logic [31:0]   axi_lite_wdata;
   logic  [3:0]   axi_lite_wstrb;
   logic          axi_lite_wvalid;
   logic          axi_lite_wready;
   logic  [1:0]   axi_lite_bresp;
   logic          axi_lite_bvalid;
   logic          axi_lite_bready;
   logic [31:0]   axi_lite_araddr;
   logic          axi_lite_arvalid;
   logic          axi_lite_arready;
   logic [31:0]   axi_lite_rdata;
   logic  [1:0]   axi_lite_rresp;
   logic          axi_lite_rvalid;
   logic          axi_lite_rready;

   // AXI full signals between Action_TOP and axi_slave
   logic [63:0]   axi_awaddr;
   logic [7:0]    axi_awlen;
   logic [2:0]    axi_awsize;
   logic [1:0]    axi_awburst;
   logic [1:0]    axi_awlock;
   logic [3:0]    axi_awcache;
   logic [2:0]    axi_awprot;
   logic [3:0]    axi_awregion;
   logic [3:0]    axi_awqos;
   logic          axi_awvalid;
   logic          axi_awready;
   logic [1023:0] axi_wdata;
   logic [127:0]  axi_wstrb;
   logic          axi_wlast;
   logic          axi_wvalid;
   logic          axi_wready;
   logic [1:0]    axi_bresp;
   logic          axi_bvalid;
   logic          axi_bready;
   logic [63:0]   axi_araddr;
   logic [7:0]    axi_arlen;
   logic [2:0]    axi_arsize;
   logic [1:0]    axi_arburst;
   logic [1:0]    axi_arlock;
   logic [3:0]    axi_arcache;
   logic [2:0]    axi_arprot;
   logic [3:0]    axi_arregion;
   logic [3:0]    axi_arqos;
   logic          axi_arvalid;
   logic          axi_arready;
   logic [1023:0] axi_rdata;
   logic [1:0]    axi_rresp;
   logic          axi_rlast;
   logic          axi_rvalid;
   logic          axi_rready;
   logic [1:0]    axi_arid;
   logic [1:0]    axi_awid;
   logic [1:0]    axi_bid;
   logic [1:0]    axi_rid;
   logic [0:0]    axi_aruser;
   logic [0:0]    axi_awuser;
   logic [0:0]    axi_buser;
   logic [0:0]    axi_ruser;
   logic [0:0]    axi_wuser;
   logic          s_job_done;
   logic [63:0]   s_data_size_dst;

   
   // Instantiate AXI Lite Master
   axi_lite_master u_axi_lite_master (
      .i_start          (start),
      .M_AXI_ACLK       (clk),
      .M_AXI_ARESETN    (rst_n),
      .M_AXI_AWADDR     (axi_lite_awaddr),
      .M_AXI_AWVALID    (axi_lite_awvalid),
      .M_AXI_AWREADY    (axi_lite_awready),
      .M_AXI_WDATA      (axi_lite_wdata),
      .M_AXI_WSTRB      (axi_lite_wstrb),
      .M_AXI_WVALID     (axi_lite_wvalid),
      .M_AXI_WREADY     (axi_lite_wready),
      .M_AXI_BRESP      (axi_lite_bresp),
      .M_AXI_BVALID     (axi_lite_bvalid),
      .M_AXI_BREADY     (axi_lite_bready),
      .M_AXI_ARADDR     (axi_lite_araddr),
      .M_AXI_ARVALID    (axi_lite_arvalid),
      .M_AXI_ARREADY    (axi_lite_arready),
      .M_AXI_RDATA      (axi_lite_rdata),
      .M_AXI_RRESP      (axi_lite_rresp),
      .M_AXI_RVALID     (axi_lite_rvalid),
      .M_AXI_RREADY     (axi_lite_rready),
      .o_done           (s_job_done),
      .o_data_size_dst  (s_data_size_dst)
   );

   
   // Instantiate AXI Slave (masterory Model)
   axi_slave u_axi_slave (
      .S_AXI_ACLK     (clk),
      .S_AXI_ARESETN  (rst_n),
      .S_AXI_AWADDR   (axi_awaddr),
      .S_AXI_AWVALID  (axi_awvalid),
      .S_AXI_AWREADY  (axi_awready),
      .S_AXI_WDATA    (axi_wdata),
      .S_AXI_WSTRB    (axi_wstrb),
      .S_AXI_WVALID   (axi_wvalid),
      .S_AXI_WREADY   (axi_wready),
      .S_AXI_BRESP    (axi_bresp),
      .S_AXI_BVALID   (axi_bvalid),
      .S_AXI_BREADY   (axi_bready),
      .S_AXI_ARADDR   (axi_araddr),
      .S_AXI_ARVALID  (axi_arvalid),
      .S_AXI_ARREADY  (axi_arready),
      .S_AXI_RDATA    (axi_rdata),
      .S_AXI_RRESP    (axi_rresp),
      .S_AXI_RVALID   (axi_rvalid),
      .S_AXI_RREADY   (axi_rready),
      .S_AXI_RLAST    (axi_rlast),
      .S_AXI_AWID     (axi_awid),
      .S_AXI_ARID     (axi_arid),
      .S_AXI_BID      (axi_bid),
      .S_AXI_RID      (axi_rid),
      .S_AXI_ARUSER   (axi_aruser),
      .S_AXI_AWUSER   (axi_awuser),
      .S_AXI_WUSER    (axi_wuser),
      .S_AXI_RUSER    (axi_ruser),
      .S_AXI_BUSER    (axi_buser),
      .S_AXI_ARLEN    (axi_arlen),
      .S_AXI_ARSIZE   (axi_arsize),
      .S_AXI_ARBURST  (axi_arburst),
      .S_AXI_ARLOCK   (axi_arlock),
      .S_AXI_ARCACHE  (axi_arcache),
      .S_AXI_ARPROT   (axi_arprot),
      .S_AXI_ARQOS    (axi_arqos),
      .S_AXI_AWLEN    (axi_awlen),
      .S_AXI_AWSIZE   (axi_awsize),
      .S_AXI_AWBURST  (axi_awburst),
      .S_AXI_AWLOCK   (axi_awlock),
      .S_AXI_AWCACHE  (axi_awcache),
      .S_AXI_AWPROT   (axi_awprot),
      .S_AXI_AWQOS    (axi_awqos),
      .S_AXI_WLAST    (axi_wlast)
   );

   // Instantiate Action_TOP
   wfa_wrapper u_wfa_wrapper(
      .i_clk                   (clk),
      .i_rst_n                 (rst_n),
      .axi_lite_awaddr         (axi_lite_awaddr),
      .axi_lite_awvalid        (axi_lite_awvalid),
      .axi_lite_awready        (axi_lite_awready),
      .axi_lite_wdata          (axi_lite_wdata),
      .axi_lite_wstrb          (axi_lite_wstrb),
      .axi_lite_wvalid         (axi_lite_wvalid),
      .axi_lite_wready         (axi_lite_wready),
      .axi_lite_bresp          (axi_lite_bresp),
      .axi_lite_bvalid         (axi_lite_bvalid),
      .axi_lite_bready         (axi_lite_bready),
      .axi_lite_araddr         (axi_lite_araddr),
      .axi_lite_arvalid        (axi_lite_arvalid),
      .axi_lite_arready        (axi_lite_arready),
      .axi_lite_rdata          (axi_lite_rdata),
      .axi_lite_rresp          (axi_lite_rresp),
      .axi_lite_rvalid         (axi_lite_rvalid),
      .axi_lite_rready         (axi_lite_rready),
      .axi_master_awaddr       (axi_awaddr),
      .axi_master_awlen        (axi_awlen),
      .axi_master_awsize       (axi_awsize),
      .axi_master_awburst      (axi_awburst),
      .axi_master_awlock       (axi_awlock),
      .axi_master_awcache      (axi_awcache),
      .axi_master_awprot       (axi_awprot),
      .axi_master_awregion     (axi_awregion),
      .axi_master_awqos        (axi_awqos),
      .axi_master_awvalid      (axi_awvalid),
      .axi_master_awready      (axi_awready),
      .axi_master_wdata        (axi_wdata),
      .axi_master_wstrb        (axi_wstrb),
      .axi_master_wlast        (axi_wlast),
      .axi_master_wvalid       (axi_wvalid),
      .axi_master_wready       (axi_wready),
      .axi_master_bresp        (axi_bresp),
      .axi_master_bvalid       (axi_bvalid),
      .axi_master_bready       (axi_bready),
      .axi_master_araddr       (axi_araddr),
      .axi_master_arlen        (axi_arlen),
      .axi_master_arsize       (axi_arsize),
      .axi_master_arburst      (axi_arburst),
      .axi_master_arlock       (axi_arlock),
      .axi_master_arcache      (axi_arcache),
      .axi_master_arprot       (axi_arprot),
      .axi_master_arregion     (axi_arregion),
      .axi_master_arqos        (axi_arqos),
      .axi_master_arvalid      (axi_arvalid),
      .axi_master_arready      (axi_arready),
      .axi_master_rdata        (axi_rdata),
      .axi_master_rresp        (axi_rresp),
      .axi_master_rlast        (axi_rlast),
      .axi_master_rvalid       (axi_rvalid),
      .axi_master_rready       (axi_rready),
      .axi_master_arid         (axi_arid),
      .axi_master_aruser       (axi_aruser),
      .axi_master_awid         (axi_awid),
      .axi_master_awuser       (axi_awuser),
      .axi_master_bid          (axi_bid),
      .axi_master_buser        (axi_buser),
      .axi_master_rid          (axi_rid),
      .axi_master_ruser        (axi_ruser),
      .axi_master_wuser        (axi_wuser)
   );

endmodule
