/*
* Copyright 2025 Abbas Haghi <abbas.haghi@bsc.es>
*
* Licensed under the Apache License, Version 2.0 (the "License");
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an "AS IS" BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/


#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include "input_sequences.h"

#define MIN(a,b) (((a)<=(b))?(a):(b))
#define MAX(a,b) (((a)>=(b))?(a):(b))

#define LINE_HEX_CHARS        256  // 128 bytes = 256 hex characters
#define LINE_BYTES            128

void load_reversed_binary_file(const char* filename, uint8_t* buffer, size_t max_size) {
    FILE* fp = fopen(filename, "r");
    if (!fp) {
        perror("Error opening backtrace file");
        return;
    }

    char line[LINE_HEX_CHARS + 2];  // +2 for newline and null terminator
    size_t offset = 0;

    while (fgets(line, sizeof(line), fp)) {
        if (strlen(line) < LINE_HEX_CHARS)
            continue;  // Skip invalid lines

        uint8_t temp[LINE_BYTES];
        for (int i = 0; i < LINE_BYTES; i++) {
            char byte_str[3] = { line[i * 2], line[i * 2 + 1], '\0' };
            temp[i] = (uint8_t)strtoul(byte_str, NULL, 16);
        }

        if (offset + LINE_BYTES > max_size) {
            fprintf(stderr, "Error: Exceeded max buffer size.\n");
            break;
        }

        // Reverse bytes and store in buffer
        for (int i = 0; i < LINE_BYTES; i++) {
            buffer[offset + i] = temp[LINE_BYTES - 1 - i];
        }

        offset += LINE_BYTES;
    }

    fclose(fp);
}

int read_number_from_file(const char *filename) {
    FILE *file = fopen(filename, "r");
    if (file == NULL) {
        perror("Error opening data_size file");
        return -1; // Error code
    }

    int number;
    if (fscanf(file, "%d", &number) != 1) {
        fprintf(stderr, "Error: file does not contain a valid integer\n");
        fclose(file);
        return -1; // Error code
    }

    fclose(file);
    return number;
}

typedef struct {
  char operation;
  int inc_v;
  int inc_h;
} cigar_op_t;

void Recover_Cigar_10K(
    char* pattern,
    char* text,
    uint32_t pattern_len,
    uint32_t text_len,
    char* cigar_compacted,
    char* cigar,
    uint16_t BT_Len){

  int cigar_len = 0;
  int CIGAR_INDX = BT_Len-1;
  int CIGAR_Byte_Counter = 0;
  uint8_t var = 0;
  uint8_t var1 = 0;
  int last_index_flag = 0;
   
  cigar_op_t cigar_op_lut[4] = {
      { .operation = 'X', .inc_v = 1, .inc_h = 1 },
      { .operation = 'I', .inc_v = 0, .inc_h = 1 },
      { .operation = 'D', .inc_v = 1, .inc_h = 0 },
      { .operation = 'E', .inc_v = 0, .inc_h = 0 }
  };

  const uint64_t recover_matches_int[9] = {0, *((uint64_t*)"M"), *((uint64_t*)"MM"),*((uint64_t*)"MMM"),*((uint64_t*)"MMMM"),*((uint64_t*)"MMMMM"),*((uint64_t*)"MMMMMM"),*((uint64_t*)"MMMMMMM"),*((uint64_t*)"MMMMMMMM")};
  int last_opt = 0;
  uint64_t v = 0, h = 0;
	
  switch (cigar_compacted[CIGAR_INDX]){
  case 'X':
	  var = 0;
	  break;
  case 'I':
	  var = 1;
	  break;
  case 'D':
	  var = 2;
	  break;
  case 'E':
	  var = 3;
	  break;
  }
	
  while (v < pattern_len && h < text_len) {
    uint64_t* pattern_blocks = (uint64_t*)(pattern+v);
    uint64_t* text_blocks = (uint64_t*)(text+h);
    uint64_t pattern_block = *pattern_blocks;
    uint64_t text_block = *text_blocks;
    uint64_t cmp = pattern_block ^ text_block;
    while (cmp==0 && (v+8) < pattern_len && (h+8) < text_len) {
      v += 8;
      h += 8;
      *((uint64_t*)cigar) = recover_matches_int[8];
      cigar += 8;
      cigar_len += 8;
      ++pattern_blocks;
      ++text_blocks;
      pattern_block = *pattern_blocks;
      text_block = *text_blocks;
      cmp = pattern_block ^ text_block;
    }
    
    uint64_t num_matches_last = __builtin_ctzl(cmp)/8;
        
    if(v+num_matches_last < pattern_len && h+num_matches_last < text_len) {       
       ;
    }
    else{
       num_matches_last = MIN(pattern_len-v, text_len-h);
    }
      
    v += num_matches_last;
    h += num_matches_last;
    *((uint64_t*)cigar) = recover_matches_int[num_matches_last];
    cigar += num_matches_last;   
    cigar_len += num_matches_last;
    
    if (v >= pattern_len || h >= text_len) break;
    do {
		 
		if (CIGAR_INDX == 0)
			last_index_flag = 1;
		 
      const int cigar_op = var & 3;
       
      if (cigar_op == 1){
         last_opt = 1;
      }
      else if (cigar_op == 2){
         last_opt = 2;
      } 
		 
      if (cigar_op == 3){
         cigar_op_t* const op = cigar_op_lut + last_opt;
         *(cigar++) = op->operation;
         cigar_len++;
         v += op->inc_v;
         h += op->inc_h;
      }
      else{
         cigar_op_t* const op = cigar_op_lut + cigar_op;
         *(cigar++) = op->operation;
         cigar_len++;
         v += op->inc_v;
         h += op->inc_h;
      }

		if (CIGAR_INDX > 0){
         CIGAR_INDX--;
      }					 
      switch (cigar_compacted[CIGAR_INDX]){
      case 'X':
	      var = 0;
	      break;
      case 'I':
	      var = 1;
	      break;
      case 'D':
	      var = 2;
	      break;
      case 'E':
	      var = 3;
	      break;
      }
		 
    } while ((var & 3) == 3 && last_index_flag == 0);
     
  }
   
  while (v < pattern_len) {
    *(cigar++) = 'D';
     cigar_len++;
    v++;
  }
  while (h < text_len) {
    *(cigar++) = 'I';
    cigar_len++;
    h++;
  }
  *cigar = '\0';
}

uint64_t Addr_finder(uint16_t dist, int16_t k){
      int sec                  = 0;
      int sec_start_pos        = 0;
      int dist_start_pos       = 0;
      int final_mem_addr       = 0;
      int local_addr_k_in_dist = 0;
	
      sec                  = ((dist - 1) / FPGA_COMP_NUM) + 1;
      sec_start_pos        = ((sec - 1) * FPGA_COMP_NUM + 1) * sec;
      dist_start_pos       = ((dist - ((sec - 1) * FPGA_COMP_NUM + 1)) * 2 * sec) + sec_start_pos;
      local_addr_k_in_dist = (sec * FPGA_COMP_NUM + k) / FPGA_COMP_NUM;
      final_mem_addr       = dist_start_pos + local_addr_k_in_dist;
	   return((uint64_t)final_mem_addr);
}

void Back_Trace(uint8_t BT_data_num_in_128_bytes, uint16_t k_max, int16_t k_dist, uint8_t* seq_bt_addr, char* BT, uint16_t* BT_Len){

	   int BT_data_bytes     = FPGA_COMP_NUM*5 / 8; 
   	int BT_data_bytes_M   = FPGA_COMP_NUM*3 / 8;
   	int BT_data_bytes_ID  = FPGA_COMP_NUM*1 / 8;

   	int c_mismatch        = 2;
   	int c_gap_open        = 4;
   	int c_gap_ext         = 1;
   	int dist              = (int)k_max;
   	int curr_k            = (int)k_dist;
   	uint8_t table_type    = 0;
   	uint8_t mval_1        = 0;
   	uint8_t mval_2        = 0;
   	uint8_t mval          = 0;
   	uint8_t ival          = 0;
   	uint8_t dval          = 0;
   	uint8_t addr_shift    = 0;
   	uint64_t addr_offset  = 0;	
   	uint8_t *local_dst_M   = (uint8_t*) malloc(BT_data_bytes_M);	
   	uint8_t *local_dst_D   = (uint8_t*) malloc(BT_data_bytes_ID);	
   	uint8_t *local_dst_I   = (uint8_t*) malloc(BT_data_bytes_ID);	
   	int sec;
   	int start_pos;
   	int indx;
   	int i = 0;


	while (dist > 0){
   		sec         = ((dist - 1) / FPGA_COMP_NUM) + 1;
   		start_pos   = ((sec * FPGA_COMP_NUM + curr_k) / FPGA_COMP_NUM) * FPGA_COMP_NUM - sec * FPGA_COMP_NUM;
   		indx        = curr_k - start_pos; 
		
		addr_offset = Addr_finder(dist, curr_k);   	
		addr_shift  = addr_offset % BT_data_num_in_128_bytes;
		addr_offset = addr_offset / BT_data_num_in_128_bytes;
		addr_shift  = (BT_data_num_in_128_bytes-1)-addr_shift;
		
		int indx_byte_m = indx*3 / 8;
		int indx_byte_d = FPGA_COMP_NUM*3 / 8 + indx / 8;
		int indx_byte_i = FPGA_COMP_NUM*4 / 8 + indx / 8;
		
      
		memcpy(local_dst_M,  (seq_bt_addr + addr_offset*128 + 8 + (addr_shift*BT_data_bytes) + indx_byte_m), BT_data_bytes_M);
		memcpy(local_dst_D,  (seq_bt_addr + addr_offset*128 + 8 + (addr_shift*BT_data_bytes) + indx_byte_d), BT_data_bytes_ID);
		memcpy(local_dst_I,  (seq_bt_addr + addr_offset*128 + 8 + (addr_shift*BT_data_bytes) + indx_byte_i), BT_data_bytes_ID);
				
		int indx_mod8 = indx % 8;

		if(indx_mod8 == 2){
			mval_1 = ((*(local_dst_M)) >> 6) & 3;
			mval_2 = (*(local_dst_M+1)) & 1;
		   	mval   = mval_2 << 2 | mval_1;
		}
		else if (indx_mod8 == 5){
			mval_1 = ((*(local_dst_M)) >> 7) & 1;
			mval_2 = (*(local_dst_M+1)) & 3;
		   	mval   = mval_2 << 1 | mval_1;
		}
		else if (indx_mod8 == 0){
			mval   = *local_dst_M & 7;	
		}
		else if (indx_mod8 == 1){
			mval   = ((*(local_dst_M))   >> 3) & 7;
		}
		else if (indx_mod8 == 3){
			mval   = ((*(local_dst_M))   >> 1) & 7;
		}
		else if (indx_mod8 == 4){
			mval   = ((*(local_dst_M))   >> 4) & 7;
		}
		else if (indx_mod8 == 6){
			mval   = ((*(local_dst_M))   >> 2) & 7;
		}
		else if (indx_mod8 == 7){
			mval   = ((*(local_dst_M))   >> 5) & 7;
		}
				 
		dval   =	((*(local_dst_D)) >> indx_mod8) & 1;		 
		ival   =	((*(local_dst_I)) >> indx_mod8) & 1;
	

		switch (table_type) {
		case 0 : // M_wavefront
   			switch (mval) {
			case 0b100 : // m_mismatch(-4), k  , Mismatch
				BT[i]      = 'X';//0b00;
 				table_type = 0;
   	      if(dist == 2)
   	         dist  = 1;
				else
					dist  = dist - c_mismatch;
   	      	curr_k     = curr_k;
				break;
					
			case 0b101 : // m_gapopen (-8), k-1, Insertion
				BT[i]      = 'I';//0b01;
 				table_type = 0;
   	      if(dist == 4)
   	         dist  = 1;
				else
					dist  = dist - c_gap_open;
   	      	curr_k     = curr_k - 1;
				break;
					
			case 0b110 : // m_gapopen (-8), k+1, Deletion
				BT[i]      = 'D';//0b10;
 				table_type = 0;
   	      if(dist == 4)
   	         dist  = 1;
				else
					dist  = dist - c_gap_open;
   	      	curr_k     = curr_k + 1;
				break;				
	
			case 0b010 : // d_gapext  (-2), k+1, Deletion
				BT[i]      = 'E';//0b11;
 				table_type = 1;
   	      dist       = dist - c_gap_ext;
   	      curr_k     = curr_k + 1;
				break;
					
			case 0b001 : // i_gapext  (-2), k-1, Insertion
				BT[i]      = 'E';//0b11;
 				table_type = 2;
   	      dist       = dist - c_gap_ext;
   	      curr_k     = curr_k - 1;
				break;				
	
			default:
				;
			}
		break;	
		case 1 : // D_wavefront
   			if (dval == 0){ // m_gapopen (-8), k+1, Deletion
   		      BT[i]      = 'D';//0b10; 
   		   	table_type = 0;
               if(dist == 4) 
   		      	dist    = 1;
				   else
					   dist    = dist - c_gap_open;
   		   		curr_k  = curr_k + 1;
			   }
   			else{ // d_gapext  (-2), k+1, Deletion
   		   	BT[i]      = 'E';//0b11; 
   		   	table_type = 1;
   		   	dist       = dist - c_gap_ext;
   		   	curr_k     = curr_k + 1;
			   }                   
   	   	break;
		case 2 : // I_wavefront
   			if (ival == 0){ // m_gapopen (-8), k-1, Insertion
   		   	BT[i]      = 'I';//0b01; 
   		   	table_type = 0;
   		   	if(dist == 4) 
   		      	dist    = 1;
				   else
					   dist    = dist - c_gap_open;
   		   		curr_k     = curr_k - 1;
			   }
   			else{ // i_gapext  (-2), k-1, Insertion
   		   	BT[i]      = 'E';//0b11; 
   		   	table_type = 2;
   		   	dist       = dist - c_gap_ext;
   		   	curr_k     = curr_k - 1;
			}     
		break;
		default:  
			;
		}
	   i++;
	
	}	
	BT[i] = '\n';
	*BT_Len = i;
	free(local_dst_M);
	free(local_dst_D);
	free(local_dst_I);
}

typedef struct {
  input_sequence_t* sequence_buffer;
  void*    fpga_bt_addr;
  uint32_t fpga_bt_data_size;
  uint8_t* seq_bt_addr;
  uint64_t seq_bt_data_size;
  uint64_t num_sequences;
} backtrace_args;

void codesign_cpu(void *data_in){

   backtrace_args *data = (backtrace_args *) data_in;
	input_sequence_t* const sequence_buffer = data->sequence_buffer;
	void* fpga_bt_addr = (char*) data->fpga_bt_addr;
	uint64_t num_sequences = data->num_sequences;
	uint64_t fpga_bt_data_size = (uint64_t)data->fpga_bt_data_size;

	uint32_t max_cnt[NUM_SEQS] = {};
	uint8_t  done[NUM_SEQS] = {};
	uint8_t* seq_bt_addr[NUM_SEQS]; 
   
	int i;		
	for(i=0; i < num_sequences; i++){
		seq_bt_addr[i] = (data->seq_bt_addr)+(i*data->seq_bt_data_size);
	}
    
   // Separating backtrace data of each sequence
	for (i=0; i < (fpga_bt_data_size)*128; i = i+128){
		uint32_t seq_data_cntr  = 0;
		uint32_t offset         = 0;
		uint32_t seq_id         = 0; 
		uint8_t  _done          = 0;

		memcpy(&seq_id,         fpga_bt_addr+i,   4);
		memcpy(&seq_data_cntr,  fpga_bt_addr+i+4, 3);
		memcpy(&_done,          fpga_bt_addr+i+7, 1);
		offset = (seq_data_cntr*128);
		memcpy(seq_bt_addr[seq_id-1]+offset, fpga_bt_addr+i, 128);
		if (_done > 0){
			done[seq_id-1]    = _done & 0xF;
			max_cnt[seq_id-1] = seq_data_cntr;
		}
				
	}
   
	uint32_t ID_t = 1;
	for (ID_t = 1; ID_t <= num_sequences; ID_t++){ 

		uint8_t pos = 0;
		uint32_t offset_test = 0;
		uint16_t distance = 0;
		int16_t k_dist    = 0;
		uint16_t k_max = 0;
   	int64_t score = 0;
				
		char BT[500000]   = {};
      char BTF[500000] = {};
		uint16_t BT_Len = 0;
			
		offset_test = max_cnt[ID_t-1]*128;
      memcpy(&pos, seq_bt_addr[ID_t-1]+offset_test+7, 1);
      pos = (pos >> 4);
		
		const uint8_t BT_data_bytes = FPGA_COMP_NUM*5 / 8;
		const uint8_t BT_data_num_in_128_bytes = (128-8)/BT_data_bytes; 
   			
		
		offset_test = max_cnt[ID_t-1]*128+128-BT_data_bytes*(1+pos);

   	memcpy(&distance, seq_bt_addr[ID_t-1]+offset_test,   2);
   	memcpy(&k_max,    seq_bt_addr[ID_t-1]+offset_test+2, 2);
   	memcpy(&k_dist,   seq_bt_addr[ID_t-1]+offset_test+4, 2);
		
		int FPGA_sent_all_ID_data     = done[ID_t-1] & 0x1;
		int FPGA_successful_alignment = done[ID_t-1] & 0xF;

	   if (FPGA_successful_alignment == 5){ // FPGA_success 
			Back_Trace(BT_data_num_in_128_bytes, k_max, k_dist, seq_bt_addr[ID_t-1], BT, &BT_Len);
		}			
         
		if (FPGA_successful_alignment == 5 && BT_Len <= 500000){
			
			char* const    ptrn     = sequence_buffer[ID_t-1].pattern;
			const uint32_t ptrn_len = sequence_buffer[ID_t-1].pattern_length;
			char* const    text     = sequence_buffer[ID_t-1].text;
			const uint32_t text_len = sequence_buffer[ID_t-1].text_length;
			
			Recover_Cigar_10K(ptrn, text, ptrn_len, text_len, BT, BTF, BT_Len);	
         printf("ID = %d\n", ID_t);
         printf("distance score = %d\n", distance);
         printf("BT:\n%s\n", BTF);
         printf("===============================================================================================================\n");

		}
		else if (FPGA_sent_all_ID_data != 1) 
			printf("FPGA Failed to send all data of ID %ld !!!\n", ID_t);
		else if (FPGA_successful_alignment != 5)
			printf("FPGA Failed to complete the alignmet for ID %ld !!!\n", ID_t);
         //do rescue here;
		else
			printf("Invalid Backtrace length = %ld !!!\n", BT_Len);

	}
   
}	

void* alloc_aligned_rounded(size_t size, size_t data_width, size_t burst_num) {
    size_t alignment = data_width * burst_num;
    if (alignment == 0) return NULL;

    // Round up size to multiple of alignment
    size_t rounded_size = ((size + alignment - 1) / alignment) * alignment;
    
    // Allocate aligned memory
    void* ptr;
    int ret = posix_memalign(&ptr, alignment, rounded_size);
    if (ret != 0) {
        printf("posix_memalign failed with error %d\n", ret);
        return 1;
    }

    return ptr;
}

int main() {


   // Step 1 =======================================================================================================================================
   // Parse input sequences, by format indicated by input_sequence_t in "input_sequences.h", in memory:
   // uint8_t* input_seq_addr = (uint8_t*) alloc_aligned_rounded(input_seq_data_size, axi_data_width, axi_burst_num);
   // input_seq_data_size = NUM_SEQs x (MAX_SEQ_LEN x 2 + 32 + 32 + 64)
   //
   // This step is ignored here, because inputs are already formatted by a python scripted and are written to a txt file to be read by fpga axi_rd,
   // because in c these sequences are also needed for backtrace, they are also formatted and stored in the header file.
   //
   // Step 2 =======================================================================================================================================
   // Estimate maximum backtrace data size for one and also all sequences:
      uint8_t* fpga_bt_buffer = (uint8_t*) alloc_aligned_rounded(MAX_BT_DATA_SIZE, 128, BURST_NUM);
      uint8_t* seq_bt_buffer  = malloc(MAX_BT_DATA_SIZE);
   // Here, based on input sequences, aligned MAX_BT_DATA_SIZE is already calculated by python script.
   // 
   // Step 3 =======================================================================================================================================
   // Set MMIOs so that FPGA start reading data from input_seq_addr.
   // This is done by axi_lite_master by reading accelerator_config_hex.txt which is generated by python
   //
   // Step 4 =======================================================================================================================================
   // Check until fpga finished by polling.
   // Then read actual backtrace data size returned from fpga from MMIOs.
   // Here this is done by reading bt_data_size.txt populated by fpga.
      uint32_t actual_bt_data_size = read_number_from_file("../rtl/tb/txt_files/bt_data_size.txt");
   //
   // Step 5 =======================================================================================================================================
   // Read backtrace data from fpga_bt_buffer and do backtrace.
   // Here backtrace data is accessible by reading backtrace_data.txt populated by fpga.
      load_reversed_binary_file("../rtl/tb/txt_files/backtrace_data.txt", fpga_bt_buffer, MAX_BT_DATA_SIZE);
   // Start backtrace:
      backtrace_args data_bt; 
      data_bt.sequence_buffer   = input_sequences;
      data_bt.fpga_bt_addr      = fpga_bt_buffer;
      data_bt.fpga_bt_data_size = actual_bt_data_size;
      data_bt.seq_bt_addr       = seq_bt_buffer;
      data_bt.seq_bt_data_size  = SEQ_BT_DATA_SIZE;
      data_bt.num_sequences     = NUM_SEQS;
      codesign_cpu(&data_bt);
    // ==============================================================================================================================================

      free(fpga_bt_buffer);
      free(seq_bt_buffer);
   
      return 0;
}

