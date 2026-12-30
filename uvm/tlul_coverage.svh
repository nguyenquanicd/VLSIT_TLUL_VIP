class tlul_coverage extends uvm_subscriber #(tlul_sample);
  `uvm_component_utils(tlul_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(tlul_sample t);
    pin_cg.sample(t.a_valid,t.a_ready);
  endfunction
endclass

class tlul_transfer_coverage extends uvm_subscriber #(tlul_transfer);
  `uvm_component_utils(tlul_transfer_coverage)
  typedef tlul_transfer item_t;
  // COV-TLUL-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-TLUL-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_opcode: coverpoint x.opcode{ bins full_put={0}; bins partial_put={1}; bins get_op={4}; }
    cp_size: coverpoint x.size{ bins supported[]={0,1,2}; }
    cp_mask: coverpoint x.mask { option.auto_bin_max=16; }
    cp_denied: coverpoint x.denied { option.auto_bin_max=16; }
    cp_reply_corrupt: coverpoint x.reply_corrupt { option.auto_bin_max=16; }
    cp_source: coverpoint x.source { option.auto_bin_max=16; }
    by_length: cross cp_opcode,span;
    by_size: cross cp_opcode,cp_size;
    by_mask: cross cp_opcode,cp_mask;
    by_denied: cross cp_opcode,cp_denied;
    by_reply_corrupt: cross cp_opcode,cp_reply_corrupt;
    by_source: cross cp_opcode,cp_source;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.words.size());
  endfunction
endclass
