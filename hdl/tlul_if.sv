// SPDX-License-Identifier: Apache-2.0
interface tlul_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic a_valid;
  logic [2:0] a_opcode;
  logic [2:0] a_param;
  logic [2:0] a_size;
  logic [3:0] a_source;
  logic [31:0] a_address;
  logic [3:0] a_mask;
  logic [31:0] a_data;
  logic a_corrupt;
  logic d_ready;
  wire a_ready;
  wire d_valid;
  wire [2:0] d_opcode;
  wire [3:0] d_source;
  wire [2:0] d_size;
  wire [31:0] d_data;
  wire d_denied;
  wire d_corrupt;
  logic [31:0] a_user;
  wire [31:0] d_user;
  modport peer(input a_user, a_valid, a_opcode, a_param, a_size, a_source, a_address, a_mask, a_data, a_corrupt, d_ready, output d_user, a_ready, d_valid, d_opcode, d_source, d_size, d_data, d_denied, d_corrupt);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  task automatic idle();
    a_user=0;
    a_valid='0; a_opcode='0; a_param='0; a_size='0; a_source='0; a_address='0; a_mask='0; a_data='0; a_corrupt='0; d_ready='0; 
  endtask
  task automatic transfer(
    input bit [31:0] addr,
    input bit [31:0] data,
    input bit write,
    output logic [31:0] result);
    result='0;
    if (addr[1:0]!=0) $fatal(1,"Unaligned address");
    a_address=addr; a_opcode=write?0:4; a_size=2; a_mask=15;
    a_data=write?data:0; a_valid=1;
    do sample_edge(); while(a_ready!==1);
    tick(); a_valid=0; d_ready=1;
    do sample_edge(); while(d_valid!==1);
    if({d_denied,d_corrupt,d_source} !== '0 || d_opcode !== (write?3'd0:3'd1) || d_size!==3'd2)
      $error("TL response");
    if(!write) result=d_data;
    tick(); d_ready=0;
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, a_valid, a_opcode, a_param, a_size, a_source, a_address, a_mask, a_data, a_corrupt, d_ready, a_ready, d_valid, d_opcode, d_source, d_size, d_data, d_denied, d_corrupt;
    input a_user,d_user;
  endclocking
  tlul_checker u_checker (.*);
  `include "tlul_block.svh"
endinterface
