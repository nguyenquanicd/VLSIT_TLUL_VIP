class tlul_monitor extends uvm_monitor;
  `uvm_component_utils(tlul_monitor)
  tlul_cfg cfg;
  uvm_analysis_port #(tlul_sample) samples;
  function new(string name,uvm_component parent);
    super.new(name,parent); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    tlul_sample pkt;
    forever begin
      @(cfg.vif.mon);
      if(cfg.vif.mon.rst_n!==1) continue;
      pkt=tlul_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.a_valid=cfg.vif.mon.a_valid;
      pkt.a_opcode=cfg.vif.mon.a_opcode;
      pkt.a_param=cfg.vif.mon.a_param;
      pkt.a_size=cfg.vif.mon.a_size;
      pkt.a_source=cfg.vif.mon.a_source;
      pkt.a_address=cfg.vif.mon.a_address;
      pkt.a_mask=cfg.vif.mon.a_mask;
      pkt.a_data=cfg.vif.mon.a_data;
      pkt.a_corrupt=cfg.vif.mon.a_corrupt;
      pkt.d_ready=cfg.vif.mon.d_ready;
      pkt.a_ready=cfg.vif.mon.a_ready;
      pkt.d_valid=cfg.vif.mon.d_valid;
      pkt.d_opcode=cfg.vif.mon.d_opcode;
      pkt.d_source=cfg.vif.mon.d_source;
      pkt.d_size=cfg.vif.mon.d_size;
      pkt.d_data=cfg.vif.mon.d_data;
      pkt.d_denied=cfg.vif.mon.d_denied;
      pkt.d_corrupt=cfg.vif.mon.d_corrupt;
      samples.write(pkt);
    end
  endtask
endclass
