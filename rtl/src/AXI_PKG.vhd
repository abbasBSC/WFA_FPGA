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

LIBRARY ieee;
USE ieee.std_logic_1164.all;


PACKAGE AXI_PKG IS

-- Axi Lite Slave 
CONSTANT    AXI_LITE_S_DATA_WIDTH : integer   := 32;
CONSTANT    AXI_LITE_S_ADDR_WIDTH : integer   := 32;

-- Axi Master
CONSTANT    AXI_M_ID_WIDTH        : integer   := 5;
CONSTANT    AXI_M_ADDR_WIDTH      : integer   := 64;
CONSTANT    AXI_M_DATA_WIDTH      : integer   := 1024;
CONSTANT    AXI_M_AWUSER_WIDTH    : integer   := 1;
CONSTANT    AXI_M_ARUSER_WIDTH    : integer   := 1;
CONSTANT    AXI_M_WUSER_WIDTH     : integer   := 1;
CONSTANT    AXI_M_RUSER_WIDTH     : integer   := 1;
CONSTANT    AXI_M_BUSER_WIDTH     : integer   := 1;


END AXI_PKG;


PACKAGE BODY AXI_PKG IS


END AXI_PKG;

