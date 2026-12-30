// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class tlul_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  logic [31:0] address;
  logic [3:0] source;
  logic [2:0] opcode;
  logic [2:0] param;
  logic [2:0] size;
  logic [3:0] mask;
  logic [31:0] request_user;
  logic [31:0] reply_user;
  logic [2:0] reply_size;
  logic [2:0] reply_opcode;
  logic corrupt;
  logic reply_corrupt;
  logic denied;
  string reason;
  `uvm_object_utils(tlul_transfer)
  virtual function void do_copy(uvm_object rhs);
    tlul_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    address=source.address;
    this.source=source.source;
    opcode=source.opcode;
    param=source.param;
    size=source.size;
    mask=source.mask;
    request_user=source.request_user;
    reply_user=source.reply_user;
    reply_size=source.reply_size;
    reply_opcode=source.reply_opcode;
    corrupt=source.corrupt;
    reply_corrupt=source.reply_corrupt;
    denied=source.denied;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    tlul_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(words!==other.words) return 0;
    if(address!==other.address) return 0;
    if(source!==other.source) return 0;
    if(opcode!==other.opcode) return 0;
    if(param!==other.param) return 0;
    if(size!==other.size) return 0;
    if(mask!==other.mask) return 0;
    if(request_user!==other.request_user) return 0;
    if(reply_user!==other.reply_user) return 0;
    if(reply_size!==other.reply_size) return 0;
    if(reply_opcode!==other.reply_opcode) return 0;
    if(corrupt!==other.corrupt) return 0;
    if(reply_corrupt!==other.reply_corrupt) return 0;
    if(denied!==other.denied) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="tlul_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    text={text,$sformatf(" address=%0h",address)};
    text={text,$sformatf(" source=%0h",source)};
    text={text,$sformatf(" opcode=%0h",opcode)};
    text={text,$sformatf(" param=%0h",param)};
    text={text,$sformatf(" size=%0h",size)};
    text={text,$sformatf(" mask=%0h",mask)};
    text={text,$sformatf(" request_user=%0h",request_user)};
    text={text,$sformatf(" reply_user=%0h",reply_user)};
    text={text,$sformatf(" reply_size=%0h",reply_size)};
    text={text,$sformatf(" reply_opcode=%0h",reply_opcode)};
    text={text,$sformatf(" corrupt=%0h",corrupt)};
    text={text,$sformatf(" reply_corrupt=%0h",reply_corrupt)};
    text={text,$sformatf(" denied=%0h",denied)};
    text={text," ",reason};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    recorder.record_field("address",address,$bits(address),UVM_HEX);
    recorder.record_field("source",source,$bits(source),UVM_HEX);
    recorder.record_field("opcode",opcode,$bits(opcode),UVM_HEX);
    recorder.record_field("param",param,$bits(param),UVM_HEX);
    recorder.record_field("size",size,$bits(size),UVM_HEX);
    recorder.record_field("mask",mask,$bits(mask),UVM_HEX);
    recorder.record_field("request_user",request_user,$bits(request_user),UVM_HEX);
    recorder.record_field("reply_user",reply_user,$bits(reply_user),UVM_HEX);
    recorder.record_field("reply_size",reply_size,$bits(reply_size),UVM_HEX);
    recorder.record_field("reply_opcode",reply_opcode,$bits(reply_opcode),UVM_HEX);
    recorder.record_field("corrupt",corrupt,$bits(corrupt),UVM_HEX);
    recorder.record_field("reply_corrupt",reply_corrupt,$bits(reply_corrupt),UVM_HEX);
    recorder.record_field("denied",denied,$bits(denied),UVM_HEX);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="tlul_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class tlul_monitor extends uvm_monitor;
  `uvm_component_utils(tlul_monitor)
  tlul_cfg cfg;
  uvm_analysis_port #(tlul_sample) samples;
  typedef tlul_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    tlul_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        expire_pending();
      pkt=tlul_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.a_user=cfg.vif.mon.a_user; pkt.d_user=cfg.vif.mon.d_user;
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
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask
  transfer_t pending[16][$];
  int unsigned late_d[16];
  function void timed_out(transfer_t item);
    item.malformed=1; item.reason="timeout";
    publish(item);
  endfunction
  function bit expired(transfer_t item);
    if(item==null) return 0;
    return cycle_count-item.start_cycle>=cfg.decode_limit;
  endfunction
  function void expire_pending();
    for(int i=0;i<16;i++) begin
      while(pending[i].size() && expired(pending[i][0])) begin
        timed_out(pending[i].pop_front());
        late_d[i]++;
      end
    end
  endfunction
  function void flush_decoder();
    for(int i=0;i<16;i++) begin pending[i].delete(); late_d[i]=0; end
  endfunction

  function void decode_step(tlul_sample p);
    transfer_t item;
    int lane_bits;
    if(p.a_valid===1 && p.a_ready===1) begin
      item=begin_transfer("exchange");
      item.address=p.a_address; item.source=p.a_source; item.opcode=p.a_opcode;
      item.param=p.a_param; item.size=p.a_size; item.mask=p.a_mask;
      item.request_user=p.a_user; item.corrupt=p.a_corrupt; item.words.push_back(p.a_data);
      if($isunknown(p.a_source)) begin
        item.malformed=1; item.reason="unknown A source"; publish(item);
      end else begin
        lane_bits=((1<<(1<<p.a_size))-1)<<p.a_address[1:0];
        if($isunknown({p.a_opcode,p.a_size,p.a_address,p.a_mask,p.a_param,p.a_corrupt}) ||
           !(p.a_opcode inside {0,1,4}) || p.a_param!=0 || p.a_size>2 ||
           p.a_address%(1<<p.a_size) || (p.a_mask & ~lane_bits) ||
           (p.a_opcode!=1 && p.a_mask!=lane_bits)) begin
          item.malformed=1; item.reason="invalid request";
        end
        if((pending[p.a_source].size() || late_d[p.a_source]) &&
           !(p.d_valid===1 && p.d_ready===1 && p.d_source===p.a_source)) begin
          item.malformed=1; item.reason="source still outstanding";
        end
        pending[p.a_source].push_back(item);
      end
    end
    if(p.d_valid===1 && p.d_ready===1) begin
      if(!$isunknown(p.d_source) && late_d[p.d_source]) begin
        late_d[p.d_source]--; return;
      end
      if($isunknown(p.d_source) || !pending[p.d_source].size()) begin
        item=begin_transfer("unmatched_d"); item.source=p.d_source;
        item.malformed=1; item.reason="unmatched D source";
      end else begin
        item=pending[p.d_source].pop_front();
        if(p.d_size!==item.size || p.d_opcode!==(item.opcode==4?3'd1:3'd0) ||
           $isunknown({p.d_denied,p.d_corrupt})) begin
          item.malformed=1; item.reason="invalid D response";
        end
      end
      item.reply_user=p.d_user; item.reply_size=p.d_size; item.reply_opcode=p.d_opcode;
      item.denied=p.d_denied; item.reply_corrupt=p.d_corrupt;
      item.words.push_back(p.d_data); publish(item);
    end
  endfunction
endclass
