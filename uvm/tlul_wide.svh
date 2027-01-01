// SPDX-License-Identifier: Apache-2.0
// Source and target components can be instantiated independently.
class tlul_wide_item #(int AW=32,DW=64,SW=8,UW=64) extends uvm_sequence_item;
  typedef tlul_wide_item #(AW,DW,SW,UW) self_t;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) types_t;
  `uvm_object_param_utils(self_t)
  typedef types_t::request_t request_t;
  typedef types_t::response_t response_t;
  request_t items[$];
  logic [UW-1:0] users[$],flips[$],returned[$],syndromes[$];
  response_t replies[$];
  // A nonzero pool permits recycling through the mapped driver.
  int unsigned source_pool_size;
  bit bypass_busy,order_overlaps;
  int unsigned max_live;
  bit ready_pattern[$];
  int unsigned release_cycles[$];
  int unsigned issue_order[$],completion_order[$],skipped[$];
  request_t offered_items[$];
  typedef types_t::dependency_t dependency_t;
  dependency_t dependencies[$];
  int unsigned known_gets[$];
  function bit depend(int unsigned parent,child,bit require_ok=1,
                      int unsigned src_lane=0,dst_lane=0,bytes=0);
    dependency_t dep;
    if(parent>=child || child>=items.size()) return 0;
    dep='{parent,child,src_lane,dst_lane,bytes,require_ok};
    dependencies.push_back(dep);
    return 1;
  endfunction
  // Place a fence before the first item of a new group. Call after
  // constructing the window so every successor is represented.
  function bit fence(int unsigned boundary,bit require_ok=0);
    if(!boundary || boundary>=items.size()) return 0;
    for(int j=boundary;j<items.size();j++)
      for(int i=0;i<boundary;i++) void'(depend(i,j,require_ok));
    return 1;
  endfunction
  // Generate one aligned TL-UL request per chunk, with one source per
  // outstanding request. Refuse a collision before modifying the window.
  function bit append_bytes(input bit wr,input bit [AW-1:0] address,
      input bit [SW-1:0] first_source,input logic [7:0] bytes[$],
      input logic [UW-1:0] user='0,input logic [UW-1:0] flip='0,
      input bit enabled[$]={},input bit force_partial=0);
    bit [AW:0] cursor;
    bit [SW:0] tag;
    int unsigned next_in_pool;
    bit used[bit[SW-1:0]];
    request_t proposed[$];
    int unsigned consumed,width,sz,lane;
    if(!bytes.size() || users.size()!=items.size() || (flips.size() && flips.size()!=items.size()))
      return 0;
    if((!wr && (enabled.size() || force_partial)) ||
       (enabled.size() && enabled.size()!=bytes.size())) return 0;
    if(source_pool_size && ((SW+33)'(first_source)+source_pool_size-1)>{SW{1'b1}})
      return 0;
    next_in_pool=0;
    foreach(items[i]) used[items[i].source]=1;
    cursor=address; tag=first_source; consumed=0;
    while(consumed<bytes.size()) begin
      request_t op;
      bit partial;
      if(cursor[AW]) return 0;
      partial=force_partial;
      width=1; sz=0;
      while(width<DW/8 && cursor%(2*width)==0 && consumed+2*width<=bytes.size() &&
            sz<AW) begin width*=2; sz++; end
      op='0; op.source=tag[SW-1:0]; op.address=cursor[AW-1:0];
      op.opcode=wr?0:4; op.size=sz; lane=cursor%(DW/8);
      for(int k=0;k<width;k++) begin
        if(enabled.size() && !enabled[consumed+k]) begin
          partial=1; continue;
        end
        op.mask[lane+k]=1;
        if(wr) op.data[8*(lane+k)+:8]=bytes[consumed+k];
      end
      cursor+=width; consumed+=width;
      // Do not spend an ID or touch a peripheral on an empty write.
      if(!op.mask) continue;
      if(tag[SW] || (!source_pool_size && used.exists(tag[SW-1:0]))) return 0;
      if(partial) op.opcode=1;
      proposed.push_back(op);
      tag++; next_in_pool++;
      if(source_pool_size && next_in_pool==source_pool_size) begin
        next_in_pool=0; tag=first_source;
      end
    end
    if(!proposed.size()) return 1;
    if(!flips.size()) repeat(items.size()) flips.push_back('0);
    foreach(proposed[i]) begin
      items.push_back(proposed[i]); users.push_back(user); flips.push_back(flip);
    end
    return 1;
  endfunction
  // Build both halves privately so a bad range or source collision
  // cannot leave a partial window. Addresses are byte addresses.
  function bit append_copy(input bit [AW-1:0] from_addr,to_addr,
      input int unsigned length,input bit [SW-1:0] read_source,write_source,
      input bit snapshot=1,input logic [UW-1:0] read_user='0,write_user='0);
    return append_scatter_copy('{from_addr},'{length},'{to_addr},'{length},
                               read_source,write_source,read_user,write_user,snapshot);
  endfunction

  // Concatenate input spans and repartition the byte stream at output boundaries.
  function bit append_scatter_copy(input bit [AW-1:0] inputs_q[$],
      input int unsigned input_lengths[$],input bit [AW-1:0] outputs_q[$],
      input int unsigned output_lengths[$],input bit [SW-1:0] read_source,write_source,
      input logic [UW-1:0] read_user='0,write_user='0,input bit snapshot=1);
    self_t plan;
    logic [7:0] zeros[$];
    int first,split_at,rd,wr;
    int unsigned ro,wo;
    longint unsigned totals[2];
    bit [AW+32:0] limit,stop;
    if(!inputs_q.size() || !outputs_q.size() ||
       inputs_q.size()!=input_lengths.size() || outputs_q.size()!=output_lengths.size()) return 0;
    limit=(AW+33)'(1)<<AW;
    for(int side_idx=0;side_idx<2;side_idx++) begin
      totals[side_idx]=0;
      for(int i=0;i<(side_idx?outputs_q.size():inputs_q.size());i++) begin
        bit [AW-1:0] base;
        int unsigned n;
        base=side_idx?outputs_q[i]:inputs_q[i];
        n=side_idx?output_lengths[i]:input_lengths[i];
        stop=base; stop+=n;
        totals[side_idx]+=n;
        if($isunknown(n) || !n || stop>limit || totals[side_idx]>32'h7fffffff) return 0;
        if(side_idx) for(int j=0;j<i;j++)
          if(outputs_q[j]<stop && (AW+33)'(outputs_q[j])+output_lengths[j]>base)
            return 0;
      end
    end
    if(totals[0]!=totals[1]) return 0;
    plan=new("copy_plan");
    plan.source_pool_size=source_pool_size;
    plan.items=items; plan.users=users; plan.flips=flips;
    first=items.size(); split_at=first;
    for(int side_idx=0;side_idx<2;side_idx++) begin
      bit [SW+32:0] tag;
      tag=side_idx?write_source:read_source;
      for(int i=0;i<(side_idx?outputs_q.size():inputs_q.size());i++) begin
        int prior;
        prior=plan.items.size();
        zeros.delete();
        repeat(side_idx?output_lengths[i]:input_lengths[i]) zeros.push_back(0);
        if(tag>{SW{1'b1}} || !plan.append_bytes(side_idx!=0,
           side_idx?outputs_q[i]:inputs_q[i],tag[SW-1:0],zeros,
           side_idx?write_user:read_user)) return 0;
        if(!source_pool_size) tag+=plan.items.size()-prior;
      end
      if(!side_idx) split_at=plan.items.size();
    end
    // Intersect the read and write partitions in logical byte order.
    rd=first; wr=split_at; ro=0; wo=0;
    while(rd<split_at && wr<plan.items.size()) begin
      int unsigned nr,nw,take;
      nr=(1<<plan.items[rd].size)-ro;
      nw=(1<<plan.items[wr].size)-wo;
      take=nr<nw?nr:nw;
      if(!plan.depend(rd,wr,1,plan.items[rd].address%(DW/8)+ro,
                      plan.items[wr].address%(DW/8)+wo,take)) return 0;
      if(take==nr) begin rd++; ro=0; end else ro+=take;
      if(take==nw) begin wr++; wo=0; end else wo+=take;
    end
    if(rd!=split_at || wr!=plan.items.size()) return 0;
    if(snapshot) begin
      // A successful first Put gates the rest, avoiding an all-pairs fence.
      for(int i=first;i<split_at;i++) begin
        plan.known_gets.push_back(i);
        if(!plan.depend(i,split_at)) return 0;
      end
      for(int i=split_at+1;i<plan.items.size();i++)
        if(!plan.depend(split_at,i)) return 0;
    end else begin
      // Physical hazards use address order, while forwarding above uses list order.
      typedef struct packed {
        bit [AW:0] low,high;
        int index;
      } extent_t;
      extent_t reads[$],writes[$];
      int first_live;
      for(int i=first;i<plan.items.size();i++) begin
        extent_t interval;
        interval.low=plan.items[i].address;
        interval.high=interval.low+((AW+1)'(1)<<plan.items[i].size);
        interval.index=i;
        if(i<split_at) reads.push_back(interval);
        else writes.push_back(interval);
      end
      reads.sort() with (item.low);
      writes.sort() with (item.low);
      first_live=0;
      foreach(writes[i]) begin
        while(first_live<reads.size() && reads[first_live].high<=writes[i].low) first_live++;
        for(int j=first_live;j<reads.size() && reads[j].low<writes[i].high;j++) begin
          if(reads[j].high>writes[i].low &&
             !plan.depend(reads[j].index,writes[i].index)) return 0;
        end
      end
    end
    items=plan.items; users=plan.users; flips=plan.flips;
    foreach(plan.dependencies[i]) dependencies.push_back(plan.dependencies[i]);
    foreach(plan.known_gets[i]) known_gets.push_back(plan.known_gets[i]);
    return 1;
  endfunction
  int unsigned budget=200000;
  int status;
  time started,finished;
  // Partial windows are indexed by original operation, never by a reused ID.
  localparam bit [7:0] NOT_ISSUED=1,OUTSTANDING=2,DEPENDENCY_SKIP=4,
      BAD_RESPONSE=8,DENIED=16,CORRUPT=32,BAD_INTEGRITY=64,UNKNOWN_BYTE=128;
  function bit read_results(input int unsigned first,count,output logic [7:0] bytes[$],
                            output bit [7:0] flags[$]);
    bit [7:0] state[];
    bytes.delete(); flags.delete();
    if(!count || first>=items.size() || count>items.size()-first ||
       replies.size()!=items.size() || syndromes.size()!=items.size()) return 0;
    state=new[items.size()];
    foreach(state[i]) state[i]=NOT_ISSUED;
    foreach(issue_order[k]) begin
      if(issue_order[k]>=items.size() || state[issue_order[k]]!=NOT_ISSUED) return 0;
      state[issue_order[k]]=OUTSTANDING;
    end
    foreach(skipped[k]) begin
      if(skipped[k]>=items.size() || state[skipped[k]]!=NOT_ISSUED) return 0;
      state[skipped[k]]=DEPENDENCY_SKIP;
    end
    foreach(completion_order[k]) begin
      int unsigned i;
      i=completion_order[k];
      if(i>=items.size() || state[i]!=OUTSTANDING) return 0;
      state[i]=0;
      if(replies[i].source!==items[i].source || replies[i].opcode!==3'd1 ||
         replies[i].size!==items[i].size) state[i]|=BAD_RESPONSE;
      if(replies[i].denied!==0) state[i]|=DENIED;
      if(replies[i].corrupt!==0) state[i]|=CORRUPT;
      if(syndromes[i]!==0) state[i]|=BAD_INTEGRITY;
    end
    for(int i=first;i<first+count;i++) begin
      int lane,width;
      if(items[i].opcode!==4 || $isunknown({items[i].address,items[i].size}) ||
         items[i].size>$clog2(DW/8)) return 0;
      lane=items[i].address%(DW/8); width=1<<items[i].size;
      if(lane+width>DW/8) return 0;
    end
    for(int i=first;i<first+count;i++) begin
      int lane;
      lane=items[i].address%(DW/8);
      for(int j=0;j<(1<<items[i].size);j++) begin
        logic [7:0] value;
        bit [7:0] code;
        code=state[i];
        value=replies[i].data[8*(lane+j)+:8];
        if(!code && $isunknown(value)) code=UNKNOWN_BYTE;
        bytes.push_back(code?'x:value);
        flags.push_back(code);
      end
    end
    return 1;
  endfunction

  function bit read_bytes(input int unsigned first,count,output logic [7:0] bytes[$]);
    bytes.delete();
    if(status || !count || first>=items.size() || count>items.size()-first ||
       replies.size()!=items.size()) return 0;
    for(int i=first;i<first+count;i++) begin
      int lane,width;
      lane=items[i].address%(DW/8); width=1<<items[i].size;
      if(items[i].opcode!==4 || lane+width>DW/8 || replies[i].source!==items[i].source)
        begin bytes.delete(); return 0; end
      for(int k=0;k<width;k++) bytes.push_back(replies[i].data[8*(lane+k)+:8]);
    end
    return 1;
  endfunction
  function new(string name="tlul_wide_item");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    self_t src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Incompatible window type")
    super.do_copy(rhs);
    items=src.items;
    users=src.users;
    flips=src.flips;
    replies=src.replies;
    returned=src.returned;
    syndromes=src.syndromes;
    source_pool_size=src.source_pool_size;
    bypass_busy=src.bypass_busy;
    order_overlaps=src.order_overlaps;
    max_live=src.max_live;
    ready_pattern=src.ready_pattern;
    release_cycles=src.release_cycles;
    skipped=src.skipped; dependencies=src.dependencies;
    known_gets=src.known_gets;
    offered_items=src.offered_items;
    issue_order=src.issue_order;
    completion_order=src.completion_order;
    budget=src.budget;
    status=src.status;
    started=src.started;
    finished=src.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    self_t other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(items!==other.items) return 0;
    if(users!==other.users) return 0;
    if(flips!==other.flips) return 0;
    if(replies!==other.replies) return 0;
    if(returned!==other.returned) return 0;
    if(syndromes!==other.syndromes) return 0;
    if(source_pool_size!==other.source_pool_size) return 0;
    if(bypass_busy!==other.bypass_busy) return 0;
    if(order_overlaps!==other.order_overlaps) return 0;
    if(max_live!==other.max_live) return 0;
    if(ready_pattern!==other.ready_pattern || release_cycles!==other.release_cycles) return 0;
    if(known_gets!==other.known_gets) return 0;
    if(dependencies!==other.dependencies || skipped!==other.skipped ||
       offered_items!==other.offered_items) return 0;
    if(issue_order!==other.issue_order) return 0;
    if(completion_order!==other.completion_order) return 0;
    if(budget!==other.budget) return 0;
    if(status!==other.status) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    return $sformatf("tlul window count=%0d status=%0d start=%0t end=%0t",items.size(),status,started,finished);
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_string("window",convert2string());
  endfunction
endclass

class tlul_wide_seq #(int AW=32,DW=64,SW=8,UW=64) extends uvm_sequence #(tlul_wide_item #(AW,DW,SW,UW));
  typedef tlul_wide_seq #(AW,DW,SW,UW) self_t;
  typedef tlul_wide_item #(AW,DW,SW,UW) item_t;
  `uvm_object_param_utils(self_t)
  item_t command;
  function new(string name="tlul_wide_seq");
    super.new(name);
    command=item_t::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("COMMAND","Missing window")
    start_item(command);
    finish_item(command);
  endtask
endclass

class tlul_wide_driver #(int AW=32,DW=64,SW=8,UW=64) extends uvm_driver #(tlul_wide_item #(AW,DW,SW,UW));
  typedef tlul_wide_driver #(AW,DW,SW,UW) self_t;
  typedef virtual tlul_mapped_if #(AW,DW,SW,UW) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  task run_phase(uvm_phase phase);
    vif.a_valid=0; vif.d_ready=0;
    forever begin
      seq_item_port.get_next_item(req);
      req.started=$time;
      vif.exchange_with_flips(req.items,req.users,req.flips,req.budget,
                              req.replies,req.returned,req.syndromes,req.status,req.source_pool_size!=0,
                              req.bypass_busy,req.order_overlaps,req.max_live,req.ready_pattern,req.dependencies,req.known_gets,
                              req.release_cycles);
      req.offered_items=vif.offered_items; req.skipped=vif.skipped;
      req.issue_order=vif.issue_order; req.completion_order=vif.completion_order;
      req.finished=$time;
      seq_item_port.item_done();
    end
  endtask
endclass

class tlul_wide_source #(int AW=32,DW=64,SW=8,UW=64) extends uvm_agent;
  typedef tlul_wide_source #(AW,DW,SW,UW) self_t;
  typedef virtual tlul_mapped_if #(AW,DW,SW,UW) vif_t;
  typedef tlul_wide_driver #(AW,DW,SW,UW) driver_t;
  typedef uvm_sequencer #(tlul_wide_item #(AW,DW,SW,UW)) sequencer_t;
  `uvm_component_param_utils(self_t)
  driver_t driver;
  sequencer_t sequencer;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(get_is_active()!=UVM_ACTIVE) return;
    driver=driver_t::type_id::create("driver",this);
    sequencer=sequencer_t::type_id::create("sequencer",this);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",driver.vif) || driver.vif==null)
      `uvm_fatal("VIF","Missing typed source interface")
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(driver!=null) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass

class tlul_wide_notice #(int AW=32,DW=64,SW=8,UW=64) extends uvm_object;
  typedef tlul_wide_notice #(AW,DW,SW,UW) self_t;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) types_t;
  typedef types_t::captured_t captured_t;
  `uvm_object_param_utils(self_t)
  captured_t value;
  function new(string name="tlul_wide_notice");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    self_t src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Incompatible request type")
    super.do_copy(rhs);
    value=src.value;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    self_t other;
    if(!$cast(other,rhs) || other==null) return 0;
    return value===other.value;
  endfunction
endclass

class tlul_wide_target #(int AW=32,DW=64,SW=8,UW=64) extends uvm_component;
  typedef tlul_wide_target #(AW,DW,SW,UW) self_t;
  typedef virtual tlul_mapped_if #(AW,DW,SW,UW) vif_t;
  typedef tlul_wide_notice #(AW,DW,SW,UW) notice_t;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) types_t;
  typedef types_t::reply_t reply_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(notice_t) observed;
  protected notice_t issued[longint unsigned];
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif) || vif==null)
      `uvm_fatal("VIF","Missing typed target interface")
  endfunction
  function bit reply_to(input notice_t request,input reply_t response);
    longint unsigned ticket;
    if(request==null || vif.rst_n!==1) return 0;
    ticket=request.value.ticket;
    if(!issued.exists(ticket) || issued[ticket]!=request) return 0;
    response.ticket=ticket;
    if(!vif.pending.try_put(response)) return 0;
    issued.delete(ticket);
    return 1;
  endfunction
  task run_phase(uvm_phase phase);
    fork
      vif.target();
      forever begin
        notice_t message;
        message=notice_t::type_id::create("request");
        vif.captured.get(message.value);
        if(vif.rst_n===1) begin
          issued[message.value.ticket]=message;
          observed.write(message);
        end
      end
      forever begin
        @(negedge vif.rst_n);
        issued.delete();
      end
    join
  endtask
endclass

// Passive, by-value transactions. No ownership of target mailboxes.
class tlul_wide_monitor #(int AW=32,DW=64,SW=8,UW=64) extends uvm_monitor;
  typedef tlul_wide_monitor #(AW,DW,SW,UW) self_t;
  typedef virtual tlul_mapped_if #(AW,DW,SW,UW) vif_t;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) types_t;
  typedef struct packed {
    types_t::request_t request;
    types_t::response_t response;
    logic [UW-1:0] a_user,d_user,a_syndrome,d_syndrome;
    bit have_a,have_d,reset_abort,malformed;
    longint unsigned issued,finished;
    longint unsigned a_wait,d_wait;
    bit changed_a,changed_d;
  } observation_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(observation_t) transfers;
  typedef observation_t source_queue_t[$];
  protected source_queue_t outstanding[bit[SW-1:0]];
  protected longint unsigned cycle_count;
  protected longint unsigned a_wait,d_wait;
  protected types_t::request_t held_a;
  protected types_t::response_t held_d;
  protected logic [UW-1:0] held_a_user,held_d_user;
  protected bit changed_a,changed_d;

  function new(string name,uvm_component parent);
    super.new(name,parent);
    transfers=new("transfers",this);
  endfunction
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing mapped TL-UL interface")
  endfunction
  protected function void observe_a();
    observation_t entry;
    entry='0;
    entry.have_a=1; entry.issued=cycle_count;
    entry.a_wait=a_wait; entry.changed_a=changed_a;
    entry.request=vif.a; entry.a_user=vif.a_user;
    entry.a_syndrome=vif.request_map.syndrome(vif.a,vif.a_user);
    entry.malformed=vif.request_error(vif.a);
    if($isunknown(vif.a.source)) begin
      entry.malformed=1; entry.finished=cycle_count;
      transfers.write(entry);
    end else begin
      if(outstanding.exists(vif.a.source)) entry.malformed=1;
      else outstanding[vif.a.source]={};
      outstanding[vif.a.source].push_back(entry);
    end
  endfunction
  protected function void observe_d();
    observation_t entry;
    entry='0;
    if(!$isunknown(vif.d.source) && outstanding.exists(vif.d.source)) begin
      entry=outstanding[vif.d.source].pop_front();
      if(!outstanding[vif.d.source].size()) outstanding.delete(vif.d.source);
      entry.malformed|=vif.d.size!==entry.request.size ||
         vif.d.opcode!==(entry.request.opcode==4?3'd1:3'd0);
    end else entry.malformed=1;
    entry.have_d=1; entry.finished=cycle_count;
    entry.d_wait=d_wait; entry.changed_d=changed_d;
    entry.response=vif.d; entry.d_user=vif.d_user;
    entry.d_syndrome=vif.response_map.syndrome(vif.d,vif.d_user);
    transfers.write(entry);
  endfunction
  task run_phase(uvm_phase phase);
    bit take_a,take_d;
    forever begin
      @(posedge vif.clk or negedge vif.rst_n);
      cycle_count++;
      if(vif.rst_n!==1) begin
        foreach(outstanding[k]) begin
          while(outstanding[k].size()) begin
            observation_t entry;
            entry=outstanding[k].pop_front();
            entry.reset_abort=1; entry.finished=cycle_count;
            transfers.write(entry);
          end
        end
        outstanding.delete();
        a_wait=0; d_wait=0; changed_a=0; changed_d=0;
        continue;
      end
      take_a=vif.a_valid===1 && vif.a_ready===1;
      take_d=vif.d_valid===1 && vif.d_ready===1;
      // Count consecutive channel stalls through the accepted offer.
      // Record replacements independently of protocol or integrity errors.
      if(vif.a_valid===1) begin
        if(!a_wait) begin held_a=vif.a; held_a_user=vif.a_user; end
        else changed_a|=vif.a!==held_a || vif.a_user!==held_a_user;
        if(!take_a) a_wait++;
      end
      if(vif.d_valid===1) begin
        if(!d_wait) begin held_d=vif.d; held_d_user=vif.d_user; end
        else changed_d|=vif.d!==held_d || vif.d_user!==held_d_user;
        if(!take_d) d_wait++;
      end
      // Capture A before D to flag reuse on an older D completion edge
      // and to pair a legal zero-latency reply when the source was idle.
      if(take_a) observe_a();
      if(take_d) observe_d();
      if(take_a || vif.a_valid!==1) begin a_wait=0; changed_a=0; end
      if(take_d || vif.d_valid!==1) begin d_wait=0; changed_d=0; end
    end
  endtask
endclass

class tlul_reg_sample extends uvm_sequence_item;
  `uvm_object_utils(tlul_reg_sample)
  uvm_reg_bus_op operation;
  function new(string name="tlul_reg_sample");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    tlul_reg_sample src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected map sample")
    super.do_copy(rhs); operation=src.operation;
  endfunction
endclass

// Register-map bytes occupy the low bits of rw.data and rw.byte_en.
// Translate them to physical bus lanes before giving ownership to the driver.
class tlul_wide_reg_adapter #(int AW=32,DW=64,SW=8,UW=64,MAP_BYTES=(DW>64?8:DW/8)) extends uvm_reg_adapter;
  typedef tlul_wide_reg_adapter #(AW,DW,SW,UW,MAP_BYTES) self_t;
  typedef tlul_wide_item #(AW,DW,SW,UW) item_t;
  `uvm_object_param_utils(self_t)
  localparam int B=DW/8,SIZE=$clog2(MAP_BYTES);
  int unsigned budget=200000;
  bit [SW-1:0] source;
  bit [UW-1:0] user;
  function new(string name="tlul_wide_reg_adapter");
    super.new(name);
    supports_byte_enable=1; provides_responses=0;
    if(MAP_BYTES<1 || MAP_BYTES>B || (MAP_BYTES&(MAP_BYTES-1)) ||
       MAP_BYTES*8>$bits(uvm_reg_data_t) || AW<SIZE)
      `uvm_fatal("RAL_WIDTH","Invalid register map width")
  endfunction

  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    item_t q;
    item_t::request_t op;
    int lane;
    bit wr;
    logic [DW-1:0] value;
    logic [B-1:0] mask;
    if((rw.addr>>AW)!=0 || rw.addr%MAP_BYTES || rw.n_bits>MAP_BYTES*8 || !budget) begin
      `uvm_fatal("RAL_MAP","Check map alignment, address range, data width and cycle budget")
      return null;
    end
    q=item_t::type_id::create("reg_access"); q.budget=budget;
    lane=rw.addr%B; wr=rw.kind inside {UVM_WRITE,UVM_BURST_WRITE}; mask='0; value='0;
    for(int i=0;i<MAP_BYTES;i++) begin
      mask[lane+i]=!wr || rw.byte_en[i];
      if(wr && mask[lane+i]) value[8*(lane+i)+:8]=rw.data[8*i+:8];
    end
    if(!mask) begin
      `uvm_fatal("RAL_MASK","No enabled lane in register write")
      return null;
    end
    op='0; op.address=rw.addr; op.source=source; op.size=SIZE;
    op.opcode=wr?($countones(mask)==MAP_BYTES?0:1):4;
    op.mask=mask; op.data=value;
    q.items.push_back(op); q.users.push_back(user);
    return q;
  endfunction

  virtual function void bus2reg(uvm_sequence_item bus_item,ref uvm_reg_bus_op rw);
    item_t q;
    item_t::request_t op;
    bit wr,ok;
    int lane;
    logic [DW-1:0] value;
    logic [B-1:0] mask;
    tlul_reg_sample sample_item;
    if($cast(sample_item,bus_item) && sample_item!=null) begin
      rw=sample_item.operation;
      if(rw.n_bits!=8*MAP_BYTES || rw.addr%MAP_BYTES) rw.status=UVM_NOT_OK;
      return;
    end
    rw.status=UVM_NOT_OK; rw.data='0; rw.byte_en='0;
    if(!$cast(q,bus_item) || q==null) begin
      `uvm_error("RAL_ITEM","Unexpected register bus transaction")
      return;
    end
    mask='0; value='0; ok=0;
    if(q.items.size()!=1) return;
    op=q.items[0];
    if(op.size!==SIZE || !(op.opcode inside {0,1,4}) || $isunknown(op.opcode)) return;
    rw.addr=op.address; wr=op.opcode!=4; mask=op.mask;
    if(wr) value=op.data;
    if(q.replies.size()==1 && q.syndromes.size()==1) begin
      if(!wr) value=q.replies[0].data;
      ok=q.replies[0].source===op.source && q.replies[0].size===op.size &&
         q.replies[0].opcode===(wr?3'd0:3'd1) && !q.replies[0].denied &&
         !q.replies[0].corrupt && q.syndromes[0]===0;
    end
    if(rw.addr%MAP_BYTES) return;
    lane=rw.addr%B; rw.n_bits=8*MAP_BYTES; rw.kind=wr?UVM_WRITE:UVM_READ;
    if(q.status!=0 || !ok || (wr && $isunknown(mask))) return;
    rw.status=UVM_IS_OK;
    for(int i=0;i<MAP_BYTES;i++) begin
      rw.byte_en[i]=!wr || mask[lane+i];
      if(rw.byte_en[i]) begin
        rw.data[8*i+:8]=value[8*(lane+i)+:8];
        if($isunknown(value[8*(lane+i)+:8])) rw.status=UVM_HAS_X;
      end
    end
  endfunction
endclass

// Bridge completed bus observations to the standard UVM register predictor.
// Keep the original transfer on the monitor port for protocol consumers.
class tlul_wide_reg_feed #(int AW=32,DW=64,SW=8,UW=64,MAP_BYTES=(DW>64?8:DW/8))
    extends uvm_subscriber #(tlul_wide_monitor #(AW,DW,SW,UW)::observation_t);
  typedef tlul_wide_reg_feed #(AW,DW,SW,UW,MAP_BYTES) self_t;
  typedef tlul_wide_monitor #(AW,DW,SW,UW)::observation_t observation_t;
  `uvm_component_param_utils(self_t)
  localparam int B=DW/8;
  uvm_analysis_port #(tlul_reg_sample) accesses;
  longint unsigned rejected,published,partial;
  bit full_words_only=0;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    accesses=new("accesses",this);
    if(MAP_BYTES<1 || MAP_BYTES>B || (MAP_BYTES&(MAP_BYTES-1)) ||
       MAP_BYTES*8>$bits(uvm_reg_data_t) || AW<$clog2(MAP_BYTES) || AW>$bits(uvm_reg_addr_t))
      `uvm_fatal("RAL_WIDTH","Invalid passive register map geometry")
  endfunction
  protected function void split_beat(logic wr,logic [AW-1:0] address,
      logic [DW-1:0] data,logic [B-1:0] lanes);
    if($isunknown({wr,address,lanes})) begin rejected++; return; end
    for(int offset=0;offset<B;offset+=MAP_BYTES) begin
      tlul_reg_sample s;
      bit bad;
      if(!(lanes[offset+:MAP_BYTES])) continue;
      if(!(&lanes[offset+:MAP_BYTES])) begin
        partial++;
        if(full_words_only) begin rejected++; continue; end
      end
      s=new(); s.operation.addr=address-address%B+offset;
      s.operation.kind=wr?UVM_WRITE:UVM_READ;
      s.operation.n_bits=8*MAP_BYTES; s.operation.status=UVM_IS_OK;
      s.operation.byte_en='0; s.operation.data='0;
      bad=0;
      for(int j=0;j<MAP_BYTES;j++) if(lanes[offset+j]) begin
        s.operation.byte_en[j]=1;
        bad|=$isunknown(data[8*(offset+j)+:8]);
        s.operation.data[8*j+:8]=data[8*(offset+j)+:8];
      end
      if(bad) begin rejected++; continue; end
      published++;
      accesses.write(s);
    end
  endfunction
  virtual function void write(observation_t t);
    observation_t tr=t;
    bit wr;
    if(!tr.have_a || !tr.have_d || tr.malformed || tr.reset_abort || tr.changed_a ||
       tr.changed_d || tr.a_syndrome!==0 || tr.d_syndrome!==0 ||
       tr.request.corrupt!==0 || tr.response.denied!==0 || tr.response.corrupt!==0) begin
      rejected++; return;
    end
    wr=tr.request.opcode!=4;
    split_beat(wr,tr.request.address,wr?tr.request.data:tr.response.data,tr.request.mask);
  endfunction
endclass
