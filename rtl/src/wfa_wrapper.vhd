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
use work.WFA_PKG.all;
use work.AXI_PKG.all;

entity wfa_wrapper is
   port (
      i_clk                      : in std_logic;
      i_rst_n                    : in std_logic;
              
      -- Axi Lite Slave
      axi_lite_awaddr            : in std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
      axi_lite_awvalid           : in std_logic;
      axi_lite_awready           : out std_logic;
      axi_lite_wdata             : in std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
      axi_lite_wstrb             : in std_logic_vector((AXI_LITE_S_DATA_WIDTH/8)-1 downto 0);
      axi_lite_wvalid            : in std_logic;
      axi_lite_wready            : out std_logic;
      axi_lite_bresp             : out std_logic_vector(1 downto 0);
      axi_lite_bvalid            : out std_logic;
      axi_lite_bready            : in std_logic;
      axi_lite_araddr            : in std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
      axi_lite_arvalid           : in std_logic;
      axi_lite_arready           : out std_logic;
      axi_lite_rdata             : out std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
      axi_lite_rresp             : out std_logic_vector(1 downto 0);
      axi_lite_rvalid            : out std_logic;
      axi_lite_rready            : in std_logic;

      -- Axi Master
      axi_master_awaddr          : out std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      axi_master_awlen           : out std_logic_vector(7 downto 0);
      axi_master_awsize          : out std_logic_vector(2 downto 0);
      axi_master_awburst         : out std_logic_vector(1 downto 0);
      axi_master_awlock          : out std_logic_vector(1 downto 0);
      axi_master_awcache         : out std_logic_vector(3 downto 0);
      axi_master_awprot          : out std_logic_vector(2 downto 0);
      axi_master_awregion        : out std_logic_vector(3 downto 0);
      axi_master_awqos           : out std_logic_vector(3 downto 0);
      axi_master_awvalid         : out std_logic;
      axi_master_awready         : in std_logic;
      axi_master_wdata           : out std_logic_vector(AXI_M_DATA_WIDTH-1 downto 0);
      axi_master_wstrb           : out std_logic_vector(AXI_M_DATA_WIDTH/8-1 downto 0);
      axi_master_wlast           : out std_logic;
      axi_master_wvalid          : out std_logic;
      axi_master_wready          : in std_logic;
      axi_master_bresp           : in std_logic_vector(1 downto 0);
      axi_master_bvalid          : in std_logic;
      axi_master_bready          : out std_logic;
      axi_master_araddr          : out std_logic_vector(AXI_M_ADDR_WIDTH-1 downto 0);
      axi_master_arlen           : out std_logic_vector(7 downto 0);
      axi_master_arsize          : out std_logic_vector(2 downto 0);
      axi_master_arburst         : out std_logic_vector(1 downto 0);
      axi_master_arlock          : out std_logic_vector(1 downto 0);
      axi_master_arcache         : out std_logic_vector(3 downto 0);
      axi_master_arprot          : out std_logic_vector(2 downto 0);
      axi_master_arregion        : out std_logic_vector(3 downto 0);
      axi_master_arqos           : out std_logic_vector(3 downto 0);
      axi_master_arvalid         : out std_logic;
      axi_master_arready         : in std_logic;
      axi_master_rdata           : in std_logic_vector(AXI_M_DATA_WIDTH-1 downto 0);
      axi_master_rresp           : in std_logic_vector(1 downto 0);
      axi_master_rlast           : in std_logic;
      axi_master_rvalid          : in std_logic;
      axi_master_rready          : out std_logic;
      axi_master_arid            : out std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      axi_master_aruser          : out std_logic_vector(AXI_M_ARUSER_WIDTH-1 downto 0);
      axi_master_awid            : out std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      axi_master_awuser          : out std_logic_vector(AXI_M_AWUSER_WIDTH-1 downto 0);
      axi_master_bid             : in std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      axi_master_buser           : in std_logic_vector(AXI_M_BUSER_WIDTH-1 downto 0);
      axi_master_rid             : in std_logic_vector(AXI_M_ID_WIDTH-1 downto 0);
      axi_master_ruser           : in std_logic_vector(AXI_M_RUSER_WIDTH-1 downto 0);
      axi_master_wuser           : out std_logic_vector(AXI_M_WUSER_WIDTH-1 downto 0)
);
end wfa_wrapper;

architecture wfa_wrapper of wfa_wrapper is

   
   type s_aligner_stateS is(st_aligner_idle,
                         st_aligner_read_start,
                         st_aligner_Wait_Done,
								 st_aligner_Almost_Done
                         );                     
                                 

   signal s_aligner_state                 : s_aligner_stateS;

   signal s_dma_axi_write_start        : std_logic;
   signal s_dma_axi_write_idle         : std_logic; 
   signal s_dma_axi_write_done         : std_logic; 
   signal s_dma_axi_read_idle          : std_logic; 
   signal s_dma_axi_read_done          : std_logic; 
   signal s_dma_axi_read_start         : std_logic; 
   
   signal s_src_addr                   : std_logic_vector(63 downto 0);
   signal s_dst_addr                   : std_logic_vector(63 downto 0);
   signal s_src_addr_h                 : std_logic_vector(31 downto 0);
   signal s_src_addr_l                 : std_logic_vector(31 downto 0);
   signal s_dst_addr_h                 : std_logic_vector(31 downto 0);
   signal s_dst_addr_l                 : std_logic_vector(31 downto 0);

   signal s_src_data_size_h            : std_logic_vector(31 downto 0); 
   signal s_src_data_size_l            : std_logic_vector(31 downto 0); 
   signal s_dst_data_size_h            : std_logic_vector(31 downto 0); 
   signal s_dst_data_size_l            : std_logic_vector(31 downto 0);

   signal s_wr_data_size               : std_logic_vector(63 downto 0);
   signal s_rd_data_size               : std_logic_vector(63 downto 0);
   signal s_dst_size_KG                : std_logic_vector(63 downto 0);
   signal s_dst_size_HI                : std_logic_vector(63 downto 0);
   signal s_dst_size                   : std_logic_vector(63 downto 0);
   signal s_dst_size_sent              : std_logic_vector(63 downto 0);
   signal s_dst_size_act               : std_logic_vector(63 downto 0);
   signal s_CPU_not_ready              : std_logic_vector(63 downto 0);

   signal s_rd_burst_num               : std_logic_vector(31 downto 0);
   signal s_wr_burst_num               : std_logic_vector(31 downto 0);
   
   signal s_max_seq_len              : std_logic_vector(31 downto 0);
   signal s_operation                  : std_logic_vector( 2 downto 0);
   
   signal s_input_fifo_Din             : std_logic_vector(1023 downto 0);   
   signal s_input_fifo_Dout            : std_logic_vector(1023 downto 0);           
   signal s_output_fifo_Din            : std_logic_vector(1023 downto 0);     
   signal s_output_fifo_Dout           : std_logic_vector(1023 downto 0);   
   signal s_output_fifo_Data_cnt       : std_logic_vector(9 downto 0);   
   signal s_input_fifo_wr_rq           : std_logic;  
   signal s_input_fifo_rd_rq           : std_logic;   
   signal s_input_fifo_wr_full         : std_logic;  
   signal s_input_fifo_rd_empty        : std_logic;  
   signal s_output_fifo_wr_rq          : std_logic;    
   signal s_output_fifo_rd_rq          : std_logic;  
   signal s_output_fifo_wr_full        : std_logic;  
   signal s_output_fifo_rd_empty       : std_logic;  
   signal s_end_of_reads               : std_logic;  
   signal s_start_alignment            : std_logic;   
   signal s_alignment_finished         : std_logic;  
   signal s_input_data_finished        : std_logic;   
   signal s_fifo_rst                   : std_logic;   
 
   signal s_state_is_idle_axi_wr       : std_logic; 
   signal s_state_is_idle_axi_rd       : std_logic; 
   signal s_status                     : std_logic_vector(15 downto 0); 

   signal app_start                    : std_logic;
   signal app_done                     : std_logic;
   signal app_ready                    : std_logic;
   signal app_idle                     : std_logic;   
   signal int_enable                   : std_logic;
   signal s_axi_ctrl_rst_n             : std_logic;
   signal s_rst_n                      : std_logic;
   signal s_cntr_done                  : integer;

   signal s_text_seq                   : Array_Mers_k;   
   signal s_patrn_seq                  : Array_Mers_k;        
   signal s_patrn_len                  : std_logic_vector((8*4)-1 downto 0);               
   signal s_text_len                   : std_logic_vector((8*4)-1 downto 0);                                                  
   signal s_data_ID_in                 : std_logic_vector((8*8)-1 downto 0);                                         
   signal s_start_cmp                  : Array_1bit;                                      
   signal s_distance                   : Array_distance;                                 
   signal s_k_max                      : Array_distance;                                 
   signal s_m_wavefront_ext            : Array_Offset;                                 
   signal s_cmp_busy                   : Array_1bit;                                                                
   signal s_data_ID_out                : Array_ID;                                     
   signal s_comp_valid                 : Array_1bit;                               
   signal s_data_read                  : Array_1bit;                               
         
   signal s_idle_aligner               : std_logic;
   signal s_wr_en_Seq1                 : std_logic;
   signal s_wr_en_Seq2                 : std_logic;
   signal s_wr_addr                    : std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
   signal s_wr_Data                    : std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   signal s_seq_type                   : std_logic_vector( 1 downto 0);
   signal s_data_valid                 : std_logic;
   signal s_data                       : std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   signal s_complete                   : Array_4bit;  

   signal s_BT_Data_valid			      : Array_1bit;            
   signal s_BT_Data					      : Array_BT_data;            
   signal s_blocked_time               : Array_64bit;   
   signal s_cntr_align                 : Array_32bit;   
   signal s_align_finish               : Array_1bit;  
   signal s_has_N_or_large1            : std_logic;            
   signal s_has_N_or_large2            : std_logic;  
   signal s_max_ptrn_len               : std_logic_vector(31 downto 0);
   signal s_max_text_len               : std_logic_vector(31 downto 0);

begin


   s_rst_n  <= s_axi_ctrl_rst_n and i_rst_n; 
          

   u_axi_lite_slave: entity work.axi_lite_slave
   port map (
      o_int_enable            => int_enable,
      i_WFA_type              => x"0000_A000",  -- WFA type
      i_WFA_ver               => x"0000_0001",  -- WFA version

      o_app_start             => app_start,
      i_app_done              => app_done,
      i_app_ready             => app_idle,           
      i_app_idle              => app_idle,
      o_axi_ctrl_rst_n        => s_axi_ctrl_rst_n,
      i_status                => (others => '0'), 

      o_src_addr_h            => s_src_addr_h,
      o_src_addr_l            => s_src_addr_l,
      o_src_data_size_h       => s_src_data_size_h,
      o_src_data_size_l       => s_src_data_size_l,
      o_dst_addr_h            => s_dst_addr_h,
      o_dst_addr_l            => s_dst_addr_l,
      i_dst_data_size_h       => s_dst_size_sent(31 downto 0),
      i_dst_data_size_l       => s_dst_size_act(31 downto 0),
      o_rd_burst_num          => s_rd_burst_num,    
      o_wr_burst_num          => s_wr_burst_num,    
      o_max_seq_len           => s_max_seq_len,   
      
      S_AXI_ACLK              => i_clk,
      S_AXI_ARESETN           => i_rst_n,
      S_AXI_AWADDR            => axi_lite_awaddr,
      S_AXI_AWVALID           => axi_lite_awvalid,
      S_AXI_AWREADY           => axi_lite_awready,
      S_AXI_WDATA             => axi_lite_wdata,
      S_AXI_WSTRB             => axi_lite_wstrb,
      S_AXI_WVALID            => axi_lite_wvalid,
      S_AXI_WREADY            => axi_lite_wready,
      S_AXI_BRESP             => axi_lite_bresp,
      S_AXI_BVALID            => axi_lite_bvalid,
      S_AXI_BREADY            => axi_lite_bready,
      S_AXI_ARADDR            => axi_lite_araddr,
      S_AXI_ARVALID           => axi_lite_arvalid,
      S_AXI_ARREADY           => axi_lite_arready,
      S_AXI_RDATA             => axi_lite_rdata,
      S_AXI_RRESP             => axi_lite_rresp,
      S_AXI_RVALID            => axi_lite_rvalid,
      S_AXI_RREADY            => axi_lite_rready
   );


   u_axi_dma_master: entity work.axi_dma_master
   port map (
      
      M_AXI_ACLK              => i_clk,
      M_AXI_ARESETN           => s_rst_n,
   
      -- Write ----------------------------------------------------------------------------
      i_num_of_burst_wr       => to_integer(unsigned(s_wr_burst_num)),
      i_axi_write_start       => s_dma_axi_write_start, 
      o_axi_write_idle        => s_dma_axi_write_idle, 
      o_axi_write_done        => s_dma_axi_write_done, 
      i_dst_addr              => s_dst_addr, 
      i_fifo_data_out         => s_output_fifo_Dout, 
      i_fifo_data_empty       => s_output_fifo_rd_empty,
      o_fifo_data_rd_rq       => s_output_fifo_rd_rq,
      i_alignment_finished    => s_alignment_finished,
      o_state_is_idle_wr      => s_state_is_idle_axi_wr,
		o_data_cntr             => s_dst_size_sent,
		o_CPU_not_ready         => s_CPU_not_ready,
      M_AXI_AWID              => axi_master_awid,
      M_AXI_AWADDR            => axi_master_awaddr,
      M_AXI_AWLEN             => axi_master_awlen,
      M_AXI_AWSIZE            => axi_master_awsize,
      M_AXI_AWBURST           => axi_master_awburst,
      M_AXI_AWLOCK            => axi_master_awlock,
      M_AXI_AWCACHE           => axi_master_awcache,
      M_AXI_AWPROT            => axi_master_awprot,
      M_AXI_AWQOS             => axi_master_awqos,
      M_AXI_AWUSER            => axi_master_awuser,
      M_AXI_AWVALID           => axi_master_awvalid,
      M_AXI_AWREADY           => axi_master_awready,
      M_AXI_WDATA             => axi_master_wdata,
      M_AXI_WSTRB             => axi_master_wstrb,
      M_AXI_WLAST             => axi_master_wlast,
      M_AXI_WUSER             => axi_master_wuser,
      M_AXI_WVALID            => axi_master_wvalid,
      M_AXI_WREADY            => axi_master_wready,
      M_AXI_BID               => axi_master_bid,
      M_AXI_BRESP             => axi_master_bresp,
      M_AXI_BUSER             => axi_master_buser,
      M_AXI_BVALID            => axi_master_bvalid,
      M_AXI_BREADY            => axi_master_bready,
      
      -- Read ----------------------------------------------------------------------------
      i_num_of_burst_rd       => to_integer(unsigned(s_rd_burst_num)),
      i_axi_read_start        => s_dma_axi_read_start, 
      o_axi_read_idle         => s_dma_axi_read_idle, 
      o_axi_read_done         => s_dma_axi_read_done, 
      i_src_addr              => s_src_addr, 
      i_data_size             => s_rd_data_size, 
      o_fifo_data_in          => s_input_fifo_Din, 
      o_fifo_wr_rq            => s_input_fifo_wr_rq, 
      i_fifo_wr_full          => s_input_fifo_wr_full,
      o_state_is_idle_rd      => s_state_is_idle_axi_rd,
      M_AXI_ARID              => axi_master_arid,
      M_AXI_ARADDR            => axi_master_araddr,
      M_AXI_ARLEN             => axi_master_arlen,
      M_AXI_ARSIZE            => axi_master_arsize,
      M_AXI_ARBURST           => axi_master_arburst,
      M_AXI_ARLOCK            => axi_master_arlock,
      M_AXI_ARCACHE           => axi_master_arcache,
      M_AXI_ARPROT            => axi_master_arprot,
      M_AXI_ARQOS             => axi_master_arqos,
      M_AXI_ARUSER            => axi_master_aruser,
      M_AXI_ARVALID           => axi_master_arvalid,
      M_AXI_ARREADY           => axi_master_arready,
      M_AXI_RID               => axi_master_rid,
      M_AXI_RDATA             => axi_master_rdata,
      M_AXI_RRESP             => axi_master_rresp,
      M_AXI_RLAST             => axi_master_rlast,
      M_AXI_RUSER             => axi_master_ruser,
      M_AXI_RVALID            => axi_master_rvalid,
      M_AXI_RREADY            => axi_master_rready
   );


   s_fifo_rst <= not s_rst_n;

   process(i_clk, s_rst_n) is
   begin
      if(s_rst_n = '0') then
         app_done                <= '0';
         app_idle                <= '0'; 
         s_aligner_state            <= st_aligner_idle;
         s_src_addr              <= (others => '0');
         s_dst_addr              <= (others => '0');
         s_rd_data_size          <= (others => '0');
         s_operation             <= (others => '0');
         s_align_finish          <= (others => '0');
         s_max_ptrn_len          <= (others => '0');
         s_max_text_len          <= (others => '0');
         s_cntr_align            <= (others => (others => '0'));
         s_dma_axi_read_start    <= '0';
         s_dma_axi_write_start   <= '0';
         s_start_alignment          <= '0';
         s_cntr_done             <= 0;

      elsif(rising_edge(i_clk)) then			
				
         app_done    <= '0';
				
         case s_aligner_state is
         
         --========================================================
         when st_aligner_idle =>
            app_idle            <= '1'; 

            if (app_start = '1') then 
					s_cntr_done      <= 0;
               app_done         <= '0';        
               app_idle         <= '0';  
               s_aligner_state  <= st_aligner_read_start;
               s_src_addr       <= s_src_addr_h & s_src_addr_l;
               s_dst_addr       <= s_dst_addr_h & s_dst_addr_l;
               s_rd_data_size   <= s_src_data_size_h & s_src_data_size_l;
               s_max_ptrn_len   <= s_max_seq_len;
               s_max_text_len   <= s_max_seq_len;				
               s_start_alignment   <= '0';
            else
               s_aligner_state  <= st_aligner_idle;
            end if;
         
         --========================================================  
         when st_aligner_read_start =>
            s_dma_axi_read_start       <= '1';
            if (s_dma_axi_read_idle = '0') then
               s_dma_axi_read_start    <= '0';
               s_start_alignment          <= '1';
               s_dma_axi_write_start   <= '1';
               s_aligner_state         <= st_aligner_Wait_Done;
            else
               s_aligner_state         <= st_aligner_read_start;
            end if;   

         --========================================================  
         when st_aligner_Wait_Done =>
            if (s_dma_axi_write_idle = '0') then
               s_dma_axi_write_start <= '0';
            end if;   
            if (s_dma_axi_read_done = '1' and s_dma_axi_write_done = '1' and s_alignment_finished = '1') then
               s_cntr_done          <= 128;
               s_aligner_state      <= st_aligner_Almost_Done;
            else
               s_aligner_state      <= st_aligner_Wait_Done;
            end if;
         --========================================================  
			when st_aligner_Almost_Done =>		
				if (s_cntr_done = 0) then
					app_done          <= '1';
               s_aligner_state      <= st_aligner_idle;
				else
					s_aligner_state      <= st_aligner_Almost_Done;
					s_cntr_done       <= s_cntr_done - 1;
				end if;
         --========================================================  
         when others =>
            null;
            
         end case;   
         
      end if;
   end process;   

   u_XPM_FIFO_1024x256_Input: entity work.XPM_FIFO_1024x512
   generic map( G_FIFO_MEMORY_TYPE => "ultra")
   port map(
      CLK                       => i_clk,
      SRST                      => s_fifo_rst,
      DIN                       => s_input_fifo_Din,
      WR_EN                     => s_input_fifo_wr_rq,
      RD_EN                     => s_input_fifo_rd_rq,
      DOUT                      => s_input_fifo_Dout,
      FULL                      => s_input_fifo_wr_full,
      EMPTY                     => s_input_fifo_rd_empty,
      DATA_COUNT                => open
   );
      
   u_data_extractor: entity work.data_extractor
   port map (
      i_clk                   => i_clk,
      i_rst_n                 => s_rst_n,
      i_fifo_empty            => s_input_fifo_rd_empty,
      o_fifo_rd_rq            => s_input_fifo_rd_rq,
      i_fifo_Dout             => s_input_fifo_Dout,
      i_start                 => s_start_alignment,
	   i_max_ptrn_len          => s_max_ptrn_len,
	   i_max_text_len          => s_max_text_len,
      i_read_done             => s_dma_axi_read_done,
      o_end_of_file           => s_input_data_finished,
      o_state_is_idle         => open,
      i_idle_aligner          => s_idle_aligner,
      o_seq_type              => s_seq_type, 
      o_data_valid            => s_data_valid,
      o_data_out              => s_data,
	   o_has_N_or_large        => s_has_N_or_large1
   );

   u_data_distributor: entity work.data_distributor 
   port map(
      i_clk                   => i_clk,
      i_rst_n                 => s_rst_n, 
      i_cmp_busy              => s_cmp_busy,
      o_idle_aligner          => s_idle_aligner,
      i_seq_type              => s_seq_type, 
      i_data_valid            => s_data_valid,
      i_data_out              => s_data,
      o_wr_addr               => s_wr_addr,
      o_wr_en_ptr             => s_wr_en_Seq2,
      o_wr_en_txt             => s_wr_en_Seq1,
      o_wr_data               => s_wr_Data,
      o_start_cmp             => s_start_cmp,
      i_has_N_or_large        => s_has_N_or_large1,
      o_has_N_or_large        => s_has_N_or_large2
   );

   GEN_Aligner:			
   for i in 0 to c_aligners_num-1 generate
      u_affine_gap_align: entity work.affine_gap_align
   	   generic map (
   		   G_MEMORY_PRIMITIVE  => "ultra",
   		   G_MEMORY_PRIMITIVE2 => "ultra",
   		   G_MEMORY_PRIMITIVE3 => "block"
         )
         port map (
            i_clk                => i_clk,
            i_rst_n              => s_rst_n,
            i_has_N_or_large     => s_has_N_or_large2,
            i_start              => s_start_cmp(i),
            o_distance           => s_distance(i),
            o_k_max              => s_k_max(i),
            i_data_read          => s_data_read(i),
            o_Dist_busy          => s_cmp_busy(i),
            o_seq_ID             => s_data_ID_out(i),
            o_Dist_valid         => s_comp_valid(i),
   			o_BT_Data_valid      => s_BT_Data_valid(i),
   			o_BT_Data            => s_BT_Data(i),
   			o_complete           => s_complete(i),
            i_wr_en_Seq1         => s_wr_en_Seq1,
            i_wr_en_Seq2         => s_wr_en_Seq2,
            i_wr_addr            => s_wr_addr,
            i_wr_Data            => s_wr_Data,
   			o_blocked_time       => s_blocked_time(i)
         );
   end generate GEN_Aligner; 
	
   u_collector: entity work.collector 
   port map (
      i_clk                   => i_clk,
      i_rst_n                 => s_rst_n,
      i_busy                  => s_cmp_busy,
      i_input_data_finished   => s_input_data_finished,
      i_distance              => s_distance,
      i_k_max                 => s_k_max,
      o_data_read             => s_data_read,
		i_BT_valid              => s_BT_Data_valid,
		i_BT_Data               => s_BT_Data,
      i_dist_valid            => s_comp_valid,
		i_complete              => s_complete,
      i_seq_ID                => s_data_ID_out,
      o_fifo_wr_rq            => s_output_fifo_wr_rq,
      o_fifo_Din              => s_output_fifo_Din, 
      o_finished              => s_alignment_finished,
      o_return_data_size      => s_dst_size_act,
		i_fifo_Data_cnt  		   => s_output_fifo_Data_cnt,
		i_out_fifo_full         => s_output_fifo_wr_full,
		i_out_fifo_empty        => s_output_fifo_rd_empty,
		i_blocked_time          => s_blocked_time,
		i_CPU_not_ready         => s_CPU_not_ready
   );  
            
   u_XPM_FIFO_Output: entity work.XPM_FIFO_1024x512
   generic map( G_FIFO_MEMORY_TYPE => "ultra")
   port map(
      CLK                     => i_clk,
      SRST                    => s_fifo_rst,
      DIN                     => s_output_fifo_Din,
      WR_EN                   => s_output_fifo_wr_rq,
      RD_EN                   => s_output_fifo_rd_rq,
      DOUT                    => s_output_fifo_Dout,
      FULL                    => s_output_fifo_wr_full,
      EMPTY                   => s_output_fifo_rd_empty,
      DATA_COUNT              => s_output_fifo_Data_cnt
   );
		
end wfa_wrapper;
