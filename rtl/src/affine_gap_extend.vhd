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

entity affine_gap_extend is
   generic (G_ID : integer range -c_k_range to c_k_range);
   port (
      i_clk                : in        std_logic; 
      i_rst_n              : in        std_logic; 
      i_ptr_RAM_in         : in        std_logic_vector(C_Seq_RAM_Width-1 downto 0);
      i_txt_RAM_in         : in        std_logic_vector(C_Seq_RAM_Width-1 downto 0);
      o_addr_Seq1          : buffer    std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
      o_addr_Seq2          : buffer    std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
      i_text_len           : in        integer range 0 to c_max_seq_len;
      i_pattern_len        : in        integer range 0 to c_max_seq_len;      
      i_start_pos          : in        integer range -c_k_range to c_k_range;
      i_valid              : in        std_logic;
      i_offset             : in        integer range -c_max_seq_len to c_max_seq_len;
      o_New_Offset         : out       integer range -c_max_seq_len to c_max_seq_len;
      o_busy               : out       std_logic;
      o_valid              : out       std_logic
   );
end affine_gap_extend;

architecture affine_gap_extend of affine_gap_extend is
   
   type	States is(st_idle,
                   st_wait_RAM0,
                   st_wait_RAM1,
                   st_wait_RAM2,
                   st_compare
                  );
                  

   signal state            : States;   
   signal s_comp           : std_logic_vector((c_xor_len*2)-1 downto 0);    
   signal s_comp_in1       : std_logic_vector((c_xor_len*2)-1 downto 0);    
   signal s_comp_in2       : std_logic_vector((c_xor_len*2)-1 downto 0);    
   signal s_cntr           : integer range 0 to c_max_seq_len+c_xor_len;
   signal s_indx           : integer range 0 to c_k_num;
   signal s_busy           : std_logic;
   signal s_old_offset     : integer range -c_max_seq_len to c_max_seq_len;
   signal s_max_match      : integer range 0 to c_max_seq_len;
   signal s_pos1           : integer range -c_max_seq_len to c_max_seq_len;
   signal s_pos2           : integer range -c_max_seq_len to c_max_seq_len;
   signal s_pos1_c         : integer range 0 to c_k_num;
   signal s_pos1_f         : integer range 0 to c_xor_len-1;
   signal s_pos2_c         : integer range 0 to c_k_num;
   signal s_pos2_f         : integer range 0 to c_xor_len-1;
   signal s_Match_Num      : integer range 0 to c_max_seq_len;
   signal s_match          : integer range 0 to c_xor_len;
   signal s_Seq_1A         : std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   signal s_Seq_1B         : std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   signal s_Seq_2A         : std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   signal s_Seq_2B         : std_logic_vector(C_Seq_RAM_Width-1 downto 0);

begin

     s_pos1   <= i_offset;                                                                
     s_Pos2   <= i_offset - (G_ID + i_start_pos);
   
   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         s_cntr          <= 0;
         s_indx          <= 1;
         s_max_match     <= 0;
         s_old_offset    <= 0;
         s_pos1_c        <= 0;
         s_pos1_f        <= 0;
         s_pos2_c        <= 0;
         s_pos2_f        <= 0;
         s_Match_Num     <= 0;
         o_New_Offset    <= 0;
         o_busy          <= '0';
         o_valid         <= '0';
         state           <= st_idle;
         s_Seq_1A        <= (others => '0');
         s_Seq_1B        <= (others => '0');
         s_Seq_2A        <= (others => '0');
         s_Seq_2B        <= (others => '0');
         o_addr_Seq1     <= (others => '0');
         o_addr_Seq2     <= (others => '0');
      elsif(rising_edge(i_clk)) then
         
         o_valid  <= '0';

         case state is
         when st_idle =>
            state <= st_idle;
            if (i_valid = '1') then
               if (s_pos1 >= 0 and s_pos2 >= 0 and s_pos1 < i_text_len and s_pos2 < i_pattern_len) then
                  s_old_offset <= i_offset;
                  o_addr_Seq1  <= conv_std_logic_vector(s_pos1/c_xor_len + 2, C_Seq_RAM_ADDR_Width); -- read data start @ addr 2
                  o_addr_Seq2  <= conv_std_logic_vector(s_pos2/c_xor_len + 2, C_Seq_RAM_ADDR_Width);
                  s_pos1_f     <= s_pos1 - (s_pos1/c_xor_len) * c_xor_len;
                  s_pos2_f     <= s_pos2 - (s_pos2/c_xor_len) * c_xor_len;
                  o_busy       <= '1';
                  if(i_text_len - s_pos1 < i_pattern_len - s_pos2) then
                     s_max_match  <= i_text_len - s_pos1;
                  else
                     s_max_match  <= i_pattern_len - s_pos2;
                  end if;
                  state <= st_wait_RAM0;
               else
                  --s_Match_Num  <= 0;
                  s_max_match  <= 0;
                  o_New_Offset <= i_offset;
                  o_valid      <= '1';
                  o_busy       <= '0';
                  s_cntr       <= 0;
                  s_indx       <= 1;
                  s_pos1_c     <= 0;
                  s_pos1_f     <= 0;
                  s_pos2_c     <= 0;
                  s_pos2_f     <= 0;
               end if;
            end if;

         when st_wait_RAM0 =>
            o_addr_Seq1       <= o_addr_Seq1 + 1;
            o_addr_Seq2       <= o_addr_Seq2 + 1;
            state             <= st_wait_RAM1;

         when st_wait_RAM1 =>
            o_addr_Seq1       <= o_addr_Seq1 + 1;
            o_addr_Seq2       <= o_addr_Seq2 + 1;
            s_Seq_1B          <= i_txt_RAM_in;
            s_Seq_2B          <= i_ptr_RAM_in;
            state             <= st_wait_RAM2;

         when st_wait_RAM2 =>
            o_addr_Seq1       <= o_addr_Seq1 + 1;
            o_addr_Seq2       <= o_addr_Seq2 + 1;
            s_Seq_1A          <= s_Seq_1B;
            s_Seq_2A          <= s_Seq_2B;        
            s_Seq_1B          <= i_txt_RAM_in;
            s_Seq_2B          <= i_ptr_RAM_in;
            state             <= st_compare;
               
         when st_compare =>
            o_addr_Seq1       <= o_addr_Seq1 + 1;
            o_addr_Seq2       <= o_addr_Seq2 + 1;
            s_Seq_1A          <= s_Seq_1B;
            s_Seq_2A          <= s_Seq_2B;        
            s_Seq_1B          <= i_txt_RAM_in;
            s_Seq_2B          <= i_ptr_RAM_in;

            state             <= st_idle;
            o_valid           <= '1';
            o_busy            <= '0';
            s_cntr            <=  0 ;

            if (s_match + s_cntr <= s_max_match) then
               o_New_Offset <= s_match + s_cntr + s_old_offset;
            else
               o_New_Offset <= s_max_match + s_old_offset;
            end if;
               
            if (s_match = c_xor_len and s_cntr < s_max_match) then
               s_cntr       <= s_cntr + c_xor_len;
               state        <= st_compare;
               o_valid      <= '0';
               o_busy       <= '1';
            end if;
               
         when others =>
            null;
         end case;
         
      end if;    
   end process; 


   --o_New_Offset <= (s_Match_Num  + s_old_offset) when(s_Match_Num <= s_max_match) else (s_max_match + s_old_offset);
 
   s_comp   <= (s_comp_in1 xor s_comp_in2);  
            
   s_match  <= 0  when (s_comp >= X"40_00_00_00") else      
               1  when (s_comp >= X"10_00_00_00") else
               2  when (s_comp >= X"04_00_00_00") else
               3  when (s_comp >= X"01_00_00_00") else 
               4  when (s_comp >= X"00_40_00_00") else
               5  when (s_comp >= X"00_10_00_00") else
               6  when (s_comp >= X"00_04_00_00") else
               7  when (s_comp >= X"00_01_00_00") else
               8  when (s_comp >= X"00_00_40_00") else
               9  when (s_comp >= X"00_00_10_00") else
               10 when (s_comp >= X"00_00_04_00") else
               11 when (s_comp >= X"00_00_01_00") else
               12 when (s_comp >= X"00_00_00_40") else
               13 when (s_comp >= X"00_00_00_10") else
               14 when (s_comp >= X"00_00_00_04") else
               15 when (s_comp >= X"00_00_00_01") else
					16;   
            
      
   process (s_Seq_1A,s_Seq_1B) is
   begin
      case s_pos1_f is
      when 0 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-0 downto 0);                
      when 1 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-2 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-1);
      when 2 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-4 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-3);
      when 3 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-6 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-5);
      when 4 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-8 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-7);
      when 5 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-10 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-9);
      when 6 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-12 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-11);
      when 7 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-14 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-13);
      when 8 =>   
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-16 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-15);
      when 9 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-18 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-17);
      when 10 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-20 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-19);
      when 11 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-22 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-21);
      when 12 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-24 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-23);
      when 13 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-26 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-25);
      when 14 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-28 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-27);
      when others => --15 =>
         s_comp_in1     <= s_Seq_1A(c_xor_len*2-1-30 downto 0) & s_Seq_1B(c_xor_len*2-1 downto c_xor_len*2-1-29);
      end case;
   end process;
   
   process (s_Seq_2A,s_Seq_2B) is
   begin
      case s_pos2_f is
      when 0 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-0 downto 0);                
      when 1 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-2 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-1);
      when 2 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-4 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-3);
      when 3 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-6 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-5);
      when 4 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-8 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-7);
      when 5 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-10 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-9);
      when 6 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-12 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-11);
      when 7 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-14 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-13);
      when 8 =>   
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-16 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-15);
      when 9 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-18 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-17);
      when 10 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-20 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-19);
      when 11 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-22 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-21);
      when 12 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-24 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-23);
      when 13 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-26 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-25);
      when 14 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-28 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-27);
      when others => --15 =>
         s_comp_in2     <= s_Seq_2A(c_xor_len*2-1-30 downto 0) & s_Seq_2B(c_xor_len*2-1 downto c_xor_len*2-1-29);
      end case;
   end process;
                  

                               
end affine_gap_extend;         