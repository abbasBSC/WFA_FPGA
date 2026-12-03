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


module show_ahead_fifo #(
    parameter WIDTH = 64,
    parameter DEPTH = 4,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)(
    input  logic                   i_clk,
    input  logic                   i_rst_n,
    input  logic                   i_wr_req,
    input  logic [WIDTH-1:0]       i_fifo_dataIn,
    output logic                   o_fifo_full,
    output logic                   o_fifo_near_full,

    input  logic                   i_rd_req,
    output logic [WIDTH-1:0]       o_fifo_dataOut,
    output logic                   o_fifo_empty,
    output logic                   o_fifo_near_empty,
    output logic [ADDR_WIDTH:0]    o_data_count
);

    logic [WIDTH-1:0] mem [0:DEPTH-1];
    logic [ADDR_WIDTH:0] s_wr_ptr;
    logic [ADDR_WIDTH:0] s_wr_ptr_nf;
    logic [ADDR_WIDTH:0] s_rd_ptr;
    logic [ADDR_WIDTH:0] s_rd_ptr_nf;

   always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            s_wr_ptr     <= '0;
            s_rd_ptr     <= '0;
            o_data_count <= '0;
        end else begin

            if (i_wr_req && !o_fifo_full) begin
                mem[s_wr_ptr[ADDR_WIDTH-1:0]] <= i_fifo_dataIn;
                s_wr_ptr      <= s_wr_ptr + 1;
                o_data_count  <= o_data_count + 1;
            end

            if (i_rd_req && !o_fifo_empty) begin
                s_rd_ptr      <= s_rd_ptr + 1;
                o_data_count  <= o_data_count - 1;
            end

            if ((i_wr_req && !o_fifo_full) && (i_rd_req && !o_fifo_empty)) begin
                o_data_count  <= o_data_count;
            end

        end
    end

    // Show ahead fifo
    assign o_fifo_dataOut = mem[s_rd_ptr[ADDR_WIDTH-1:0]];
    assign s_wr_ptr_nf       = s_wr_ptr + 1;
    assign s_rd_ptr_nf       = s_rd_ptr + 1;
    assign o_fifo_empty      = (s_wr_ptr == s_rd_ptr);
    assign o_fifo_near_empty = (s_wr_ptr == s_rd_ptr_nf);
    assign o_fifo_full       = (s_wr_ptr[ADDR_WIDTH-1:0] == s_rd_ptr[ADDR_WIDTH-1:0] && s_wr_ptr[ADDR_WIDTH] != s_rd_ptr[ADDR_WIDTH]);
    assign o_fifo_near_full  = (s_wr_ptr_nf[ADDR_WIDTH-1:0] == s_rd_ptr[ADDR_WIDTH-1:0] && s_wr_ptr_nf[ADDR_WIDTH] != s_rd_ptr[ADDR_WIDTH]);


    assert property (@(posedge i_clk) disable iff (i_rst_n) !(i_wr_req && o_fifo_full))
    else $error("Write request on full FIFO at time %0t", $time);

    assert property (@(posedge i_clk) disable iff (i_rst_n) !(i_rd_req && o_fifo_empty))
    else $error("Read request on empty FIFO at time %0t", $time);

endmodule
