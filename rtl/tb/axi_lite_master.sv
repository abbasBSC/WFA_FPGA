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

module axi_lite_master #(
   parameter int C_S_AXI_DATA_WIDTH = 32,
   parameter int C_S_AXI_ADDR_WIDTH = 32
)(
   input  logic                                i_start,
   input  logic                                M_AXI_ACLK,
   input  logic                                M_AXI_ARESETN,
   output logic [C_S_AXI_ADDR_WIDTH-1:0]       M_AXI_AWADDR,
   output logic                                M_AXI_AWVALID,
   input  logic                                M_AXI_AWREADY,
   output logic [C_S_AXI_DATA_WIDTH-1:0]       M_AXI_WDATA,
   output logic [(C_S_AXI_DATA_WIDTH/8)-1:0]   M_AXI_WSTRB,
   output logic                                M_AXI_WVALID,
   input  logic                                M_AXI_WREADY,
   input  logic [1:0]                          M_AXI_BRESP,
   input  logic                                M_AXI_BVALID,
   output logic                                M_AXI_BREADY,
   output logic [C_S_AXI_ADDR_WIDTH-1:0]       M_AXI_ARADDR,
   output logic                                M_AXI_ARVALID,
   input  logic                                M_AXI_ARREADY,
   input  logic [C_S_AXI_DATA_WIDTH-1:0]       M_AXI_RDATA,
   input  logic [1:0]                          M_AXI_RRESP,
   input  logic                                M_AXI_RVALID,
   output logic                                M_AXI_RREADY,
   output logic                                o_done,
   output logic [63:0]                         o_data_size_dst
);

logic [5:0] conf_index_max, conf_index;
logic [C_S_AXI_ADDR_WIDTH+C_S_AXI_DATA_WIDTH-1:0] CONF [0:63];

logic [C_S_AXI_ADDR_WIDTH-1:0] CONF_ADDR;
logic [C_S_AXI_DATA_WIDTH-1:0] CONF_DATA;
   
integer fd;
   
initial begin
   $readmemh("../rtl/tb/txt_files/accelerator_config_hex.txt", CONF);
   fd = $fopen("../rtl/tb/txt_files/bt_data_size.txt", "w");
   if (fd == 0) begin
      $display("ERROR: Failed to open file.");
      $finish;
   end  
end
   
assign M_AXI_WSTRB = {((C_S_AXI_DATA_WIDTH/8)){1'b1}};
assign CONF_ADDR = CONF[conf_index][63:32];
assign CONF_DATA = CONF[conf_index][31:0];
               

typedef enum logic [3:0] {
   ST_IDLE,
   ST_WR_CONF_1,
   ST_WR_CONF_2,
   ST_POLLING_1,
   ST_POLLING_2,
   ST_RD_DATA_SIZE_L_1,
   ST_RD_DATA_SIZE_L_2,
   ST_RD_DATA_SIZE_H_1,
   ST_RD_DATA_SIZE_H_2
} state_t;

state_t state;

always_ff @(posedge M_AXI_ACLK) begin
   if (!M_AXI_ARESETN) begin
      state           <= ST_IDLE;
      M_AXI_AWVALID   <= 0;
      M_AXI_WVALID    <= 0;
      M_AXI_BREADY    <= 0;
      M_AXI_ARVALID   <= 0;
      M_AXI_RREADY    <= 0;
      conf_index_max  <= 0;
      conf_index      <= 0;
      o_done          <= 0;
      o_data_size_dst <= 64'd0;      
   end else begin


      case (state)
         ST_IDLE: begin
            if (i_start) begin
               o_done <= 0;
               if (CONF_DATA[5:0] > 0) begin
                  conf_index_max <= CONF_DATA[5:0];
                  conf_index     <= 1;
                  state          <= ST_WR_CONF_1;
               end
            end
         end

         ST_WR_CONF_1: begin
            M_AXI_AWADDR  <= CONF_ADDR;
            M_AXI_WDATA   <= CONF_DATA;
            M_AXI_AWVALID <= 1;
            M_AXI_WVALID  <= 1; 
            if (M_AXI_AWREADY && M_AXI_WREADY) begin
               M_AXI_AWVALID <= 0;
               M_AXI_WVALID  <= 0;
               state         <= ST_WR_CONF_2;
               M_AXI_BREADY  <= 1;
            end
         end
         
         ST_WR_CONF_2: begin
            if (M_AXI_BVALID) begin
               M_AXI_BREADY  <= 0;
               if (conf_index == conf_index_max) begin
                  state         <= ST_POLLING_1;
                  M_AXI_ARADDR  <= 32'h0000_0000;
                  M_AXI_ARVALID <= 1;
               end else begin
                  conf_index <= conf_index + 1;
                  state      <= ST_WR_CONF_1;
               end
            end
         end

         ST_POLLING_1: begin
            if (M_AXI_ARREADY) begin
               state <= ST_POLLING_2;
               M_AXI_ARVALID <= 0;
               M_AXI_RREADY  <= 1;
            end
         end

         ST_POLLING_2: begin
            if (M_AXI_RVALID) begin
               M_AXI_RREADY  <= 0;
               if (M_AXI_RDATA[2]) begin
                  state <= ST_RD_DATA_SIZE_L_1;
                  M_AXI_ARADDR  <= 32'h0000_0200;
                  M_AXI_ARVALID <= 1;
               end else begin
                  state         <= ST_POLLING_1;
                  M_AXI_ARADDR  <= 32'h0000_0000;
                  M_AXI_ARVALID <= 1;
               end
            end
         end

         ST_RD_DATA_SIZE_L_1: begin
            if (M_AXI_ARREADY) begin
               state <= ST_RD_DATA_SIZE_L_2;
               M_AXI_ARVALID <= 0;
               M_AXI_RREADY  <= 1;
            end
         end

         ST_RD_DATA_SIZE_L_2: begin
            if (M_AXI_RVALID) begin
               M_AXI_RREADY <= 0;
               o_data_size_dst[31:0] <= M_AXI_RDATA;
               $fdisplay(fd,"%0d", M_AXI_RDATA);
               $fflush(fd);
               state <= ST_RD_DATA_SIZE_H_1;
               M_AXI_ARADDR  <= 32'h0000_0204;
               M_AXI_ARVALID <= 1;
            end
         end

         ST_RD_DATA_SIZE_H_1: begin
            if (M_AXI_ARREADY) begin
               M_AXI_ARVALID <= 0;
               state         <= ST_RD_DATA_SIZE_H_2;
               M_AXI_RREADY  <= 1;
            end
         end

         ST_RD_DATA_SIZE_H_2: begin
            if (M_AXI_RVALID) begin
               M_AXI_RREADY <= 0;
               o_data_size_dst[63:32] <= M_AXI_RDATA;
               o_done <= 1;
               state  <= ST_IDLE;
               $display("Simulation finished.");
               $finish;
            end
         end

         default: state <= ST_IDLE;
      endcase
   end
end

endmodule
