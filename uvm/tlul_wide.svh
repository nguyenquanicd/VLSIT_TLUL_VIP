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
  // Generate one aligned TL-UL request per chunk, with one source per
  // outstanding request. Refuse a collision before modifying the window.
  function bit append_bytes(input bit wr,input bit [AW-1:0] address,
      input bit [SW-1:0] first_source,input logic [7:0] bytes[$],
      input logic [UW-1:0] user='0,input logic [UW-1:0] flip='0);
    bit [AW:0] cursor;
    bit [SW:0] tag;
    bit used[bit[SW-1:0]];
    request_t proposed[$];
    int unsigned consumed,width,sz,lane;
    if(!bytes.size() || users.size()!=items.size() || (flips.size() && flips.size()!=items.size()))
      return 0;
    foreach(items[i]) used[items[i].source]=1;
    cursor=address; tag=first_source; consumed=0;
    while(consumed<bytes.size()) begin
      request_t op;
      if(cursor[AW] || tag[SW] || used.exists(tag[SW-1:0])) return 0;
      width=1; sz=0;
      while(width<DW/8 && cursor%(2*width)==0 && consumed+2*width<=bytes.size() &&
            sz<AW) begin width*=2; sz++; end
      op='0; op.source=tag[SW-1:0]; op.address=cursor[AW-1:0];
      op.opcode=wr?0:4; op.size=sz; lane=cursor%(DW/8);
      for(int k=0;k<width;k++) begin
        op.mask[lane+k]=1;
        if(wr) op.data[8*(lane+k)+:8]=bytes[consumed+k];
      end
      proposed.push_back(op);
      tag++; cursor+=width; consumed+=width;
    end
    if(!flips.size()) repeat(items.size()) flips.push_back('0);
    foreach(proposed[i]) begin
      items.push_back(proposed[i]); users.push_back(user); flips.push_back(flip);
    end
    return 1;
  endfunction
  int unsigned budget=200000;
  int status;
  time started,finished;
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
                              req.replies,req.returned,req.syndromes,req.status);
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
