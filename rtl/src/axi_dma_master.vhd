-- Copyright 2025 Abbas Haghi <abbas.haghi@bsc.es>
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
--     http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.numeric_std.all;
use work.AXI_PKG.all;

entity axi_dma_master is 
   port (
      
      M_AXI_ACLK              : in     std_logic;
      M_AXI_ARESETN           : in     std_logic;
      
      -- AXI Write Signals --------------------------------------------------------------     
      i_num_of_burst_wr       : in     integer;  
      i_axi_write_start       : in     std_logic;                      
      o_axi_write_idle        : out    std_logic;                     
      o_axi_write_done        : out    std_logic;  
      i_dst_addr              : in     std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      i_fifo_data_empty       : in     std_logic;
      i_fifo_data_out         : in     std_logic_vector(AXI_M_DATA_WIDTH -1  downto 0);      
      o_fifo_data_rd_rq       : out    std_logic; 
      i_alignment_finished    : in     std_logic;
      o_state_is_idle_wr      : out    std_logic;
      o_CPU_not_ready         : buffer std_logic_vector(63 downto 0);
      o_data_cntr             : out    std_logic_vector(63 downto 0);
                            
      M_AXI_AWID              : out    std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      M_AXI_AWADDR            : out    std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      M_AXI_AWLEN             : out    std_logic_vector(7 downto 0);
      M_AXI_AWSIZE            : out    std_logic_vector(2 downto 0);
      M_AXI_AWBURST           : out    std_logic_vector(1 downto 0);
      M_AXI_AWLOCK            : out    std_logic_vector(1 downto 0);
      M_AXI_AWCACHE           : out    std_logic_vector(3 downto 0);
      M_AXI_AWPROT            : out    std_logic_vector(2 downto 0);
      M_AXI_AWQOS             : out    std_logic_vector(3 downto 0);
      M_AXI_AWUSER            : out    std_logic_vector(AXI_M_AWUSER_WIDTH-1 downto 0);
      M_AXI_AWVALID           : out    std_logic;
      M_AXI_AWREADY           : in     std_logic;
      M_AXI_WDATA             : out    std_logic_vector(AXI_M_DATA_WIDTH-1 downto 0);
      M_AXI_WSTRB             : out    std_logic_vector(AXI_M_DATA_WIDTH/8-1 downto 0);
      M_AXI_WLAST             : out    std_logic;
      M_AXI_WUSER             : out    std_logic_vector(AXI_M_WUSER_WIDTH-1 downto 0);
      M_AXI_WVALID            : out    std_logic;
      M_AXI_WREADY            : in     std_logic;
      M_AXI_BID               : in     std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      M_AXI_BRESP             : in     std_logic_vector(1 downto 0);
      M_AXI_BUSER             : in     std_logic_vector(AXI_M_BUSER_WIDTH-1 downto 0);
      M_AXI_BVALID            : in     std_logic;
      M_AXI_BREADY            : out    std_logic;
      
      -- AXI Read Signals ---------------------------------------------------------------           
      i_num_of_burst_rd       : in     integer;  
      i_axi_read_start        : in     std_logic;                      
      o_axi_read_idle         : out    std_logic;                     
      o_axi_read_done         : out    std_logic;                     
      i_src_addr              : in     std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      i_data_size             : in     std_logic_vector(63 downto 0);         
      o_fifo_data_in          : out    std_logic_vector(AXI_M_DATA_WIDTH-1  downto 0);      
      o_fifo_wr_rq            : out    std_logic; 
      i_fifo_wr_full          : in     std_logic; 
      o_state_is_idle_rd      : out    std_logic;
               
      M_AXI_ARUSER            : out    std_logic_vector(AXI_M_ARUSER_WIDTH-1 downto 0);
      M_AXI_ARID              : out    std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      M_AXI_ARADDR            : out    std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      M_AXI_ARLEN             : out    std_logic_vector(7 downto 0);
      M_AXI_ARSIZE            : out    std_logic_vector(2 downto 0);
      M_AXI_ARBURST           : out    std_logic_vector(1 downto 0);
      M_AXI_ARLOCK            : out    std_logic_vector(1 downto 0);
      M_AXI_ARCACHE           : out    std_logic_vector(3 downto 0);
      M_AXI_ARPROT            : out    std_logic_vector(2 downto 0);
      M_AXI_ARQOS             : out    std_logic_vector(3 downto 0);
      M_AXI_ARVALID           : out    std_logic;
      M_AXI_ARREADY           : in     std_logic;
      M_AXI_RID               : in     std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      M_AXI_RDATA             : in     std_logic_vector(AXI_M_DATA_WIDTH-1 downto 0);
      M_AXI_RRESP             : in     std_logic_vector(1 downto 0);
      M_AXI_RLAST             : in     std_logic;
      M_AXI_RUSER             : in     std_logic_vector(AXI_M_RUSER_WIDTH-1 downto 0);
      M_AXI_RVALID            : in     std_logic;
      M_AXI_RREADY            : out    std_logic
   );
end axi_dma_master;

architecture axi_dma_master of axi_dma_master is

begin
   
   u_axi_master_wr: entity work.axi_master_wr
   port map (
      i_num_of_burst_wr     =>  i_num_of_burst_wr   ,
      i_axi_write_start     =>  i_axi_write_start   ,         
      o_axi_write_idle      =>  o_axi_write_idle    ,   
      o_axi_write_done      =>  o_axi_write_done    , 
      i_dst_addr            =>  i_dst_addr          , 
      i_fifo_data_empty     =>  i_fifo_data_empty   , 
      i_fifo_data_out       =>  i_fifo_data_out     ,    
      o_fifo_data_rd_rq     =>  o_fifo_data_rd_rq   ,
      i_alignment_finished  =>  i_alignment_finished   ,
      o_state_is_idle       =>  o_state_is_idle_wr  ,
      o_CPU_not_ready       =>  o_CPU_not_ready     ,
      o_data_cntr           =>  o_data_cntr         ,                                              
      M_AXI_ACLK            =>  M_AXI_ACLK          ,     
      M_AXI_ARESETN         =>  M_AXI_ARESETN       ,   
      M_AXI_AWID            =>  M_AXI_AWID          ,    
      M_AXI_AWADDR          =>  M_AXI_AWADDR        ,   
      M_AXI_AWLEN           =>  M_AXI_AWLEN         ,   
      M_AXI_AWSIZE          =>  M_AXI_AWSIZE        ,      
      M_AXI_AWBURST         =>  M_AXI_AWBURST       ,      
      M_AXI_AWLOCK          =>  M_AXI_AWLOCK        ,    
      M_AXI_AWCACHE         =>  M_AXI_AWCACHE       ,      
      M_AXI_AWPROT          =>  M_AXI_AWPROT        ,   
      M_AXI_AWQOS           =>  M_AXI_AWQOS         , 
      M_AXI_AWUSER          =>  M_AXI_AWUSER        , 
      M_AXI_AWVALID         =>  M_AXI_AWVALID       ,   
      M_AXI_AWREADY         =>  M_AXI_AWREADY       ,    
      M_AXI_WDATA           =>  M_AXI_WDATA         ,    
      M_AXI_WSTRB           =>  M_AXI_WSTRB         , 
      M_AXI_WLAST           =>  M_AXI_WLAST         ,   
      M_AXI_WUSER           =>  M_AXI_WUSER         , 
      M_AXI_WVALID          =>  M_AXI_WVALID        ,   
      M_AXI_WREADY          =>  M_AXI_WREADY        ,   
      M_AXI_BID             =>  M_AXI_BID           ,   
      M_AXI_BRESP           =>  M_AXI_BRESP         , 
      M_AXI_BUSER           =>  M_AXI_BUSER         , 
      M_AXI_BVALID          =>  M_AXI_BVALID        , 
      M_AXI_BREADY          =>  M_AXI_BREADY          
   ); 

   u_axi_master_rd: entity work.axi_master_rd
   port map (
      i_num_of_burst_rd     =>  i_num_of_burst_rd   ,      
      i_axi_read_start      =>  i_axi_read_start    ,      
      o_axi_read_idle       =>  o_axi_read_idle     ,      
      o_axi_read_done       =>  o_axi_read_done     ,      
      i_src_addr            =>  i_src_addr          ,      
      i_data_size           =>  i_data_size         ,      
      o_fifo_data_in        =>  o_fifo_data_in      ,      
      o_fifo_wr_rq          =>  o_fifo_wr_rq        ,      
      i_fifo_wr_full        =>  i_fifo_wr_full      ,      
      o_state_is_idle       =>  o_state_is_idle_rd  ,      
      M_AXI_ACLK            =>  M_AXI_ACLK          ,      
      M_AXI_ARESETN         =>  M_AXI_ARESETN       ,      
      M_AXI_ARUSER          =>  M_AXI_ARUSER        ,      
      M_AXI_ARID            =>  M_AXI_ARID          ,      
      M_AXI_ARADDR          =>  M_AXI_ARADDR        ,      
      M_AXI_ARLEN           =>  M_AXI_ARLEN         ,      
      M_AXI_ARSIZE          =>  M_AXI_ARSIZE        ,      
      M_AXI_ARBURST         =>  M_AXI_ARBURST       ,      
      M_AXI_ARLOCK          =>  M_AXI_ARLOCK        ,      
      M_AXI_ARCACHE         =>  M_AXI_ARCACHE       ,      
      M_AXI_ARPROT          =>  M_AXI_ARPROT        ,      
      M_AXI_ARQOS           =>  M_AXI_ARQOS         ,      
      M_AXI_ARVALID         =>  M_AXI_ARVALID       ,      
      M_AXI_ARREADY         =>  M_AXI_ARREADY       ,      
      M_AXI_RID             =>  M_AXI_RID           ,      
      M_AXI_RDATA           =>  M_AXI_RDATA         ,      
      M_AXI_RRESP           =>  M_AXI_RRESP         ,      
      M_AXI_RLAST           =>  M_AXI_RLAST         ,      
      M_AXI_RUSER           =>  M_AXI_RUSER         ,      
      M_AXI_RVALID          =>  M_AXI_RVALID        ,      
      M_AXI_RREADY          =>  M_AXI_RREADY             
   ); 
   

end axi_dma_master;
