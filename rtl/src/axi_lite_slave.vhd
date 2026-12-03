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
use ieee.numeric_std.all;
use work.AXI_PKG.all;

entity axi_lite_slave is
	port (
      i_WFA_type       : in  std_logic_vector(31 downto 0);
      i_WFA_ver        : in  std_logic_vector(31 downto 0);
      
      o_src_addr_h     : buffer std_logic_vector(31 downto 0);
      o_src_addr_l     : buffer std_logic_vector(31 downto 0);
      o_src_data_size_h: buffer std_logic_vector(31 downto 0);
      o_src_data_size_l: buffer std_logic_vector(31 downto 0);
      
      o_dst_addr_h     : buffer std_logic_vector(31 downto 0);
      o_dst_addr_l     : buffer std_logic_vector(31 downto 0);
            
      i_dst_data_size_h: in std_logic_vector(31 downto 0);
      i_dst_data_size_l: in std_logic_vector(31 downto 0);
      
      o_rd_burst_num   : buffer std_logic_vector(31 downto 0);
      o_wr_burst_num   : buffer std_logic_vector(31 downto 0);
      
      o_max_seq_len    : buffer std_logic_vector(31 downto 0);

      
      o_int_enable     : out std_logic;
      o_app_start      : out std_logic;
      i_app_done       : in  std_logic;
      i_app_ready      : in  std_logic;
      i_app_idle       : in  std_logic;
      o_axi_ctrl_rst_n : out std_logic;
      i_status         : in  std_logic_vector(15 downto 0);

      
		S_AXI_ACLK	     : in std_logic;
		S_AXI_ARESETN	  : in std_logic;
		S_AXI_AWADDR	  : in std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
		S_AXI_AWVALID	  : in std_logic;
		S_AXI_AWREADY	  : out std_logic;
		S_AXI_WDATA	     : in std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0); 
		S_AXI_WSTRB	     : in std_logic_vector((AXI_LITE_S_DATA_WIDTH/8)-1 downto 0);
		S_AXI_WVALID	  : in std_logic;
		S_AXI_WREADY	  : out std_logic;
		S_AXI_BRESP	     : out std_logic_vector(1 downto 0);
		S_AXI_BVALID	  : out std_logic;
		S_AXI_BREADY	  : in std_logic;
		S_AXI_ARADDR	  : in std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
		S_AXI_ARVALID	  : in std_logic;
		S_AXI_ARREADY	  : out std_logic;
		S_AXI_RDATA	     : out std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
		S_AXI_RRESP	     : out std_logic_vector(1 downto 0);
		S_AXI_RVALID	  : out std_logic;
		S_AXI_RREADY	  : in std_logic
	);
end axi_lite_slave;

architecture axi_lite_slave of axi_lite_slave is

	-- AXI LITE signals
	signal axi_awaddr	      : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
	signal axi_awready	   : std_logic;
	signal axi_wready	      : std_logic;
	signal axi_bresp	      : std_logic_vector(1 downto 0);
	signal axi_bvalid	      : std_logic;
	signal axi_araddr	      : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0);
	signal axi_arready	   : std_logic;
	signal axi_rdata	      : std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
	signal axi_rresp	      : std_logic_vector(1 downto 0);
	signal axi_rvalid	      : std_logic;

	signal slv_reg_rden	   : std_logic;
	signal slv_reg_wren	   : std_logic;
	signal byte_index	      : integer;
        
   signal idle_q           : std_logic;
   signal app_start_q      : std_logic;
   signal app_done_q       : std_logic;
   signal app_done_i_q     : std_logic;
   signal s_act_ctrl_w0_q  : std_logic;
        
        
   -- Write Addresses 
   constant C_Src_Addr_L_WR_Addr       : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_00";
   constant C_Src_Addr_H_WR_Addr       : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_04";
                                      
   constant C_Dst_Addr_L_WR_Addr       : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_08";
   constant C_Dst_Addr_H_WR_Addr       : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_0C"; 

   constant C_Src_Data_Size_L_WR_Addr  : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_10";
   constant C_Src_Data_Size_H_WR_Addr  : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_14"; 

   constant C_RD_BURST_NUM_WR_Addr     : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_18";
   constant C_WR_BURST_NUM_WR_Addr     : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_1C"; 

   constant C_Max_Seq_Len_Addr         : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_01_20"; 
                                                                            
   -- Read Addresses   
   constant C_Dst_Data_Size_L_RD_Addr  : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_02_00";
   constant C_Dst_Data_Size_H_RD_Addr  : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_02_04"; 

   --Control MMIO
   constant C_Action_Control_Addr      : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_00_00";
   constant C_IRQ_Enable_Addr          : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_00_04";
   constant C_Action_Type_Addr         : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_00_08";
   constant C_Action_VER_Addr          : std_logic_vector(AXI_LITE_S_ADDR_WIDTH-1 downto 0) := X"00_00_00_0C";
   
   signal s_action_ctrl_W              : std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
   signal s_action_ctrl_R              : std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);
   --s_action_ctrl_W/R:
   --  bit 0: start; is set by user and remains 1 until HW accelerator is idle.
   --  bit 1: done;  is set by HW accelerator when the job is done. Unset when is read by user.
   --  bit 2: idle;  is set by HW accelerator when no job is running.
   --  bit 3: ready; is set by HW accelerator when it is ready to accept a new job (no job is running).
   --  bit 4: reset; is set by user before start to reset all accelerator modules before a new job.
   --  bit 5~15 : reserved;
   --  bit 16~31: some status bits.

   signal s_IRQ_EN                     : std_logic_vector(AXI_LITE_S_DATA_WIDTH-1 downto 0);

begin
	-- I/O Connections assignments
   o_int_enable      <= s_IRQ_EN(0);
	S_AXI_AWREADY	   <= axi_awready;
	S_AXI_WREADY	   <= axi_wready;
	S_AXI_BRESP	      <= axi_bresp;
	S_AXI_BVALID	   <= axi_bvalid;
	S_AXI_ARREADY	   <= axi_arready;
	S_AXI_RDATA	      <= axi_rdata;
	S_AXI_RRESP	      <= axi_rresp;
	S_AXI_RVALID	   <= axi_rvalid;

	process (S_AXI_ACLK)
	begin
      if rising_edge(S_AXI_ACLK) then 
	      if S_AXI_ARESETN = '0' then
	         axi_awready <= '0';
	      else
	         if (axi_awready = '0' and S_AXI_AWVALID = '1' and S_AXI_WVALID = '1') then
	            axi_awready <= '1';
	         else
	            axi_awready <= '0';
	         end if;
	      end if;
	   end if;
	end process;

	process (S_AXI_ACLK)
	begin
	   if rising_edge(S_AXI_ACLK) then 
	      if S_AXI_ARESETN = '0' then
	         axi_awaddr <= (others => '0');
	      else
	         if (axi_awready = '0' and S_AXI_AWVALID = '1' and S_AXI_WVALID = '1') then
	            axi_awaddr <= S_AXI_AWADDR;
	         end if;
	      end if;
	   end if;                   
	end process; 

	process (S_AXI_ACLK)
	begin
	   if rising_edge(S_AXI_ACLK) then 
	      if S_AXI_ARESETN = '0' then
	         axi_wready <= '0';
	      else
	         if (axi_wready = '0' and S_AXI_WVALID = '1' and S_AXI_AWVALID = '1') then       
	            axi_wready <= '1';
	         else
	            axi_wready <= '0';
	         end if;
	      end if;
	   end if;
	end process; 

	slv_reg_wren <= axi_wready and S_AXI_WVALID and axi_awready and S_AXI_AWVALID ;

   process (S_AXI_ACLK)
	begin
	   if rising_edge(S_AXI_ACLK) then 
	      if S_AXI_ARESETN = '0' then
	         s_action_ctrl_W   <= (others => '0');
	         s_IRQ_EN          <= (others => '0');
	         o_src_addr_h      <= (others => '0');
	         o_src_addr_l      <= (others => '0');
	         o_src_data_size_l <= (others => '0');
	         o_src_data_size_h <= (others => '0');
	         o_dst_addr_l      <= (others => '0');
	         o_dst_addr_h      <= (others => '0');
	         o_rd_burst_num    <= (others => '0');
	         o_wr_burst_num    <= (others => '0');
	         o_max_seq_len     <= (others => '0');
	         o_axi_ctrl_rst_n  <= '0'; 
	      else
	         if (slv_reg_wren = '1') then
	            case axi_awaddr is
	               when C_Action_Control_Addr =>
	                  for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                     if (S_AXI_WSTRB(byte_index) = '1' ) then
	                        s_action_ctrl_W(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                     end if;
	                  end loop; 
	               when C_IRQ_Enable_Addr =>
	                  for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                     if (S_AXI_WSTRB(byte_index) = '1' ) then
	                        s_IRQ_EN(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                     end if;
	                  end loop;
	               when C_Src_Addr_L_WR_Addr =>
	                  for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                    if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                      o_src_addr_l(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                    end if;
	                  end loop;
	               when C_Src_Addr_H_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_src_addr_h(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_Src_Data_Size_L_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_src_data_size_l(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_Src_Data_Size_H_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_src_data_size_h(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_Dst_Addr_L_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_dst_addr_l(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_Dst_Addr_H_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_dst_addr_h(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_RD_BURST_NUM_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_rd_burst_num(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_WR_BURST_NUM_WR_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_wr_burst_num(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;
	               when C_Max_Seq_Len_Addr =>
	                 for byte_index in 0 to (AXI_LITE_S_DATA_WIDTH/8-1) loop
	                   if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                     o_max_seq_len(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	                   end if;
	                 end loop;  
	               when others =>
	                 s_action_ctrl_W   <= s_action_ctrl_W   ;
	                 s_IRQ_EN          <= s_IRQ_EN          ;
	                 o_src_addr_h      <= o_src_addr_h      ;
	                 o_src_addr_l      <= o_src_addr_l      ;
	                 o_src_data_size_h <= o_src_data_size_h ;
	                 o_src_data_size_l <= o_src_data_size_l ;
	                 o_dst_addr_l      <= o_dst_addr_l      ;
	                 o_dst_addr_h      <= o_dst_addr_h      ;
	                 o_rd_burst_num    <= o_rd_burst_num    ;
	                 o_wr_burst_num    <= o_wr_burst_num    ;
	                 o_max_seq_len     <= o_max_seq_len     ;
	            end case;
            end if;
               
            if app_start_q = '1' then
               s_action_ctrl_W(0) <= '0';
            end if;  
            o_axi_ctrl_rst_n <= not s_action_ctrl_W(4);
	      end if;
	   end if;                   
	end process; 

	process (S_AXI_ACLK)
	begin
	  if rising_edge(S_AXI_ACLK) then 
	    if S_AXI_ARESETN = '0' then
	      axi_bvalid  <= '0';
	      axi_bresp   <= "00"; 
	    else
	      if (axi_awready = '1' and S_AXI_AWVALID = '1' and axi_wready = '1' and S_AXI_WVALID = '1' and axi_bvalid = '0') then
	        axi_bvalid <= '1';
	        axi_bresp  <= "00"; 
	      elsif (S_AXI_BREADY = '1' and axi_bvalid = '1') then
	        axi_bvalid <= '0';                                  
	      end if;
	    end if;
	  end if;                   
	end process; 

	process (S_AXI_ACLK)
	begin
	   if rising_edge(S_AXI_ACLK) then 
	      if S_AXI_ARESETN = '0' then
	         axi_arready <= '0';
	         axi_araddr  <= (others => '1');
	      else
	         if (axi_arready = '0' and S_AXI_ARVALID = '1') then
	            axi_arready <= '1';
	            axi_araddr  <= S_AXI_ARADDR;           
	         else
	            axi_arready <= '0';
	         end if;
	      end if;
	   end if;                   
	end process; 

	process (S_AXI_ACLK)
	begin
	   if rising_edge(S_AXI_ACLK) then
	      if S_AXI_ARESETN = '0' then
	         axi_rvalid <= '0';
	         axi_rresp  <= "00";
	      else
	         if (axi_arready = '1' and S_AXI_ARVALID = '1' and axi_rvalid = '0') then
	            axi_rvalid <= '1';
	            axi_rresp  <= "00"; 
	         elsif (axi_rvalid = '1' and S_AXI_RREADY = '1') then
	            axi_rvalid <= '0';
	         end if;            
	      end if;
	   end if;
	end process;

	slv_reg_rden <= axi_arready and S_AXI_ARVALID and (not axi_rvalid) ;

	-- Output register or memory read data
	process( S_AXI_ACLK ) is
	begin
	   if (rising_edge (S_AXI_ACLK)) then
	      if ( S_AXI_ARESETN = '0' ) then
	         axi_rdata  <= (others => '0');
	      else
	         if (slv_reg_rden = '1') then
               case axi_araddr is
                  when C_Action_Control_Addr =>
                     axi_rdata <= s_action_ctrl_R;          
                  when C_IRQ_Enable_Addr =>                    
                     axi_rdata <= s_IRQ_EN;                
                  when C_Action_Type_Addr =>                    
                     axi_rdata <= i_WFA_type;              
                  when C_Action_VER_Addr =>                   
                     axi_rdata <= i_WFA_ver;             
                  when C_Dst_Data_Size_L_RD_Addr =>                  
                     axi_rdata <= i_dst_data_size_l;       
                  when C_Dst_Data_Size_H_RD_Addr =>                 
                     axi_rdata <= i_dst_data_size_h;   
                  when others =>
                     axi_rdata  <= (others => '0'); 
               end case;
	         end if;   
	      end if;
	   end if;
	end process;

   process( S_AXI_ACLK ) is
   begin
      if (rising_edge (S_AXI_ACLK)) then
         if (S_AXI_ARESETN = '0' ) then
	         app_start_q     <=    '0';
	         app_done_q      <=    '0';
            app_done_i_q    <=    '0';
            s_act_ctrl_w0_q <=    '0';
            idle_q          <=    '0';
     	   else
            idle_q          <= i_app_idle;
            s_act_ctrl_w0_q <= s_action_ctrl_W(0);
            app_done_i_q    <= i_app_done;
                    
            -- clear ap_done bit when register is read
            if slv_reg_rden = '1' and axi_araddr = C_Action_Control_Addr  then
               app_done_q  <= '0';
            end if;  
               
	         if (app_done_i_q = '0' and i_app_done = '1') then
               app_done_q  <= '1';
	         end if;
               
            if s_act_ctrl_w0_q = '0' and s_action_ctrl_W(0) = '1' then
               app_start_q <= '1';
            end if;
               
            if idle_q = '1' and i_app_idle = '0' then
               app_start_q <= '0';
            end if;
               
	      end if;
      end if;
	end process;
   
   o_app_start     <= app_start_q;
   s_action_ctrl_R <= i_status & s_action_ctrl_W (15 downto 4) & i_app_ready & idle_q & app_done_q & app_start_q ;         
               
               
end axi_lite_slave;
