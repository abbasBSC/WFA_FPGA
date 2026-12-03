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
use ieee.numeric_Std.all;
use work.WFA_PKG.all;

entity affine_gap_align is
   GENERIC (
      G_MEMORY_PRIMITIVE  : String;
      G_MEMORY_PRIMITIVE2 : String;
      G_MEMORY_PRIMITIVE3 : String
    );
   port (
      i_clk                  : in     std_logic; 
      i_rst_n                : in     std_logic; 
      i_start                : in     std_logic;
      i_data_read            : in     std_logic;
      o_distance             : buffer integer range 0 to c_max_seq_len;
      o_k_max                : buffer integer range 0 to c_max_seq_len;
      o_m_wavefront_ext      : out    Array_Offset;
      o_Dist_busy            : buffer std_logic;
      o_seq_ID               : out    std_logic_vector((8*8)-1 downto 0);
      o_Dist_valid           : out    std_logic;
	   o_BT_Data_valid        : out    std_logic;
      o_BT_Data              : out    std_logic_vector(5*c_comp_num-1 downto 0);
	   o_complete             : out    std_logic_vector(3 downto 0);
      i_wr_en_Seq1           : in     std_logic;
      i_wr_en_Seq2           : in     std_logic;
      i_wr_addr              : in     std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0); 
      i_wr_Data              : in     std_logic_vector(C_Seq_RAM_Width-1 downto 0);
	   i_has_N_or_large       : in     std_logic;
	   o_blocked_time         : buffer std_logic_vector(63 downto 0)
   );
end affine_gap_align;

architecture affine_gap_align of affine_gap_align is

   function OR_BITS (X : Array_busy_comp) return std_logic is
     variable TMP : std_logic := '0';
   begin
     for J in X'range loop
       TMP := TMP or X(J);
     end loop; 
     return TMP;
   end OR_BITS;

   constant c_mismatch    : integer := 4-1;
   constant c_gap_open    : integer := 8-1;
   constant c_gap_ext     : integer := 2-1;
   constant c_padding_num : integer := 5*c_comp_num - 3*8*2;

   type	States is ( st_idle,
                     st_wt_id,
                     st_id,
                     st_len,
                     st_wait_fifo,
                     st_BT,
                     st_finish,
					      st_finish_post,
                     st_Extend_init,
                     st_compute_init,
                     st_compute_W1,
                     st_compute_W2,
                     st_compute_W3,
                     st_compute_F
                   );
                
   signal state                  : States;
   signal s_valid                : std_logic;
   signal s_busy_all             : std_logic;
   signal s_score                : integer range 0 to c_max_seq_len;
   signal s_score_e              : integer range 0 to c_max_seq_len;
   signal s_k                    : integer range -c_k_range to c_k_range;
   signal s_k_e                  : integer range -c_k_range to c_k_range;
   signal s_start_pos            : integer range -c_k_range to c_k_range;
   signal s_start_pos_e          : integer range -c_k_range to c_k_range;
   signal s_sec                  : integer range 0 to (2*c_k_range/c_comp_num)-1;
   signal s_sec_e                : integer range 0 to (2*c_k_range/c_comp_num)-1;
      
   signal s_busy                 : Array_busy_comp;
   signal s_k_distance           : integer range -c_k_range to c_k_range;
   signal s_Seq1_Mers            : Array_Mers_k;
   signal s_Seq2_Mers            : Array_Mers_k;
   signal s_patrn_len            : std_logic_vector((8*4)-1 downto 0);
   signal s_text_len             : std_logic_vector((8*4)-1 downto 0);
      
   signal s_m_wavefront_init     : Array_Offset_comp;
   signal s_m_wavefront2         : Array_Offset_comp;
   signal s_d_wavefront2         : Array_Offset_comp;
   signal s_i_wavefront2         : Array_Offset_comp;
   signal s_m_wavefront_ext      : Array_Offset_comp;
   signal s_m_wavefront_ext_in   : Array_Offset_comp;
   signal s_m_wavefront_g1       : Array_Offset_comp2;
   signal s_m_wavefront_m1       : Array_Offset_comp2;
   signal s_d_wavefront1         : Array_Offset_comp2;
   signal s_i_wavefront1         : Array_Offset_comp2;
   signal s_first_in             : std_logic;

   signal s_wr_addr              : std_logic_vector(10 downto 0);
   signal s_wr_data              : std_logic_vector(5*c_comp_num-1 downto 0);
   signal s_start_BT             : std_logic;
   signal s_BT_busy              : std_logic;
   
   signal s_addr_Seq1            : Array_Ram_addr; 
   signal s_addr_Seq2            : Array_Ram_addr;
   signal s_addr_Seq1_r          : Array_Ram_addr;
   signal s_addr_Seq2_r          : Array_Ram_addr;
   signal s_ptr_RAM_in           : Array_Ram_Data;
   signal s_txt_RAM_in           : Array_Ram_Data;
   signal s_rd_addr              : std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
   signal s_switch               : std_logic;
      
   -- RAM based Matrix Signals
   signal K_M                    : integer range -c_k_range to c_k_range;
   signal K_G                    : integer range -c_k_range to c_k_range;
   signal K_D                    : integer range -c_k_range to c_k_range;
   signal s_column               : integer range 0 to 16;
   signal s_column_e             : integer range 0 to 16;
   signal s_wr_WFA_en            : std_logic;
   signal s_column_ID            : std_logic;
   signal s_wr_WFAID_en          : std_logic;
   signal s_extend_start         : std_logic;
   signal s_score_wait           : std_logic;
   signal s_wait_ext             : std_logic;
   signal s_start_compute        : std_logic;

   signal s_wr_addr_WF           : std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0);  
   signal s_rd_addr_M_gP_first   : std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0);     
   signal s_rd_addr_M_gP_rest    : std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0);
   signal s_rd_addr_M_gN_rest    : std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0);      
   signal s_rd_addr_M_gN_last    : std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0); 

   signal s_wr_addr_WFID         : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);   
   signal s_rd_addr_D_first      : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);     
   signal s_rd_addr_D_rest       : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);      
   signal s_rd_addr_I_rest       : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);   
   signal s_rd_addr_I_last       : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0); 
   signal s_rd_addr_ID_first     : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0); 
   signal s_rd_addr_ID_last      : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0); 
   signal s_rd_addr_ID_rest      : std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);

   signal s_rd_addr_M_gN         : Array_Ram_addr_M;         
   signal s_rd_addr_ID           : Array_Ram_addr_ID;     
   signal s_rd_Data_M_m          : Array_Ram_Data_WF;
   signal s_rd_Data_M_gN         : Array_Ram_Data_WF;
   signal s_rd_Data_ID           : Array_Ram_Data_WF2;
   signal s_rd_Data_M_gP_last    : std_logic_vector(C_Wavefronts_RAM_Width-1 downto 0); 
   signal s_rd_Data_M_gP_first   : std_logic_vector(C_Wavefronts_RAM_Width-1 downto 0); 
   signal s_finish               : std_logic; 
   signal s_has_N_or_long        : std_logic; 
   
begin
   
   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         
         o_Dist_busy          <= '0';
         s_has_N_or_long      <= '0';
         o_distance           <=  0 ;
         o_Dist_valid         <= '0';
         o_complete           <= "0000";
         s_valid              <= '0';
         s_column_ID          <= '0';
         s_first_in           <= '1';
         s_score              <=  0 ; 
         s_column             <=  0 ; 
         s_k                  <=  0 ;
         K_M                  <=  -1 ;
         K_G                  <=  -1 ;
         K_D                  <=  -1 ;
         s_sec                <=  0 ;
         s_start_compute      <= '0';
         s_extend_start       <= '0';
         s_wait_ext           <= '0';
         s_score_wait         <= '0';
         s_wr_addr            <= (others => '0'); 
         s_k_distance         <=  0 ;
         state                <= st_idle;
         o_seq_ID             <= (others => '0'); 
         s_Seq1_Mers          <= (others => (others => '0')); 
         s_Seq2_Mers          <= (others => (others => '0')); 
         s_patrn_len          <= (others => '0'); 
         s_text_len           <= (others => '0'); 
         o_blocked_time       <= (others => '0'); 
         s_m_wavefront_init   <= (others => -c_max_seq_len); 
         s_start_pos          <= 0;
         s_start_BT           <= '0'; 
         s_switch             <= '0';
         s_wr_WFA_en          <= '0';
         s_wr_WFAID_en        <= '0';
         s_finish             <= '0';

      elsif(rising_edge(i_clk)) then

         s_valid              <= '0';
         o_Dist_valid         <= '0';
         s_start_BT           <= '0'; 
         s_wr_WFA_en          <= '0';
         s_wr_WFAID_en        <= '0';
         s_finish             <= '0';

         case state is
         when st_idle    =>
            s_switch <= '0';
            if(i_start = '1') then

			      s_has_N_or_long      <= i_has_N_or_large;
			      state                <= st_wt_id;   
			      o_complete           <= "0000";
               s_rd_addr            <= (others => '0');
               s_column             <=  0 ; 
               s_column_e           <=  0 ; 
               s_score              <=  0 ;
               s_score_e            <=  0 ;
               s_k                  <=  0 ;
               s_k_e                <=  0 ;
               s_column_ID          <= '0';
               s_start_compute      <= '0';
               s_score_wait         <= '0';
               K_M                  <=  -1 ;
               K_G                  <=  -1 ;
               K_D                  <=  -1 ;
               s_sec                <= c_k_range/c_comp_num;
               s_sec_e              <= c_k_range/c_comp_num;
               s_start_pos          <= ((c_k_range/c_comp_num)*c_comp_num)-c_k_range;
               s_start_pos_e        <= ((c_k_range/c_comp_num)*c_comp_num)-c_k_range;
               s_first_in           <= '1';
               s_extend_start       <= '0';
               s_wait_ext           <= '0';
               s_wr_addr            <= (others => '0');    
               o_Dist_busy          <= '1';
               o_Dist_valid         <= '0';
               s_wr_WFA_en          <= '0';
               s_wr_WFAID_en        <= '0';
               s_m_wavefront_init   <= (others => -c_max_seq_len); 
               s_m_wavefront_init(c_idx_0_lcl_pos) <=  0 ;                
                              
            else
               state <= st_idle;
            end if;
               
         when st_wt_id  =>
            s_rd_addr    <= (0 => '1', others => '0');
            state        <= st_id;

         when st_id  =>
            o_seq_ID     <= X"00_00_00_00" & s_ptr_RAM_in(0);
			if (s_has_N_or_long = '1') then
			  state        <= st_finish_post;
			else
              state        <= st_len;
			end if;

         when st_len =>               
            s_patrn_len       <= s_ptr_RAM_in(0)(31 downto 0);
            s_text_len        <= s_txt_RAM_in(0)(31 downto 0);
            s_k_distance      <= to_integer(signed(s_txt_RAM_in(0) - s_ptr_RAM_in(0)));

			if (i_data_read = '1') then
               state             <= st_Extend_init;
               s_valid           <= '1';
               s_extend_start    <= '1';
               s_switch          <= '1';
			else
			   o_blocked_time <= o_blocked_time + 1;
            end if;	
					
         when st_Extend_init =>
            if (s_busy_all = '0' and s_valid = '0') then
               s_first_in    <= '0';
               s_k_e         <= 1;
               s_sec_e       <=   (c_k_range - 1)/c_comp_num;
               s_start_pos_e <= (((c_k_range - 1)/c_comp_num)*c_comp_num)-c_k_range;
               s_score_e     <= 4;
               s_column_e    <= 2;

               s_wr_addr_WF  <= std_logic_vector(to_unsigned(s_sec,C_M_WF_RAM_ADDR_Width));   
               s_wr_WFA_en   <= '1'; 

               state         <= st_compute_init;  
            end if;
                               
         when st_compute_init =>

            state <= st_compute_W1; 

            -- For M Mismatch
            case s_score_e is
            when 4 | 8 =>
               K_M <= s_k_e - 1;
            when 10 =>
               K_M <= -1;
            when others =>
               K_M <= s_k_e - 2;
            end case;
               
            -- For M gap extend   
            case s_score_e is
            when 4 | 10 | 14 =>
               K_G <= -1;
            when 8 =>
               K_G <= s_k_e - 2;
            when 12 =>
               K_G <= s_k_e - 3;
            when others =>
               K_G <= s_k_e - 4;
            end case;

            -- For I and D   
            case s_score_e is
            when 4 | 8 =>
               K_D <= -1;
            when others =>
               K_D <= s_k_e - 1;
            end case;
               
                              
            if(s_column_e - 4 >= 0) then  
               s_rd_addr_M_gN_last  <= std_logic_vector(to_unsigned((s_column_e-4)*c_WF_ClmSec_Size + s_sec_e - 1,C_M_WF_RAM_ADDR_Width));
               s_rd_addr_M_gN_rest  <= std_logic_vector(to_unsigned((s_column_e-4)*c_WF_ClmSec_Size + s_sec_e    ,C_M_WF_RAM_ADDR_Width));  
               s_rd_addr_M_gP_rest  <= std_logic_vector(to_unsigned((s_column_e-4)*c_WF_ClmSec_Size + s_sec_e    ,C_M_WF_RAM_ADDR_Width));    
               s_rd_addr_M_gP_first <= std_logic_vector(to_unsigned((s_column_e-4)*c_WF_ClmSec_Size + s_sec_e + 1,C_M_WF_RAM_ADDR_Width));  
            else
               s_rd_addr_M_gN_last  <= std_logic_vector(to_unsigned((4+(s_column_e-4)+1)*c_WF_ClmSec_Size + s_sec_e - 1,C_M_WF_RAM_ADDR_Width));
               s_rd_addr_M_gN_rest  <= std_logic_vector(to_unsigned((4+(s_column_e-4)+1)*c_WF_ClmSec_Size + s_sec_e    ,C_M_WF_RAM_ADDR_Width));  
               s_rd_addr_M_gP_rest  <= std_logic_vector(to_unsigned((4+(s_column_e-4)+1)*c_WF_ClmSec_Size + s_sec_e    ,C_M_WF_RAM_ADDR_Width));    
               s_rd_addr_M_gP_first <= std_logic_vector(to_unsigned((4+(s_column_e-4)+1)*c_WF_ClmSec_Size + s_sec_e + 1,C_M_WF_RAM_ADDR_Width)); 
            end if;
               
            if(s_column_ID = '0') then      
               s_rd_addr_ID_last    <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e - 1,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_first   <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_rest    <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
            else    
               s_rd_addr_ID_last    <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e - 1,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_first   <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_rest    <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
            end if;
               
      
         when st_compute_W1 =>

            if(s_column_ID = '0') then      
               s_rd_addr_ID_rest    <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_last    <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_first   <= std_logic_vector(to_unsigned((1)*c_WF_ClmSec_Size + s_sec_e + 1,C_ID_WF_RAM_ADDR_Width));  
            else     
               s_rd_addr_ID_rest    <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_last    <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e    ,C_ID_WF_RAM_ADDR_Width));  
               s_rd_addr_ID_first   <= std_logic_vector(to_unsigned((0)*c_WF_ClmSec_Size + s_sec_e + 1,C_ID_WF_RAM_ADDR_Width)); 
            end if;
               
            if(s_column_e - 2 >= 0) then
               s_rd_addr_M_gN_last  <= std_logic_vector(to_unsigned((s_column_e-2)*c_WF_ClmSec_Size + s_sec_e,C_M_WF_RAM_ADDR_Width));
               s_rd_addr_M_gN_rest  <= std_logic_vector(to_unsigned((s_column_e-2)*c_WF_ClmSec_Size + s_sec_e,C_M_WF_RAM_ADDR_Width));
            else
               s_rd_addr_M_gN_last  <= std_logic_vector(to_unsigned((4+(s_column_e-2)+1)*c_WF_ClmSec_Size + s_sec_e,C_M_WF_RAM_ADDR_Width));
               s_rd_addr_M_gN_rest  <= std_logic_vector(to_unsigned((4+(s_column_e-2)+1)*c_WF_ClmSec_Size + s_sec_e,C_M_WF_RAM_ADDR_Width));
            end if;
               
            state <= st_compute_W2; 

         when st_compute_W2 =>
            
            state <= st_compute_W3; 

            s_m_wavefront_g1(0) <= to_integer(signed(s_rd_Data_M_gN(c_comp_num-1)));
            for i in 0 to c_comp_num-2 loop
               s_m_wavefront_g1(i+1) <= to_integer(signed(s_rd_Data_M_gN(i)));
            end loop;

            s_m_wavefront_g1(c_comp_num)     <= to_integer(signed(s_rd_Data_M_gP_last));                  
            s_m_wavefront_g1(c_comp_num+1)   <= to_integer(signed(s_rd_Data_M_gP_first));

            s_i_wavefront1(0) <= to_integer(signed(s_rd_Data_ID(c_comp_num-1)(C_Wavefronts_RAM_Width-1 downto 0)));
            for i in 0 to c_comp_num-2 loop
               s_i_wavefront1(i+1) <= to_integer(signed(s_rd_Data_ID(i)(C_Wavefronts_RAM_Width-1 downto 0)));
            end loop;
            


         when st_compute_W3 =>
            
            state <= st_compute_F; 

            for i in 0 to c_comp_num-1 loop
               s_m_wavefront_m1(i+1) <= to_integer(signed(s_rd_Data_M_gN(i)));
            end loop;

            for i in 1 to c_comp_num-1 loop
               s_d_wavefront1(i+1)   <= to_integer(signed(s_rd_Data_ID(i)(2*C_Wavefronts_RAM_Width-1 downto C_Wavefronts_RAM_Width)));
            end loop;
            s_d_wavefront1(c_comp_num+1) <= to_integer(signed(s_rd_Data_ID(0)(2*C_Wavefronts_RAM_Width-1 downto C_Wavefronts_RAM_Width)));
            
            for i in 0 to c_comp_num+1 loop
               if(K_G < 0 or i < (-s_start_pos_e-K_G+1) or i > (K_G-s_start_pos_e+1)) then
                  s_m_wavefront_g1(i) <= -c_max_seq_len; 
               end if;
               if(K_M < 0 or i < (-s_start_pos_e-K_M+1) or i > (K_M-s_start_pos_e+1)) then
                  s_m_wavefront_m1(i) <= -c_max_seq_len; 
               end if;
               if(K_D < 0 or i < (-s_start_pos_e-K_D+1) or i > (K_D-s_start_pos_e+1)) then
                  s_d_wavefront1(i) <= -c_max_seq_len; 
                  s_i_wavefront1(i) <= -c_max_seq_len; 
               end if;
            end loop;
                  
         when st_compute_F =>
            if (s_busy_all = '0' and i_data_read = '1') then
               if (s_start_pos_e + c_comp_num > s_k_e) then
                  s_k_e         <= s_k_e + 1;
                  s_sec_e       <=   (c_k_range - (s_k_e + 1))/c_comp_num;
                  s_start_pos_e <= (((c_k_range - (s_k_e + 1))/c_comp_num)*c_comp_num)-c_k_range;
      
                  if (s_score_e = 4) then
                     s_score_e  <= 8;
                     s_column_e <= 4;
      
                  elsif(s_column_e+1 <= 4) then
                     s_score_e     <= s_score_e+2;
                     s_column_e    <= s_column_e+1;
                  else
                     s_score_e     <= s_score_e+2;
                     s_column_e    <= s_column_e+1 - 4 - 1;
                  end if;      
                  
                  s_column_ID <= not s_column_ID;   
                     
               else
                  s_sec_e          <= s_sec_e + 1;
                  s_start_pos_e    <= s_start_pos_e + c_comp_num;
               end if;
               
               s_valid             <= '1';
			      s_wr_addr           <= s_wr_addr + 1;
			      state               <= st_compute_init;
 
               if (s_column_ID = '0') then
                  s_wr_addr_WFID   <= std_logic_vector(to_unsigned(s_sec_e,C_ID_WF_RAM_ADDR_Width));  
               else
                  s_wr_addr_WFID   <= std_logic_vector(to_unsigned(c_WF_ClmSec_Size+s_sec_e,C_ID_WF_RAM_ADDR_Width)); 
               end if;

               s_wr_WFAID_en       <= '1';
                     
               if (s_start_pos + c_comp_num > s_k) then
                  s_k         <= s_k + 1;
                  s_sec       <=   (c_k_range - (s_k + 1))/c_comp_num;
                  s_start_pos <= (((c_k_range - (s_k + 1))/c_comp_num)*c_comp_num)-c_k_range;

                  s_start_compute     <= '1';
                  if (s_score = 0) then
                     s_score  <= 4;
                     s_column <= 2;
   
                  elsif (s_score = 4) then
                     s_score  <= 8;
                     s_column <= 4;
   
                  elsif(s_column+1 <= 4) then
                     s_score     <= s_score+2;
                     s_column    <= s_column+1;
                  else
                     s_score     <= s_score+2;
                     s_column    <= s_column+1 - 4 - 1;
                  end if;
                     
                  if (s_k >= c_k_range) then
                     state        <= st_finish; 
                     o_k_max      <= s_k;
                     o_distance   <=  0 ;
                     o_complete   <= "0000";
					 o_Dist_valid <= '0';
                  end if; 
               
               else
                  s_sec             <= s_sec + 1;
                  s_start_pos       <= s_start_pos + c_comp_num;
               end if;
               
               -- Write to RAM                  
               s_wr_addr_WF <= std_logic_vector(to_unsigned(s_column*c_WF_ClmSec_Size+s_sec, C_M_WF_RAM_ADDR_Width));   
               s_wr_WFA_en  <= '1';   
                                                       
               for k in 0 to c_comp_num-1 loop
                  if (s_k_distance = s_start_pos+k and s_m_wavefront_ext(k) >= s_text_len) then
                     state        <= st_finish;
                     s_start_BT   <= '1'; 
                     o_k_max      <= s_k;
                     o_distance   <= s_score;
                     o_complete   <=  "0001" ;
					 o_Dist_valid <= '0';
                  end if;
               end loop;
							
			elsif (s_busy_all = '0' and i_data_read = '0') then
				o_blocked_time <= o_blocked_time + 1;
         end if;
                                    
                
         when st_finish  =>
			   state        <= st_finish_post;		
					
         when st_finish_post  =>
            if (i_data_read = '1') then
			      o_Dist_valid <= '1';
			      s_valid      <= '1';
			      s_finish     <= '1'; 
               o_Dist_busy  <= '0';
               state        <= st_idle;
			   else
			      o_blocked_time <= o_blocked_time + 1;
            end if;

         when others =>
            null;
        end case;
           
           
      end if;
   end process; 
	
	o_BT_Data_valid <= s_valid;
	o_BT_Data       <= s_wr_data when (s_finish = '0') else (std_logic_vector(to_unsigned(0, c_padding_num)) & std_logic_vector(to_unsigned(s_k_distance, 8*2)) &                                                                                                 std_logic_vector(to_unsigned(o_k_max, 8*2)) & std_logic_vector(to_unsigned(o_distance, 8*2)));       

   
   u_affine_gap_compute: entity work.affine_gap_compute
      port map(
         i_clk             => i_clk,
         i_rst_n           => i_rst_n,  
         s_k               => s_k,   
         i_m_wavefront_g   => s_m_wavefront_g1, 
         i_m_wavefront_m   => s_m_wavefront_m1, 
         i_d_wavefront     => s_d_wavefront1, 
         i_i_wavefront     => s_i_wavefront1, 
         o_m_wavefront     => s_m_wavefront2,
         o_d_wavefront     => s_d_wavefront2,
         o_i_wavefront     => s_i_wavefront2,
         o_m_bt            => s_wr_data  
      );
   
   s_m_wavefront_ext_in <= s_m_wavefront_init when (s_first_in = '1') else s_m_wavefront2;
   
   
   u_ram_M_wavefront_Gap_kP0: entity work.RAM_XPM_MWavefront 
   generic map (
	   G_MEMORY_PRIMITIVE => "auto"
	)
   port map (
      clka              => i_clk,
      ena               => s_wr_WFA_en,
      wea               => "1",
      addra             => s_wr_addr_WF,
      dina              => std_logic_vector(to_signed(s_m_wavefront_ext(0),C_Wavefronts_RAM_Width)),
      clkb              => i_clk,
      enb               => '1',
      addrb             => s_rd_addr_M_gP_first,
      doutb             => s_rd_Data_M_gP_first
   ); 

   u_ram_M_wavefront_Gap_kP1: entity work.RAM_XPM_MWavefront 
   generic map (
	  G_MEMORY_PRIMITIVE => "auto"
	)
   port map (
      clka              => i_clk,
      ena               => s_wr_WFA_en,
      wea               => "1",
      addra             => s_wr_addr_WF,
      dina              => std_logic_vector(to_signed(s_m_wavefront_ext(c_comp_num-1),C_Wavefronts_RAM_Width)),
      clkb              => i_clk,
      enb               => '1',
      addrb             => s_rd_addr_M_gP_rest,
      doutb             => s_rd_Data_M_gP_last
   );
      
   GEN_Comp_128: 
   for i in 0 to c_comp_num-1 generate

      u_affine_gap_extend:entity work.affine_gap_extend
         generic map (G_ID => i)
         port map(
            i_clk          => i_clk,
            i_rst_n        => i_rst_n,  
            i_ptr_RAM_in   => s_ptr_RAM_in(i),
            i_txt_RAM_in   => s_txt_RAM_in(i),
            i_text_len     => to_integer(unsigned(s_text_len)),
            i_pattern_len  => to_integer(unsigned(s_patrn_len)),
            o_addr_Seq1    => s_addr_Seq1(i),
            o_addr_Seq2    => s_addr_Seq2(i),
            i_valid        => s_valid and (not s_busy_all) and (not s_start_BT) and (not s_finish), 
            i_start_pos    => s_start_pos,
            i_offset       => s_m_wavefront_ext_in(i),
            o_New_Offset   => s_m_wavefront_ext(i),   
            o_busy         => s_busy(i)   
         );   
         
      u_ram_Seq1: entity work.RAM_XPM_SEQ_Simple_Dual_Port 
         generic map (G_MEMORY_PRIMITIVE => G_MEMORY_PRIMITIVE)
         port map (
            clka              => i_clk,
            ena               => i_wr_en_Seq1 and not o_Dist_busy,
            wea               => "1",
            addra             => i_wr_addr,
            dina              => i_wr_Data,
            clkb              => i_clk,
            enb               => '1',
            addrb             => s_addr_Seq1_r(i),
            doutb             => s_txt_RAM_in(i)
         );   
         
      u_ram_Seq2: entity work.RAM_XPM_SEQ_Simple_Dual_Port 
         generic map (G_MEMORY_PRIMITIVE => G_MEMORY_PRIMITIVE2)
         port map (
            clka              => i_clk,
            ena               => i_wr_en_Seq2 and not o_Dist_busy,
            wea               => "1",
            addra             => i_wr_addr,
            dina              => i_wr_Data,
            clkb              => i_clk,
            enb               => '1',
            addrb             => s_addr_Seq2_r(i),
            doutb             => s_ptr_RAM_in(i)
         );   

      u_ram_M_wavefront_Gap_kN: entity work.RAM_XPM_MWavefront 
         generic map (
			G_MEMORY_PRIMITIVE => G_MEMORY_PRIMITIVE3
		 )
         port map (
            clka              => i_clk,
            ena               => s_wr_WFA_en,
            wea               => "1",
            addra             => s_wr_addr_WF,
            dina              => std_logic_vector(to_signed(s_m_wavefront_ext(i),C_Wavefronts_RAM_Width)),
            clkb              => i_clk,
            enb               => '1',
            addrb             => s_rd_addr_M_gN(i),
            doutb             => s_rd_Data_M_gN(i)
         ); 

      u_ram_ID_wavefront: entity work.RAM_XPM_IDWavefront 
         generic map (
			G_MEMORY_PRIMITIVE => "distributed"
		 )
         port map (
            clka              => i_clk,
            ena               => s_wr_WFAID_en,
            wea               => "1",
            addra             => s_wr_addr_WFID,
            dina              => (std_logic_vector(to_signed(s_d_wavefront2(i),C_Wavefronts_RAM_Width)) & std_logic_vector(to_signed(s_i_wavefront2(i),C_Wavefronts_RAM_Width))),
            clkb              => i_clk,
            enb               => '1',
            addrb             => s_rd_addr_ID(i),
            doutb             => s_rd_Data_ID(i)
         );         

       first: if i = 0 generate
          s_rd_addr_ID(i)   <= s_rd_addr_ID_first;
          s_addr_Seq1_r(i)  <= s_addr_Seq1(i) when (s_switch = '1') else s_rd_addr;
          s_addr_Seq2_r(i)  <= s_addr_Seq2(i) when (s_switch = '1') else s_rd_addr;
       end generate first;
       rest1: if i > 0 generate
          s_addr_Seq1_r(i)  <= s_addr_Seq1(i);
          s_addr_Seq2_r(i)  <= s_addr_Seq2(i);
       end generate rest1;
       rest2: if i < c_comp_num-1 generate
          s_rd_addr_M_gN(i) <= s_rd_addr_M_gN_rest;
       end generate rest2;
       rest3: if (i < c_comp_num-1 and i > 0) generate
          s_rd_addr_ID(i)   <= s_rd_addr_ID_rest;
       end generate rest3;
       last: if i = c_comp_num-1 generate
          s_rd_addr_M_gN(i) <= s_rd_addr_M_gN_last;
          s_rd_addr_ID(i)   <= s_rd_addr_ID_last;
       end generate last;     

   end generate GEN_Comp_128;   
         
         
   s_busy_all <= OR_BITS(s_busy);



end affine_gap_align;         
