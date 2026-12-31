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

  // Opt in before releasing reset. These checks assume connected pins.
  bit strict_pins=0;
  a_tlul_handshake: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1) |-> (!$isunknown({a_valid,a_ready,d_valid,d_ready}))) else $error("TLUL_PIN_HANDSHAKE");
  c_tlul_handshake_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1));
  a_tlul_request: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid) |-> (!$isunknown({a_opcode,a_param,a_size,a_source,a_address,a_mask,a_corrupt}) && a_size<=2 && a_param==0)) else $error("TLUL_PIN_REQUEST");
  c_tlul_request_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid));
  a_tlul_reply: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid) |-> (!$isunknown({d_opcode,d_size,d_source,d_denied,d_corrupt}) && d_size<=2 && d_opcode inside {0,1})) else $error("TLUL_PIN_REPLY");
  c_tlul_reply_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid));
  a_tlul_d_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid && !d_ready) |=> (d_valid && $stable({d_opcode,d_source,d_size,d_data,d_denied,d_corrupt}))) else $error("TLUL_PIN_D_HOLD");
  c_tlul_d_hold_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid && !d_ready));
  a_tlul_extra_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid && !a_ready) |=> ($stable({a_size,a_source,a_param,a_corrupt}))) else $error("TLUL_PIN_EXTRA_HOLD");
  c_tlul_extra_hold_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid && !a_ready));
endinterface
