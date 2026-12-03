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

entity affine_gap_compute is
   port (
      i_clk             : in     std_logic; 
      i_rst_n           : in     std_logic; 
      s_k               : in     integer range -c_k_range to c_k_range;
      i_m_wavefront_g   : in     Array_Offset_comp2;
      i_m_wavefront_m   : in     Array_Offset_comp2;
      i_d_wavefront     : in     Array_Offset_comp2;
      i_i_wavefront     : in     Array_Offset_comp2;
      o_m_wavefront     : out    Array_Offset_comp ;
      o_d_wavefront     : out    Array_Offset_comp ;
      o_i_wavefront     : out    Array_Offset_comp ;
      o_m_bt            : out    std_logic_vector(5*c_comp_num-1 downto 0)
   );
end affine_gap_compute;

architecture affine_gap_compute of affine_gap_compute is
   
begin

   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         
         o_m_wavefront     <= (others => -c_max_seq_len); 
         o_i_wavefront     <= (others => -c_max_seq_len ); 
         o_d_wavefront     <= (others => -c_max_seq_len ); 
         o_m_bt            <= ((others => '0'));
   
      elsif(rising_edge(i_clk)) then
         o_i_wavefront     <= (others => -c_max_seq_len); 
         o_d_wavefront     <= (others => -c_max_seq_len); 
         
         for k in 1 to c_comp_num loop

            --Compute D-WaveFront
            if (i_m_wavefront_g(k+1) > i_d_wavefront(k+1)) then
               o_d_wavefront(k-1)         <= i_m_wavefront_g(k+1); 
               o_m_bt((k-1)+3*c_comp_num) <=  '0';
            else
               o_d_wavefront(k-1) <= i_d_wavefront(k+1);
               o_m_bt((k-1)+3*c_comp_num) <=  '1';
            end if;

            --Compute I-WaveFront
            if (i_m_wavefront_g(k-1) > i_i_wavefront(k-1)) then
               o_i_wavefront(k-1)         <= i_m_wavefront_g(k-1) + 1;   
               o_m_bt((k-1)+4*c_comp_num) <=  '0';
            else
               o_i_wavefront(k-1)         <= i_i_wavefront(k-1) + 1; 
               o_m_bt((k-1)+4*c_comp_num) <=  '1';
            end if;


            --Compute M-WaveFront               
            if (i_m_wavefront_m(k) + 1   > i_m_wavefront_g(k-1) + 1  and
                i_m_wavefront_m(k) + 1   > i_i_wavefront(k-1)   + 1  and
                i_m_wavefront_m(k) + 1   > i_m_wavefront_g(k+1)      and
                i_m_wavefront_m(k) + 1   > i_d_wavefront(k+1)     )  then
               
               o_m_wavefront(k-1) <= i_m_wavefront_m(k) + 1;  
               o_m_bt(((k-1)*3)+2 downto ((k-1)*3)) <= "100";
               
            elsif (i_m_wavefront_g(k-1) + 1 > i_i_wavefront(k-1) + 1 and
                   i_m_wavefront_g(k-1) + 1 > i_m_wavefront_g(k+1)   and
                   i_m_wavefront_g(k-1) + 1 > i_d_wavefront(k+1)   ) then
                                  
               o_m_wavefront(k-1) <= i_m_wavefront_g(k-1) + 1;
               o_m_bt(((k-1)*3)+2 downto ((k-1)*3)) <=  "101";
               
            elsif (i_i_wavefront(k-1) + 1 > i_m_wavefront_g(k+1)     and
                   i_i_wavefront(k-1) + 1 > i_d_wavefront(k+1)     ) then
            
               o_m_wavefront(k-1) <= i_i_wavefront(k-1) + 1;
               o_m_bt(((k-1)*3)+2 downto ((k-1)*3)) <=  "001";
            
            elsif (i_m_wavefront_g(k+1)   > i_d_wavefront(k+1)     ) then
               
               o_m_wavefront(k-1) <= i_m_wavefront_g(k+1);
               o_m_bt(((k-1)*3)+2 downto ((k-1)*3)) <=  "110";

            else
               
               o_m_wavefront(k-1) <= i_d_wavefront(k+1);
               o_m_bt(((k-1)*3)+2 downto ((k-1)*3)) <=  "010";

            end if;
                     
         end loop;             
      end if;
   end process; 
         

                  
end affine_gap_compute;         