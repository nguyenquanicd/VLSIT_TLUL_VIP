class tlul_item extends uvm_sequence_item;
  `uvm_object_utils(tlul_item)
  rand bit [31:0] addr;
  rand bit [31:0] data;
  rand bit write;
  logic [31:0] result;
  bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_addr = 0;
  int unsigned opt_opcode = 4;
  int unsigned opt_size = 2;
  int unsigned opt_source = 0;
  function new(string name="tlul_item");
    super.new(name);
    addr=0; data=1; write=1;
  endfunction
endclass

class tlul_sample extends uvm_sequence_item;
  `uvm_object_utils(tlul_sample)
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
  logic a_ready;
  logic d_valid;
  logic [2:0] d_opcode;
  logic [3:0] d_source;
  logic [2:0] d_size;
  logic [31:0] d_data;
  logic d_denied;
  logic d_corrupt;
  time stamp;
  function new(string name="tlul_sample"); super.new(name); endfunction
endclass
