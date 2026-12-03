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
use ieee.std_logic_arith.all;
use work.WFA_PKG.all;

entity data_distributor is
   port (
      i_clk                   : in        std_logic; 
      i_rst_n                 : in        std_logic; 
      i_cmp_busy              : in        Array_1bit;
      o_idle_aligner          : out       std_logic; 
      i_seq_type              : in        std_logic_vector( 1 downto 0);
      i_data_valid            : in        std_logic;
      i_data_out              : in        std_logic_vector(C_Seq_RAM_Width-1 downto 0);
      o_wr_addr               : buffer    std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
      o_wr_en_ptr             : out       std_logic;
      o_wr_en_txt             : out       std_logic;
      o_wr_data               : out       std_logic_vector(C_Seq_RAM_Width-1 downto 0);
      o_start_cmp             : out       Array_1bit;
	   i_has_N_or_large        : in        std_logic;
	   o_has_N_or_large        : out       std_logic
   );
end data_distributor;

architecture data_distributor of data_distributor is
                      
	type	States is(st_idle,
                   st_process,
                   st_wait
                  );

   signal state            : States;  

   signal s_last         : std_logic;
   signal s_change       : std_logic;
   signal s_cntr         : integer range 0 to 3;
   signal s_align_num    : integer range 0 to c_aligners_num-1;

   
begin
            
   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         
         state          <= st_idle;
         o_wr_data      <= (others => '0');
         o_wr_en_ptr    <= '0';
         o_wr_en_txt    <= '0';     
         o_start_cmp    <= (others => '0');

         s_last         <= '0';
         s_change       <= '0';
         s_cntr         <=  0 ;
         s_align_num    <=  0 ;
         o_idle_aligner <= '0';

      elsif(rising_edge(i_clk)) then
         
         o_wr_en_ptr  <= '0';
         o_wr_en_txt  <= '0';         
         o_start_cmp  <= (others => '0');
         o_has_N_or_large  <= '0'; 

         case state is
            
         when st_idle =>  
            o_idle_aligner    <= '1';
            state             <= st_process;
            s_last            <= '0';
            s_change          <= '0';
            s_cntr            <= 0;
            o_wr_addr         <= (others => '0');
            o_wr_en_ptr       <= '0';
            o_wr_en_txt       <= '0';

            if(i_cmp_busy(0) = '0') then
               s_align_num    <= 0;
            elsif(i_cmp_busy(1) = '0') then
               s_align_num    <= 1;
            --elsif(i_cmp_busy(2) = '0') then
            --   s_align_num    <= 2;
            --elsif(i_cmp_busy(3) = '0') then
            --   s_align_num    <= 3;
            --elsif(i_cmp_busy(4) = '0') then
            --   s_align_num    <= 4;
            --elsif(i_cmp_busy(5) = '0') then
            --   s_align_num    <= 5;
            --elsif(i_cmp_busy(6) = '0') then
            --   s_align_num    <= 6;
            --elsif(i_cmp_busy(7) = '0') then
            --   s_align_num    <= 7;
            --elsif(i_cmp_busy(8) = '0') then
            --   s_align_num    <= 8;
            --elsif(i_cmp_busy(9) = '0') then
            --   s_align_num    <= 9;
            --elsif(i_cmp_busy(10) = '0') then
            --   s_align_num    <= 10;
            --elsif(i_cmp_busy(11) = '0') then
            --   s_align_num    <= 11;
            --elsif(i_cmp_busy(12) = '0') then
            --   s_align_num    <= 12;
            --elsif(i_cmp_busy(13) = '0') then
            --   s_align_num    <= 13;
            --elsif(i_cmp_busy(14) = '0') then
            --   s_align_num    <= 14;
            --elsif(i_cmp_busy(15) = '0') then
            --   s_align_num    <= 15;
            --elsif(i_cmp_busy(16) = '0') then
            --   s_align_num    <= 16;
            --elsif(i_cmp_busy(17) = '0') then
            --   s_align_num    <= 17;
            --elsif(i_cmp_busy(18) = '0') then
            --   s_align_num    <= 18;
            --elsif(i_cmp_busy(19) = '0') then
            --   s_align_num    <= 19;
            --elsif(i_cmp_busy(20) = '0') then
            --   s_align_num    <= 20;
            --elsif(i_cmp_busy(21) = '0') then
            --   s_align_num    <= 21;
            --elsif(i_cmp_busy(22) = '0') then
            --   s_align_num    <= 22;
            --elsif(i_cmp_busy(23) = '0') then
            --   s_align_num    <= 23;
            --elsif(i_cmp_busy(24) = '0') then
            --   s_align_num    <= 24;
            --elsif(i_cmp_busy(25) = '0') then
            --   s_align_num    <= 25;
            --elsif(i_cmp_busy(26) = '0') then
            --   s_align_num    <= 26;
            --elsif(i_cmp_busy(27) = '0') then
            --   s_align_num    <= 27;
            --elsif(i_cmp_busy(28) = '0') then
            --   s_align_num    <= 28;
            --elsif(i_cmp_busy(29) = '0') then
            --   s_align_num    <= 29;
            --elsif(i_cmp_busy(30) = '0') then
            --   s_align_num    <= 30;
            --elsif(i_cmp_busy(31) = '0') then
            --   s_align_num    <= 31;
            --elsif(i_cmp_busy(32) = '0') then
            --   s_align_num    <= 32;
            --elsif(i_cmp_busy(33) = '0') then
            --   s_align_num    <= 33;
            --elsif(i_cmp_busy(34) = '0') then
            --   s_align_num    <= 34;
            --elsif(i_cmp_busy(35) = '0') then
            --   s_align_num    <= 35;
            --elsif(i_cmp_busy(36) = '0') then
            --   s_align_num    <= 36;
            --elsif(i_cmp_busy(37) = '0') then
            --   s_align_num    <= 37;
            --elsif(i_cmp_busy(38) = '0') then
            --   s_align_num    <= 38;
            --elsif(i_cmp_busy(39) = '0') then
            --   s_align_num    <= 39;
            --elsif(i_cmp_busy(40) = '0') then
            --   s_align_num    <= 40;
            --elsif(i_cmp_busy(41) = '0') then
            --   s_align_num    <= 41;
            --elsif(i_cmp_busy(42) = '0') then
            --   s_align_num    <= 42;
            --elsif(i_cmp_busy(43) = '0') then
            --   s_align_num    <= 43;
            --elsif(i_cmp_busy(44) = '0') then
            --   s_align_num    <= 44;
            --elsif(i_cmp_busy(45) = '0') then
            --   s_align_num    <= 45;
            --elsif(i_cmp_busy(46) = '0') then
            --   s_align_num    <= 46;
            --elsif(i_cmp_busy(47) = '0') then
            --   s_align_num    <= 47;
            --elsif(i_cmp_busy(48) = '0') then
            --   s_align_num    <= 48;
            --elsif(i_cmp_busy(49) = '0') then
            --   s_align_num    <= 49;
            --elsif(i_cmp_busy(50) = '0') then
            --   s_align_num    <= 50;
            --elsif(i_cmp_busy(51) = '0') then
            --   s_align_num    <= 51;
            --elsif(i_cmp_busy(52) = '0') then
            --   s_align_num    <= 52;
            --elsif(i_cmp_busy(53) = '0') then
            --   s_align_num    <= 53;
            --elsif(i_cmp_busy(54) = '0') then
            --   s_align_num    <= 54;
            --elsif(i_cmp_busy(55) = '0') then
            --   s_align_num    <= 55;
            --elsif(i_cmp_busy(56) = '0') then
            --   s_align_num    <= 56;
            --elsif(i_cmp_busy(57) = '0') then
            --   s_align_num    <= 57;
            --elsif(i_cmp_busy(58) = '0') then
            --   s_align_num    <= 58;
            --elsif(i_cmp_busy(59) = '0') then
            --   s_align_num    <= 59;
            else
               o_idle_aligner <= '0';
               state          <= st_idle;
            end if;
               
         --============================================================================================================================================================================== 
         when st_process =>
            
            state  <= st_process;
            if (i_data_valid = '1') then
               o_idle_aligner <= '0';
               o_wr_data      <= i_data_out;
               case i_seq_type is
               when "01" =>
                  case s_cntr is
                  when 0 => -- ID
                     s_cntr      <= 1;
                     o_wr_en_ptr <= '1';
                     o_wr_en_txt <= '1';
                     o_wr_addr   <= (others => '0');
                  when 1 => -- PTRN Len
                     s_cntr      <= 2;
                     o_wr_en_ptr <= '1';
                     o_wr_addr   <= (0 => '1', others => '0');
                  when others => -- TXT Len
                     s_cntr      <= 0;
                     o_wr_en_txt <= '1';
                     o_wr_addr   <= (0 => '1', others => '0');
                  end case;
               when "10" => -- PTRN sequence
                  o_wr_en_ptr <= '1';      
                  o_wr_addr   <= o_wr_addr + 1;   
                  s_change    <= '1';
               when others => --X"11" TEXT sequence
                  s_last <= '1';
                  o_wr_en_txt <= '1';
                  if (s_change = '1') then
                     s_change <= '0';
                     o_wr_addr<= (1 => '1', others => '0');
                  else
                     o_wr_addr<= o_wr_addr + 1;    
                  end if;
               end case;
            elsif (s_last = '1' and i_seq_type = "00") then
               s_last <= '0';
			   o_has_N_or_large         <= i_has_N_or_large;
               o_start_cmp(s_align_num) <= '1';
               state  <= st_wait;
            end if;
               
         when st_wait =>   
            state  <= st_idle;   
               
         when others =>
            null;

         end case;

      end if;
   end process; 
     
      
end data_distributor;         
