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

entity collector is
   port (
      i_clk                : in        std_logic; 
      i_rst_n              : in        std_logic; 
      i_busy               : in        Array_1bit;
      o_data_read          : buffer    Array_1bit;
      i_input_data_finished: in        std_logic;
      i_distance           : in        Array_distance;
      i_k_max              : in        Array_distance;
      i_BT_valid           : in        Array_1bit;
      i_BT_Data            : in        Array_BT_data;
      i_complete           : in        Array_4bit;
      i_dist_valid         : in        Array_1bit;
      i_seq_ID             : in        Array_ID;
      o_fifo_wr_rq         : buffer    std_logic;
      o_fifo_Din           : out       std_logic_vector(1023 downto 0);
      o_finished           : out       std_logic;
      o_return_data_size   : out       std_logic_vector(63 downto 0);
      i_fifo_Data_cnt      : in        std_logic_vector(9 downto 0);
      i_out_fifo_full      : in        std_logic;
      i_out_fifo_empty     : in        std_logic;
      i_blocked_time       : in        Array_64bit;
      i_CPU_not_ready      : in        std_logic_vector(63 downto 0)
   );
end collector;

architecture collector of collector is
   function OR_BITS (X : Array_1bit) return std_logic is
     variable TMP : std_logic := '0';
   begin
     for J in X'range loop
       TMP := TMP or X(J);
     end loop; 
     return TMP;
   end OR_BITS;

   function AND_BITS (X : Array_1bit) return std_logic is
     variable TMP : std_logic := '1';
   begin
     for J in X'range loop
       TMP := TMP and X(J);
     end loop; 
     return TMP;
   end AND_BITS;

   signal s_start_monitoring : std_logic;

   signal s_cntr         : integer range 0 to 15;
   signal s_priority     : integer range 0 to 15;
   signal s_data_cntr    : std_logic_vector(63 downto 0);
   signal s_busy_all     : std_logic;
   signal s_data_read_all: std_logic;
   signal s_Data_f0      : Array_BT_data;
   signal s_Data_f1      : Array_BT_data;
   signal s_Data_f2      : Array_BT_data;
   signal s_Data_f3      : Array_BT_data;
   signal s_Data_f_last  : Array_64bit;
   signal s_cntr_BT      : Array_24bit;
   signal s_Data_f       : Array_1024bit;
   signal s_valid_f      : Array_1bit;
   signal s_valid_m      : Array_1bit;
   signal s_dist_valid   : Array_1bit;
   signal s_busy         : Array_1bit;
   signal s_free_space   : Array_cntr7;
   constant c_padding    : integer := 0;

  
    
begin
           
   GEN_REG: 
   for i in 0 to c_aligners_num-1 generate
      s_Data_f(i)    <= s_Data_f0(i) & s_Data_f1(i) & s_Data_f2(i) & s_Data_f_last(i);
      o_data_read(i) <= not s_valid_f(i);
   end generate GEN_REG;
   
   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         o_fifo_wr_rq          <= '0';
         o_finished            <= '0';
         o_fifo_Din            <= (others => '0');
         s_cntr                <= 0;
         s_cntr_BT             <= (others => (others => '0'));
         s_priority            <= 0;
         s_data_cntr           <= (others => '0');
         o_return_data_size    <= (others => '0');
         s_Data_f0             <= (others => (others => '0'));
         s_Data_f1             <= (others => (others => '0'));
         s_Data_f2             <= (others => (others => '0'));
         s_Data_f3             <= (others => (others => '0'));
         s_Data_f_last         <= (others => (others => '0'));
         s_valid_f             <= (others => '0');
         s_valid_m             <= (others => '0');
         s_free_space          <= (others => 0);
         s_dist_valid          <= (others => '0');
         s_busy                <= (others => '0'); 

      elsif(rising_edge(i_clk)) then
         
         for i in 0 to c_aligners_num-1 loop
            									
            if (i_BT_valid(i) = '1') then
			   s_Data_f_last(i)     <= X"00" & s_cntr_BT(i) & i_seq_ID(i)((8*4)-1 downto 0);

               case s_free_space(i) is
               when 0 =>
                  s_free_space(i)   <= 1;
                  s_Data_f0(i)      <= i_BT_Data(i);
               when 1 =>
                  s_free_space(i)   <= 2;
                  s_Data_f1(i)      <= i_BT_Data(i);               
               when others =>
                  s_free_space(i)   <= 0;
                  s_Data_f2(i)      <= i_BT_Data(i);
                  s_valid_f(i)      <= '1';
				  s_cntr_BT(i)      <= s_cntr_BT(i) + 1;
               end case;
            end if;
					
			if (i_dist_valid(i) = '1') then
				s_free_space(i)      <= 0;
				s_valid_f(i)         <= '1';
				s_cntr_BT(i) 		 <= (others => '0');
				s_Data_f_last(i)     <= conv_std_logic_vector(s_free_space(i),4) & i_complete(i)(1 downto 0) & "01" & s_cntr_BT(i) & i_seq_ID(i)((8*4)-1 downto 0);
			end if; 
		         
         end loop;
            
         o_fifo_wr_rq <= '1';
            
		   if (i_fifo_Data_cnt <= 500) then
           	if (s_valid_f(0) = '1') then
           	   s_valid_f(0)  <= '0'; 
           	   o_fifo_Din    <= s_Data_f(0);
           	elsif (s_valid_f(1) = '1') then
           	   s_valid_f(1)  <= '0'; 
           	   o_fifo_Din    <= s_Data_f(1);
           	--elsif (s_valid_f(2) = '1') then
           	--   s_valid_f(2)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(2);
           	--elsif (s_valid_f(3) = '1') then
           	--   s_valid_f(3)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(3); 
           	--elsif (s_valid_f(4) = '1') then
           	--   s_valid_f(4)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(4);  
           	--elsif (s_valid_f(5) = '1') then
           	--   s_valid_f(5)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(5);
           	--elsif (s_valid_f(6) = '1') then
           	--   s_valid_f(6)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(6); 
           	--elsif (s_valid_f(7) = '1') then
           	--   s_valid_f(7)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(7);
           	--elsif (s_valid_f(8) = '1') then
           	--   s_valid_f(8)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(8);
           	--elsif (s_valid_f(9) = '1') then
           	--   s_valid_f(9)  <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(9);
           	--elsif (s_valid_f(10) = '1') then
           	--   s_valid_f(10) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(10); 
           	--elsif (s_valid_f(11) = '1') then
           	--   s_valid_f(11) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(11);
           	--elsif (s_valid_f(12) = '1') then
           	--   s_valid_f(12) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(12); 
           	--elsif (s_valid_f(13) = '1') then
           	--   s_valid_f(13) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(13);
           	--elsif (s_valid_f(14) = '1') then
           	--   s_valid_f(14) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(14);
           	--elsif (s_valid_f(15) = '1') then
           	--   s_valid_f(15) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(15);
           	--elsif (s_valid_f(16) = '1') then
           	--   s_valid_f(16) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(16);
           	--elsif (s_valid_f(17) = '1') then
           	--   s_valid_f(17) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(17);
           	--elsif (s_valid_f(18) = '1') then
           	--   s_valid_f(18) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(18);
           	--elsif (s_valid_f(19) = '1') then
           	--   s_valid_f(19) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(19);
           	--elsif (s_valid_f(20) = '1') then
           	--   s_valid_f(20) <= '0'; 
           	--   o_fifo_Din    <= s_Data_f(20);
           	else
           	   o_fifo_wr_rq  <= '0';    
           	end if;
		 else
		    o_fifo_wr_rq  <= '0';
		 end if;

			  
         
        if (o_fifo_wr_rq = '1') then
           s_data_cntr <= s_data_cntr + 1;
        end if;      

                     
        case s_cntr is
        when 0 =>
           if (i_input_data_finished = '1') then
              s_cntr   <= 1;
           end if;
        when 1 =>
           if (s_busy_all = '0') then
              s_cntr   <= 2;
           end if;  
        when 2 => 
           s_cntr   <= 3; 
        when 3 =>
           if (s_data_read_all = '0') then
              s_cntr   <= 4;
           end if;
        when 4 =>
           s_cntr   <= 5;
        when 5 =>
           s_cntr   <= 6;
        when 6 =>
           s_cntr   <= 7;
        when 7 =>
           s_cntr   <= 8;
        when others => --8
           if (s_busy_all = '0' and s_data_read_all = '0') then
              o_finished         <= '1';
              o_return_data_size <= s_data_cntr;
           else
              s_cntr   <=  0;
           end if;
        end case;               
         
       			  
      end if;
   end process; 		
			 
   s_busy_all        <= OR_BITS(i_busy);      
   s_data_read_all   <= OR_BITS(s_valid_f);         
         
end collector;         