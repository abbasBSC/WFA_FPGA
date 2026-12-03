# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# Copyright 2025 Abbas Haghi <abbas.haghi@bsc.es>


import math
import os

def read_config(filename):
    input_path = None
    sequence_length = None
    error_rate = None
    axi_burst = None

    with open(filename, 'r') as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):  # Skip empty or comment lines
                continue

            if line.lower().startswith("input path:"):
                input_path = line.split(":", 1)[1].strip()

            elif line.lower().startswith("sequence length:"):
                sequence_length = int(line.split(":", 1)[1].strip())

            elif line.lower().startswith("error rate:"):
                error_rate = int(line.split(":", 1)[1].strip())

            elif line.lower().startswith("axi burst:"):
                axi_burst = int(line.split(":", 1)[1].strip())

    return input_path, sequence_length, error_rate, axi_burst

import math

def bt_data_size(seq_len, error_rate, num_seq, data_width, burst_num):
    rate_fraction = error_rate / 100.0
    part1 = seq_len * rate_fraction * 8 / 2
    part2 = part1 ** 2
    part3 = (part2 * 5) / 8
    result = part3 * (128 / 120)
    seq_bt_data = math.ceil(result)

    total_bt_data = seq_bt_data * num_seq
    alignment = data_width * burst_num
    if total_bt_data % alignment != 0:
        total_bt_data = math.ceil(total_bt_data / alignment) * alignment

    return seq_bt_data, total_bt_data
   
def round_up_to_128(n):
    return ((n + 127) // 128) * 128

def int_to_hex_bytes(value, num_bytes):
    return value.to_bytes(num_bytes, byteorder='big').hex()

def string_to_ascii_hex(s, target_len, pad_char):
    padded = s.ljust(target_len, pad_char)
    return ''.join(f"{ord(c):02x}" for c in padded)

def reverse_bytes_in_line(hexstr):
    """Reverse every byte (2 hex digits) in the entire string"""
    return ''.join([hexstr[i:i+2] for i in range(0, len(hexstr), 2)][::-1])

def write_reversed_hex_chunks(hexstr, chunk_size_bytes, out_file):
    total_hex_len = chunk_size_bytes * 2
    for i in range(0, len(hexstr), total_hex_len):
        chunk = hexstr[i:i+total_hex_len]
        reversed_chunk = reverse_bytes_in_line(chunk)
        out_file.write(reversed_chunk + "\n")

def generate_c_header(pairs, max_user_len, burst_num, seq_size, total_size, output_header_file):
    header = """/*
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
*/\n\n"""
   
    with open(output_header_file, "w") as h:
        h.write(header)
        h.write("#ifndef INPUT_SEQUENCES_H\n")
        h.write("#define INPUT_SEQUENCES_H\n\n")
        h.write(f"#define MAX_SEQ_LEN {max_user_len}\n")
        h.write(f"#define BURST_NUM {burst_num}\n")
        h.write(f"#define NUM_SEQS {len(pairs)}\n")
        h.write(f"#define MAX_BT_DATA_SIZE {total_size}\n")
        h.write(f"#define SEQ_BT_DATA_SIZE {seq_size}\n")
        h.write(f"#define FPGA_COMP_NUM 64\n\n")
        h.write("typedef struct {\n")
        h.write("  uint64_t id;\n")
        h.write("  uint32_t pattern_length;\n")
        h.write("  uint32_t text_length;\n")
        h.write("  char pattern[MAX_SEQ_LEN];\n")
        h.write("  char text[MAX_SEQ_LEN];\n")
        h.write("} input_sequence_t;\n\n")
        h.write("static const input_sequence_t input_sequences[] = {\n")

        for idx, (pattern, text) in enumerate(pairs, start=1):
            pat_len = len(pattern)
            txt_len = len(text)

            # Escape for safe C strings
            def c_escape(s):
                return s.replace('\\', '\\\\').replace('"', '\\"')

            h.write("  {\n")
            h.write(f"    .id = {idx},\n")
            h.write(f"    .pattern_length = {pat_len},\n")
            h.write(f"    .text_length = {txt_len},\n")
            h.write(f"    .pattern = \"{c_escape(pattern)}\",\n")
            h.write(f"    .text = \"{c_escape(text)}\"\n")
            h.write("  },\n")

        h.write("};\n\n#endif // INPUT_SEQUENCES_H\n")

def process_dna_file(input_file):
    with open(input_file, "r") as f:
        lines = f.readlines()

    pairs = []
    max_len = 0
    current_pattern = None

    # Step 1: Parse and collect max_len
    for line in lines:
        line = line.strip()
        if line.startswith(">"):
            current_pattern = line[1:]
            max_len = max(max_len, len(current_pattern))
        elif line.startswith("<") and current_pattern:
            text = line[1:]
            max_len = max(max_len, len(text))
            pairs.append((current_pattern, text))
            current_pattern = None

    max_user_len = round_up_to_128(max_len)
    return pairs, max_user_len

def generate_hex_axi_mode_input(pairs, max_user_len, output_file):
    with open(output_file, "w") as out:
        for idx, (pattern, text) in enumerate(pairs, start=1):
            pat_len = len(pattern)
            txt_len = len(text)

            # Line 1: text_len (32B), pattern_len (32B), ID (64B)
            text_len_hex = int_to_hex_bytes(txt_len, 32)
            pattern_len_hex = int_to_hex_bytes(pat_len, 32)
            id_hex = int_to_hex_bytes(idx, 64)
            header_line = text_len_hex + pattern_len_hex + id_hex
            out.write(header_line + "\n")

            # Line(s) 2: pattern padded to max_user_len, hex converted
            pattern_hex = string_to_ascii_hex(pattern, max_user_len, 'X')
            write_reversed_hex_chunks(pattern_hex, 128, out)

            # Line(s) 3: text padded to max_user_len, hex converted
            text_hex = string_to_ascii_hex(text, max_user_len, 'Y')
            write_reversed_hex_chunks(text_hex, 128, out)

def generate_hex_file(filename, src_data_size, burst_num, max_seq_len):
    aligned_src_data_size = src_data_size
    # Split aligned_src_data_size into low and high 32 bits
    src_data_size_low = aligned_src_data_size & 0xFFFFFFFF
    src_data_size_high = (aligned_src_data_size >> 32) & 0xFFFFFFFF
    
    # Prepare the lines as (address, data)
    lines = [
        (0x00000000, 0x00000014),
        (0x00000100, 0x00000000),
        (0x00000104, 0x00000000),
        (0x00000108, 0x00000000),
        (0x0000010C, 0x00000000),
        (0x00000100, 0x00000000),
        (0x00000110, 0x00000800),
        (0x00000114, 0x00000000),
        (0x00000118, 0x00000010),
        (0x0000011C, 0x00000010),
        (0x00000120, 0x00002780),
        (0x00000000, 0x00000008),
        (0x00000000, 0x00000008),
        (0x00000000, 0x00000008),
        (0x00000000, 0x00000008),
        (0x00000000, 0x00000000),
        (0x00000000, 0x00000000),
        (0x00000000, 0x00000000),
        (0x00000000, 0x00000000),
        (0x00000000, 0x00000001),
    ]
    
    # Replace src_data_size_low and src_data_size_high data in lines at addresses 0x110 and 0x114
    new_lines = []
    for addr, data in lines:
        if addr == 0x00000110:
            new_lines.append((addr, src_data_size_low))
        elif addr == 0x00000114:
            new_lines.append((addr, src_data_size_high))
        elif addr == 0x00000118:
            new_lines.append((addr, burst_num))
        elif addr == 0x0000011C:
            new_lines.append((addr, burst_num))
        elif addr == 0x00000120:
            new_lines.append((addr, max_seq_len))
        else:
            new_lines.append((addr, data))
    
    # Write to file
    with open(filename, 'w') as f:
        for addr, data in new_lines:
            f.write(f"{addr:08X}{data:08X}\n")

def replace_line_starting_with(filename, start_str, replacement_line):
    """
    In the file 'filename', replace any line starting with 'start_str'
    (ignoring leading spaces) with 'replacement_line', but keep the same
    leading spaces in the new line.
    """
    with open(filename, 'r') as f:
        lines = f.readlines()

    for i, line in enumerate(lines):
        stripped_line = line.lstrip()
        leading_spaces = line[:len(line) - len(stripped_line)]
        
        if stripped_line.startswith(start_str):
            # Keep newline at end
            if not replacement_line.endswith('\n'):
                replacement_line += '\n'
            # Add original leading spaces back
            lines[i] = leading_spaces + replacement_line

    with open(filename, 'w') as f:
        f.writelines(lines)


def main():
   
   # Extract data from config file
   input_path, seq_len, error_rate, burst_num = read_config("../config.txt")
   
   # Extract pairs of sequences and find maximum adapted length (max_user_len), i.e. maximum sequence length in input, rounded up to be divisible by axi data_width (128)
   pairs, max_user_len = process_dna_file(input_path)
   num_seqs = len(pairs)
   data_width = 128
   
   # Find the maximum space needed to store backtrace data of 1 pair of sequences and all pairs of sequences.
   # Since we only support full write strobe in our axi DMA, total_size (bt_data_size) should be divisible by axi_data_width x axi_burst_num
   seq_size, total_size = bt_data_size(seq_len, error_rate, num_seqs, data_width, burst_num)
   
   # Generate c hearder in which, for simulation purposes, input sequences are stored in an array
   generate_c_header(pairs, max_user_len, burst_num, seq_size, total_size, "../c/input_sequences.h")
   
   # Generate a hex file in which, for simulation purposes, input sequences are formatted and witten in chunks of 128 bytes in each line to be read by axi_dma
   generate_hex_axi_mode_input(pairs, max_user_len, "../rtl/tb/txt_files/input_seqs_hex.txt")
   
   # Calculate src_data_size regarding adapted max_user_len
   # Since we only support full write strobe in our axi DMA, src_data_size should be divisible by axi_data_width x axi_burst_num
   src_data_size = (max_user_len*2+128)*num_seqs   
   alignment = data_width * burst_num
   aligned_src_data_size = math.ceil(src_data_size / alignment) * alignment
   line_nums = int(aligned_src_data_size/128)
   
   # Generate a hex file in which, for simulation purposes, accelerator config are written and are sent to fpge through axi_lite_master
   generate_hex_file("../rtl/tb/txt_files/accelerator_config_hex.txt", aligned_src_data_size, burst_num, max_user_len)
   
   # Change the path in sv files to absolute path
   current_path = os.getcwd()
   replace_line_starting_with("../rtl/tb/axi_slave_rd.sv", "localparam NUM_LINES", f"localparam NUM_LINES = {line_nums};")
   replace_line_starting_with("../rtl/tb/axi_lite_master.sv", "$readmemh(", f"$readmemh(\"{current_path}/../rtl/tb/txt_files/accelerator_config_hex.txt\", CONF);")
   replace_line_starting_with("../rtl/tb/axi_lite_master.sv", "fd = $fopen(", f"fd = $fopen(\"{current_path}/../rtl/tb/txt_files/bt_data_size.txt\", \"w\");")
   replace_line_starting_with("../rtl/tb/axi_slave_wr.sv", "fd = $fopen(", f"fd = $fopen(\"{current_path}/../rtl/tb/txt_files/backtrace_data.txt\", \"w\");")
   replace_line_starting_with("../rtl/tb/axi_slave_rd.sv", "$readmemh(", f"$readmemh(\"{current_path}/../rtl/tb/txt_files/input_seqs_hex.txt\", SEQ);")
   
if __name__ == "__main__":
    main()
