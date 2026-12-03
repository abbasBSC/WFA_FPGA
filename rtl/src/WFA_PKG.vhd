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
use IEEE.math_real.all;

package WFA_PKG is

   constant c_max_seq_len     		: integer := 16000; --16K, 
   constant c_xor_len         		: integer := 16;
   constant c_k_num           		: integer := c_max_seq_len/c_xor_len;
   constant c_aligners_num       		: integer := 2; -- if you change this you also need to modify "if statement" in "collecor" module line 149 and in "data_disrtibutor" module line 79
	
   constant c_comp_num        		: integer := 64;
   constant c_k_range         		: integer := 4096; -- should be divisible by c_comp_num. 4096 means 10% difference (1K) between a pair of 10K length sequences
   constant c_idx_0_lcl_pos   		: integer := -(((c_k_range/c_comp_num)*c_comp_num)-c_k_range);
		
   -- WaveFronts RAMs		
   constant c_WF_Clm_Size     		: integer := (c_k_range*2);
   constant c_WF_ClmSec_Size  		: integer := c_WF_Clm_Size/c_comp_num;
   
   constant C_Wavefronts_RAM_Width  : integer := integer(ceil(log2(real(c_max_seq_len))))+1; --bits needed to store c_max_seq_len + 1bit for sign 
   constant C_MWavefront_RAM_DEPTH  : integer := c_WF_ClmSec_Size*5;
   constant C_IDWavefront_RAM_DEPTH : integer := c_WF_ClmSec_Size*2;
   constant C_M_WF_RAM_ADDR_Width   : integer := integer(ceil(log2(real(C_MWavefront_RAM_DEPTH ))));
   constant C_ID_WF_RAM_ADDR_Width  : integer := integer(ceil(log2(real(C_IDWavefront_RAM_DEPTH))));
          
   -- Sequence RAMs
   constant C_Seq_RAM_Width         : integer := c_xor_len*2; -- 32
   constant C_Seq_RAM_DEPTH         : integer := 1024; --c_max_seq_len/c_xor_len
   constant C_Seq_RAM_ADDR_Width    : integer := integer(ceil(log2(real(C_Seq_RAM_DEPTH ))));


   type Array_Mers_k       is array (0 to  c_k_num+3) of std_logic_vector(c_xor_len*2-1 downto 0);
   type Array_1bit         is array (0 to (c_aligners_num-1)) of std_logic;
   type Array_ID           is array (0 to (c_aligners_num-1)) of std_logic_vector((8*8)-1 downto 0);
   type Array_distance     is array (0 to (c_aligners_num-1)) of integer range 0 to c_max_seq_len;
   type Array_1024bit      is array (0 to (c_aligners_num-1)) of std_logic_vector(1023 downto 0);
   type Array_128bit       is array (0 to (c_aligners_num-1)) of std_logic_vector(127 downto 0);
   type Array_64bit        is array (0 to (c_aligners_num-1)) of std_logic_vector(63 downto 0);
   type Array_32bit        is array (0 to (c_aligners_num-1)) of std_logic_vector(31 downto 0);
   type Array_24bit        is array (0 to (c_aligners_num-1)) of std_logic_vector(23 downto 0);
   type Array_4bit         is array (0 to (c_aligners_num-1)) of std_logic_vector(3 downto 0);
   type Array_cntr7        is array (0 to (c_aligners_num-1)) of integer range 0 to 7;
   type Array_BT_data      is array (0 to (c_aligners_num-1)) of std_logic_vector(5*c_comp_num-1 downto 0);

   type Array_Ram_addr     is array (0 to c_comp_num-1) of std_logic_vector(C_Seq_RAM_ADDR_Width-1 downto 0);
   type Array_Ram_addr_M   is array (0 to c_comp_num-1) of std_logic_vector(C_M_WF_RAM_ADDR_Width-1 downto 0);
   type Array_Ram_addr_ID  is array (0 to c_comp_num-1) of std_logic_vector(C_ID_WF_RAM_ADDR_Width-1 downto 0);
   type Array_Ram_Data     is array (0 to c_comp_num-1) of std_logic_vector(C_Seq_RAM_Width-1 downto 0);
   type Array_Ram_Data_WF  is array (0 to c_comp_num-1) of std_logic_vector(C_Wavefronts_RAM_Width-1 downto 0);
   type Array_Ram_Data_WF2  is array (0 to c_comp_num-1) of std_logic_vector(2*C_Wavefronts_RAM_Width-1 downto 0);

   type Array_Offset_comp  is array (0 to c_comp_num-1) of integer range -c_max_seq_len to c_max_seq_len;
   type Array_Offset_comp2 is array (0 to c_comp_num+1) of integer range -c_max_seq_len to c_max_seq_len;
   type Array_Offset       is array (-c_k_range-1 to c_k_range+1) of integer range -c_max_seq_len to c_max_seq_len;

   type Array_busy         is array (-c_k_range to c_k_range) of std_logic;
   type Array_busy_comp    is array (0 to c_comp_num-1) of std_logic;


end WFA_PKG;