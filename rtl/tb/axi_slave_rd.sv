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


module axi_slave_rd
    import axi_slave_pkg::*;
#(
    parameter ON_FLY_RD_NUM = 4
)
(
    // AXI Read Signals
    input  wire                          S_AXI_ACLK           ,
    input  wire                          S_AXI_ARESETN        ,

    // Main read addr signals ----------------------
    output reg                           S_AXI_ARREADY        ,
    input  wire  [AXI_ADDR_WIDTH-1:0]    S_AXI_ARADDR         ,
    input  wire                          S_AXI_ARVALID        ,
    input  wire  [AXI_LEN_WIDTH-1:0]     S_AXI_ARLEN          ,
    input  wire  [AXI_SIZE_WIDTH-1:0]    S_AXI_ARSIZE         ,
    // ---------------------------------------------

    input  wire  [AXI_ID_WIDTH-1:0]      S_AXI_ARID           ,
    input  wire  [AXI_BURST_WIDTH-1:0]   S_AXI_ARBURST        ,
    input  wire                          S_AXI_ARLOCK         ,
    input  wire  [AXI_CACHE_WIDTH-1:0]   S_AXI_ARCACHE        ,
    input  wire  [AXI_PROT_WIDTH-1:0]    S_AXI_ARPROT         ,
    input  wire  [AXI_QOS_WIDTH-1:0]     S_AXI_ARQOS          ,
    input  wire  [AXI_USER_WIDTH-1:0]    S_AXI_ARUSER         ,

    // Main write data signals ---------------------
    input  wire                          S_AXI_RREADY         ,
    output wire                          S_AXI_RVALID         ,
    output wire [AXI_DATA_WIDTH-1:0]     S_AXI_RDATA          ,
    output wire                          S_AXI_RLAST          ,
    // ---------------------------------------------

    output wire [AXI_USER_WIDTH-1:0]     S_AXI_RUSER          ,
    output reg  [AXI_ID_WIDTH-1:0]       S_AXI_RID            ,
    output wire [AXI_RESP_WIDTH-1:0]     S_AXI_RRESP
);

localparam RD_BUFFER_FIFO_WIDTH  = AXI_LEN_WIDTH+AXI_ADDR_WIDTH; 
localparam RD_BUFFER_FIFO_DEPTH  = ON_FLY_RD_NUM-1; //fifo adds 1 extra depth; 

localparam NUM_LINES = 48;
logic [1023:0] SEQ [0:NUM_LINES-1];

initial begin
   $readmemh("../rtl/tb/txt_files/input_seqs_hex.txt", SEQ);
end
   
typedef enum logic{
    ST_IDLE,
    ST_PUSH_RD_ADDRS
} states_t;

states_t                   state;

reg   [AXI_ADDR_WIDTH-1:0] s_addr;
reg   [AXI_LEN_WIDTH-1:0]  s_len;
reg   s_valid;
reg   s_last;
reg   s_parse_en;
reg   [AXI_DATA_WIDTH-1:0] seq_data;
   
// Read BUFFER FIFO signals: this fifo should be show ahead
wire                             s_rd_buffer_fifo_rd_rq;
wire                             s_rd_buffer_fifo_wr_rq;
wire [RD_BUFFER_FIFO_WIDTH-1:0]  s_rd_buffer_fifo_data_in;
wire [RD_BUFFER_FIFO_WIDTH-1:0]  s_rd_buffer_fifo_data_out;
wire                             s_rd_buffer_fifo_empty;
wire                             s_rd_buffer_fifo_full;    
   
assign S_AXI_RUSER = 0;
assign S_AXI_RRESP = 0;

assign S_AXI_ARREADY            = ~s_rd_buffer_fifo_full;
assign s_rd_buffer_fifo_wr_rq   = S_AXI_ARVALID & S_AXI_ARREADY;
assign s_rd_buffer_fifo_data_in = {S_AXI_ARLEN,S_AXI_ARADDR};
assign s_rd_buffer_fifo_rd_rq   = s_parse_en & ~s_rd_buffer_fifo_empty;

   
assign S_AXI_RVALID      = s_valid;
assign S_AXI_RLAST       = s_last;
assign S_AXI_RDATA       = seq_data;   

        
always_ff @(posedge S_AXI_ACLK) begin
    if (!S_AXI_ARESETN)
    begin
        state      <= ST_IDLE;
        s_addr     <= 0;
        s_len      <= 0;
        s_valid    <= 0;
        s_last     <= 0;
        seq_data   <= 0;
        s_parse_en <= 0;
    end
    else
    begin

        case(state)
            ST_IDLE: begin

                if (S_AXI_RREADY) begin
                   s_last     <= 0; 
                   s_valid    <= 0; 
                end
               
                s_parse_en <= 1;
                if (!S_AXI_RREADY && s_valid) begin
                   s_parse_en <= 0;
                end
               
                if (s_rd_buffer_fifo_rd_rq) begin
                   s_parse_en        <= 0;
                   s_addr            <= s_rd_buffer_fifo_data_out[AXI_ADDR_WIDTH-1:0]/128;
                   s_len             <= s_rd_buffer_fifo_data_out[RD_BUFFER_FIFO_WIDTH-1:AXI_ADDR_WIDTH];
                   state             <= ST_PUSH_RD_ADDRS;
                end
            end

            ST_PUSH_RD_ADDRS: begin
               s_valid             <= 1;
               seq_data            <= SEQ[s_addr];
               if (S_AXI_RREADY) begin
                  if (s_len == 0) begin
                     state  <= ST_IDLE;
                     s_last <= 1;
                  end else begin
                     s_len  <= s_len - 1;
                     s_addr <= s_addr + 1;
                  end                    
               end
            end
                      
        endcase
    end
end


show_ahead_fifo #(
    .WIDTH          (RD_BUFFER_FIFO_WIDTH)     ,
    .DEPTH          (RD_BUFFER_FIFO_DEPTH)
) u_simple_fifo(
    .i_clk          (S_AXI_ACLK),
    .i_rst_n        (S_AXI_ARESETN),
    .i_fifo_dataIn  (s_rd_buffer_fifo_data_in),
    .i_wr_req       (s_rd_buffer_fifo_wr_rq),
    .o_fifo_full    (s_rd_buffer_fifo_full),
    .o_fifo_dataOut (s_rd_buffer_fifo_data_out),
    .i_rd_req       (s_rd_buffer_fifo_rd_rq),
    .o_fifo_empty   (s_rd_buffer_fifo_empty)
);
   
endmodule


