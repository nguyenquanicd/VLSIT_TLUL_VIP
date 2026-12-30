// SPDX-License-Identifier: Apache-2.0
class tlul_responder extends uvm_component;
  `uvm_component_utils(tlul_responder)
  virtual tlul_responder_if vif;
  uvm_analysis_port #(tlul_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual tlul_responder_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing tlul_responder_if")
  endfunction
  task post(tlul_responder_pkg::packet response);
    tlul_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function bit reply_to(tlul_responder_pkg::packet request,response);
    return vif.reply_to(request,response);
  endfunction
  task run_phase(uvm_phase phase);
    tlul_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass
