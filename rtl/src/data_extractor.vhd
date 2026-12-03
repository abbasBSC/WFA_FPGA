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

entity data_extractor is
   port (
      i_clk                   : in        std_logic; 
      i_rst_n                 : in        std_logic; 
      i_fifo_empty            : in        std_logic; 
      o_fifo_rd_rq            : buffer    std_logic; 
      i_fifo_Dout             : in        std_logic_vector(1023 downto 0); 
      i_start                 : in        std_logic; 
      i_read_done             : in        std_logic;
      o_end_of_file           : out       std_logic;
      o_state_is_idle         : out       std_logic;
      i_max_ptrn_len          : in        std_logic_vector(31 downto 0);
      i_max_text_len          : in        std_logic_vector(31 downto 0);
      i_idle_aligner          : in        std_logic; 
      o_seq_type              : buffer    std_logic_vector( 1 downto 0);
      o_data_valid            : out       std_logic;
      o_data_out              : out       std_logic_vector(C_Seq_RAM_Width-1 downto 0);
      o_has_N_or_large        : out       std_logic
      --i_output_fifo_Data_cnt  : in        std_logic_vector(8 downto 0)
   );
end data_extractor;

architecture data_extractor of data_extractor is

   function MAPPER (Seq : std_logic_vector(127 downto 0)) return std_logic_vector is
      variable Seq_Map : std_logic_vector(32 downto 0) := (others => '0');
   begin
      for i in 0 to 15 loop
         case Seq((i+1)*8-1 downto (i+1)*8-8) is
         when X"41" => --65   => -- A
            Seq_Map(32-i*2-1 downto 32-i*2-2) := "00";
         when X"43" => --67   => -- C
            Seq_Map(32-i*2-1 downto 32-i*2-2) := "01";
         when X"47" => --71   => -- G
            Seq_Map(32-i*2-1 downto 32-i*2-2) := "10";  
         when others => --X"54" => -- 84 => -- T
			Seq_Map(32-i*2-1 downto 32-i*2-2) := "11";
			if (Seq((i+1)*8-1 downto (i+1)*8-8) = X"4E") then -- 78 => N
				Seq_Map(32) := '1';
			end if;
         end case; 
      end loop; 
   return Seq_Map;
   end MAPPER;

                      
	type	States is(st_idle,
                   st_process,
                   st_w1,
                   st_w2,
                   st_w3,
                   st_finish,
                   st_assigner
                  );

	type	read_packet_states is(
				   st_rp_ID,
				   st_rp_text_len,
				   st_rp_ptrn_len,
				   st_rp_text_seq,
				   st_rp_ptrn_seq,
				   st_rp_text_throwaway,
				   st_rp_ptrn_throwaway,
		           st_rp_throwallaway
                  );



   signal state            : States;                       
   signal read_packet_state: read_packet_states;                       
   signal s_fifo_rd_rq     : std_logic;                                          
   --signal s_data_cntr      : integer range 0 to 7;
   signal pack128_num      : integer range 0 to 7;
   signal s_start          : std_logic;
   signal s_data_valid     : std_logic;
   signal s_cancel_valid   : std_logic;
   signal s_has_N_or_large : std_logic;

   signal s_ptr_cnt        : std_logic_vector(8*4-1   downto 0);
   signal s_txt_cnt        : std_logic_vector(8*4-1   downto 0);
   signal s_ptrn_len       : std_logic_vector(8*4-1   downto 0);
   signal s_text_len       : std_logic_vector(8*4-1   downto 0);

   signal s_sec_fifo_0     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_1     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_2     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_3     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_4     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_5     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_6     : std_logic_vector(127 downto 0);
   signal s_sec_fifo_7     : std_logic_vector(127 downto 0);
   
   signal s_max_ptrn_len   : std_logic_vector(31 downto 0);
   signal s_max_text_len   : std_logic_vector(31 downto 0);

   
begin
 
   o_fifo_rd_rq   <= s_fifo_rd_rq and not i_fifo_empty; 
           
   process(i_clk, i_rst_n) is
   begin
      
      if(i_rst_n = '0') then
         
         read_packet_state <= st_rp_ID;
         state             <= st_idle;
         o_state_is_idle   <= '1';  
         s_start           <= '0';
         s_fifo_rd_rq      <= '0';
         o_end_of_file     <= '0';

         o_data_out        <= (others => '0'); 
         o_seq_type        <= "00"; 
         s_data_valid      <= '0';
         o_has_N_or_large  <= '0';
         s_has_N_or_large  <= '0';
         s_cancel_valid    <= '0';
         s_ptr_cnt         <= (others => '0');
         s_txt_cnt         <= (others => '0');
         s_ptrn_len        <= (others => '0');
         s_text_len        <= (others => '0');
         s_max_ptrn_len    <= (others => '0');
         s_max_text_len    <= (others => '0');
                                   
      elsif(rising_edge(i_clk)) then
         
         s_data_valid <= '0';
                     
         case state is
            
         when st_idle =>  
            o_state_is_idle      <= '1';  
            if (i_start = '1' and s_start = '0') then 
               state             <= st_w1;
               s_start           <= '1';       
               --s_fifo_rd_rq      <= '1';      
               o_end_of_file     <= '0';
               o_state_is_idle   <= '0';

			   if (i_max_ptrn_len < 128 or i_max_ptrn_len > c_max_seq_len) then
				   s_max_ptrn_len <= conv_std_logic_vector(c_max_seq_len,32);
			   else
				   s_max_ptrn_len <= i_max_ptrn_len;
			   end if;
				   
			   if (i_max_text_len < 128 or i_max_text_len > c_max_seq_len) then
				   s_max_text_len <= conv_std_logic_vector(c_max_seq_len,32);
			   else
				   s_max_text_len <= i_max_text_len;
			   end if;

            end if;
               
         --============================================================================================================================================================================== 
         when st_w1 =>
            if (i_fifo_empty = '0') then
               state  <= st_w2; 
            end if;
               
         when st_w2 =>
            if (i_idle_aligner = '1') then
               state  <= st_w3; 
            end if;
               
         when st_w3 => 
            state  <= st_process; 
               
         when st_process =>
            
			if(s_has_N_or_large = '1') then
				o_has_N_or_large <= '1';
			end if;
			if(o_seq_type = "00") then
				s_has_N_or_large 	<= '0';
				o_has_N_or_large 	<= '0';
			end if;
				
            if (o_fifo_rd_rq = '1' or (s_fifo_rd_rq = '0' and i_fifo_empty = '0')) then 
                      
               s_fifo_rd_rq   <= '0';      
               s_data_valid   <= '1';
                     
               case read_packet_state is
               when st_rp_ID  =>
                  read_packet_state <= st_rp_ptrn_len;
                  o_seq_type  <= "01";
                  s_ptr_cnt   <= (others => '0');
                  s_txt_cnt   <= (others => '0');
                  o_data_out  <= i_fifo_Dout(31 downto 0);  
                  if (i_fifo_Dout(31 downto 0) = 0) then
                     s_cancel_valid <= '1';
                  end if;
              
               when st_rp_ptrn_len =>
                  read_packet_state <= st_rp_text_len;
                  o_seq_type  	<= "01";
                  o_data_out  	<= i_fifo_Dout(64*8+32-1 downto 64*8);
                  s_ptrn_len  	<= i_fifo_Dout(64*8+32-1 downto 64*8);
                  s_fifo_rd_rq	<= '1';
				   if(i_fifo_Dout(64*8+32-1 downto 64*8) > s_max_ptrn_len) then
					   s_has_N_or_large  <= '1';
					   read_packet_state <= st_rp_throwallaway;
				   end if;
                      
               when st_rp_text_len =>
                  read_packet_state <= st_rp_ptrn_seq;
                  o_seq_type     <= "01";
                  o_data_out     <= i_fifo_Dout((64+32)*8+32-1 downto (64+32)*8);
                  s_text_len     <= i_fifo_Dout((64+32)*8+32-1 downto (64+32)*8);
                  pack128_num    <= 0;
				  if(i_fifo_Dout((64+32)*8+32-1 downto (64+32)*8) > s_max_text_len) then
					   s_has_N_or_large  <= '1';
					   read_packet_state <= st_rp_throwallaway;
				  end if;

               when st_rp_ptrn_seq =>
                  o_seq_type     <= "10";
                  pack128_num    <= pack128_num+1;
                  s_ptr_cnt      <= s_ptr_cnt+16;
                  case pack128_num is
                  when 0 =>
                      o_data_out   <= MAPPER(s_sec_fifo_0)(31 downto 0);				
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_0)(32);
                  when 1 =>
                      o_data_out   <= MAPPER(s_sec_fifo_1)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_1)(32);
                  when 2 =>
                      o_data_out   <= MAPPER(s_sec_fifo_2)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_2)(32);
                  when 3 =>
                      o_data_out   <= MAPPER(s_sec_fifo_3)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_3)(32);
                  when 4 =>
                      o_data_out   <= MAPPER(s_sec_fifo_4)(31 downto 0);		
				  	  s_has_N_or_large  <= MAPPER(s_sec_fifo_4)(32);
                  when 5 =>
                      o_data_out   <= MAPPER(s_sec_fifo_5)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_5)(32);
                  when 6 =>
                      o_data_out   <= MAPPER(s_sec_fifo_6)(31 downto 0);		
				 	  s_has_N_or_large  <= MAPPER(s_sec_fifo_6)(32);
                      s_fifo_rd_rq      <= '1';
                  when others =>
                      o_data_out  		<= MAPPER(s_sec_fifo_7)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_7)(32);
                      pack128_num 		<= 0;
                      if (s_ptr_cnt+16 = s_max_ptrn_len) then
                         read_packet_state  <= st_rp_text_seq;
                      elsif (s_ptr_cnt+16 < s_ptrn_len) then
                         read_packet_state  <= st_rp_ptrn_seq;
					       else
						       read_packet_state  <= st_rp_ptrn_throwaway;
                         s_fifo_rd_rq       <= '1';
                      end if;	
					  if(s_has_N_or_large = '1') then
					  	 read_packet_state <= st_rp_throwallaway;
				  	  end if;
                  end case;
					  
                when st_rp_text_seq =>
                  o_seq_type     <= "11";
                  pack128_num    <= pack128_num+1;
                  s_txt_cnt      <= s_txt_cnt+16;
                  case pack128_num is
                  when 0 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_0)(31 downto 0);				
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_0)(32);
                  when 1 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_1)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_1)(32);
                  when 2 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_2)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_2)(32);
                  when 3 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_3)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_3)(32);
                  when 4 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_4)(31 downto 0);		
				  	  s_has_N_or_large  <= MAPPER(s_sec_fifo_4)(32);
                  when 5 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_5)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_5)(32);
                  when 6 =>
                      o_data_out  		<= MAPPER(s_sec_fifo_6)(31 downto 0);		
				 	  s_has_N_or_large  <= MAPPER(s_sec_fifo_6)(32);
                      s_fifo_rd_rq		<= '1';
                  when others =>
                      o_data_out  		<= MAPPER(s_sec_fifo_7)(31 downto 0);		
					  s_has_N_or_large  <= MAPPER(s_sec_fifo_7)(32);
                      pack128_num 		<= 0;
                      if (s_txt_cnt+16 = s_max_text_len) then
						 read_packet_state  <= st_rp_ID;    
                         state        	    <= st_assigner;
					  elsif (s_txt_cnt+16 < s_text_len) then
                         read_packet_state  <= st_rp_text_seq;
                      else
						 read_packet_state  <= st_rp_text_throwaway;
						 s_fifo_rd_rq		<= '1';
                      end if;
					  if(s_has_N_or_large = '1') then
					  	 read_packet_state <= st_rp_throwallaway;
				  	  end if;
                  end case; 

					  
				when st_rp_ptrn_throwaway =>
				  if (s_ptr_cnt+128 = s_max_ptrn_len) then
                  	read_packet_state 	<= st_rp_text_seq;
                  else
					s_fifo_rd_rq        <= '1';
					s_ptr_cnt           <= s_ptr_cnt+128;
                  	read_packet_state 	<= st_rp_ptrn_throwaway;
                  end if;
						  
				when st_rp_text_throwaway =>
				  if (s_txt_cnt+128 = s_max_text_len) then
					read_packet_state   <= st_rp_ID;    
                    state        	    <= st_assigner;
                  else
					s_fifo_rd_rq        <= '1';
					s_txt_cnt           <= s_txt_cnt+128;
                  	read_packet_state 	<= st_rp_text_throwaway;
                  end if;
				
				when st_rp_throwallaway =>
				  s_fifo_rd_rq          <= '1';
				  if (s_txt_cnt = s_max_text_len and s_ptr_cnt = s_max_ptrn_len) then
					read_packet_state   <= st_rp_ID;    
                    state        	    <= st_assigner;
                    s_fifo_rd_rq        <= '0';
                  end if;
				  if(s_ptr_cnt < s_max_ptrn_len) then
				  	s_ptr_cnt           <= s_ptr_cnt+128;
                    o_seq_type          <= "10";
				  else
                    s_txt_cnt           <= s_txt_cnt+128;
                    o_seq_type          <= "11";
				  end if;
					  
				when others =>
				  null;
					  
                end case;
            end if;
               
            if (i_fifo_empty = '1' and i_read_done = '1') then   
               state    <= st_finish;
            end if;

         --==============================================================================================================================================================================          
         when st_assigner =>
            s_cancel_valid <= '0';
            o_seq_type     <= "00";
            --if (i_output_fifo_Data_cnt < 212 and i_idle_aligner = '1') then
            if (i_idle_aligner = '1') then
               if (i_fifo_empty = '1' and i_read_done = '1') then   
                  state    <= st_finish;
               else
                  state    <= st_process;
               end if;
               --s_fifo_rd_rq      <= '1';
            else
               state       <= st_assigner;
               --s_fifo_rd_rq      <= '0';
            end if;
               
         --==============================================================================================================================================================================        
         when st_finish => 
               o_end_of_file      <= '1'; 
               s_fifo_rd_rq       <= '0';      
               state              <= st_idle;

         --==============================================================================================================================================================================          
         when others =>
            null;

         end case;

      end if;
   end process; 
    
   o_data_valid <= s_data_valid and not s_cancel_valid;
            
   s_sec_fifo_0 <= i_fifo_Dout(1*128-1 downto 0*128);
   s_sec_fifo_1 <= i_fifo_Dout(2*128-1 downto 1*128);
   s_sec_fifo_2 <= i_fifo_Dout(3*128-1 downto 2*128);
   s_sec_fifo_3 <= i_fifo_Dout(4*128-1 downto 3*128);
   s_sec_fifo_4 <= i_fifo_Dout(5*128-1 downto 4*128);
   s_sec_fifo_5 <= i_fifo_Dout(6*128-1 downto 5*128);
   s_sec_fifo_6 <= i_fifo_Dout(7*128-1 downto 6*128);
   s_sec_fifo_7 <= i_fifo_Dout(8*128-1 downto 7*128);    
            
            
end data_extractor;         
