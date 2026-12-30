interface tlul_checker(
  input logic clk,
  input logic rst_n,
  input logic a_valid,
  input logic [2:0] a_opcode,
  input logic [2:0] a_param,
  input logic [2:0] a_size,
  input logic [3:0] a_source,
  input logic [31:0] a_address,
  input logic [3:0] a_mask,
  input logic [31:0] a_data,
  input logic a_corrupt,
  input logic d_ready,
  input logic a_ready,
  input logic d_valid,
  input logic [2:0] d_opcode,
  input logic [3:0] d_source,
  input logic [2:0] d_size,
  input logic [31:0] d_data,
  input logic d_denied,
  input logic d_corrupt
);
  timeunit 1ns; timeprecision 1ps;
  a_tlul_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    a_valid && !a_ready |=> a_valid && $stable({a_address,a_opcode,a_mask,a_data})) else $error(tlul_chk_pkg::CHECK_ID);
  c_tlul_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    (a_valid && a_ready) || (d_valid && d_ready));
  a_tlul_002: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
     (a_valid) |-> (a_opcode inside {0,1,4})) else $error(tlul_chk_pkg::FAULT_ID);
   c_tlul_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     (a_valid));
 endinterface
