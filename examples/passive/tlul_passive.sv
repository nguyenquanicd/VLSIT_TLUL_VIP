package tlul_passive_pkg;
  timeunit 1ns; timeprecision 1ps;
  import uvm_pkg::*;
  import tlul_vip_pkg::*;
  `include "uvm_macros.svh"
  class tlul_passive extends uvm_env;
    `uvm_component_utils(tlul_passive)
    tlul_agent agent;
    function new(string name,uvm_component parent); super.new(name,parent); endfunction
    function void build_phase(uvm_phase phase);
      tlul_cfg cfg;
      super.build_phase(phase);
      cfg=new();
      if(!uvm_config_db #(virtual tlul_if)::get(this,"","vif",cfg.vif))
        `uvm_fatal("VIF","Set vif at the environment instance")
      cfg.mode=UVM_PASSIVE;
      uvm_config_db #(tlul_cfg)::set(this,"agent","cfg",cfg);
      agent=tlul_agent::type_id::create("agent",this);
    endfunction
    
  endclass
endpackage
