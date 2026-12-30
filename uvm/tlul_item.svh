class tlul_item extends uvm_sequence_item;
  `uvm_object_utils(tlul_item)
  rand bit [31:0] addr;
  rand bit [31:0] data;
  rand bit write;
  logic [31:0] result;
  typedef enum {NO_FAULT,RESERVED_OPCODE} injection_e;
   injection_e inj=NO_FAULT;
   string exp_chk_id;
   bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_addr = 0;
  int unsigned opt_opcode = 4;
  int unsigned opt_size = 2;
  int unsigned opt_source = 0;
  typedef enum {OK,ERROR,ABORTED_BY_RESET,TIMEOUT} completion_e;
  completion_e completion;
  time started,finished;
  constraint legal_request { addr[1:0]==0; }
  virtual function void do_copy(uvm_object rhs);
    tlul_item source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    inj=source.inj; exp_chk_id=source.exp_chk_id;
    addr=source.addr;
    data=source.data;
    write=source.write;
    result=source.result;
    aborted=source.aborted;
    extended_mode=source.extended_mode;
    words=source.words;
    masks=source.masks;
    responses=source.responses;
    status=source.status;
    opt_addr=source.opt_addr;
    opt_opcode=source.opt_opcode;
    opt_size=source.opt_size;
    opt_source=source.opt_source;
    completion=source.completion;
    started=source.started;
    finished=source.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    tlul_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(extended_mode!=other.extended_mode) return 0;
    if(extended_mode) begin
      if(words!==other.words) return 0;
      if(masks!==other.masks) return 0;
      if(responses!==other.responses) return 0;
      if(opt_addr!==other.opt_addr) return 0;
      if(opt_opcode!==other.opt_opcode) return 0;
      if(opt_size!==other.opt_size) return 0;
      if(opt_source!==other.opt_source) return 0;
    end else begin
      if(addr!==other.addr) return 0;
      if(data!==other.data) return 0;
      if(write!==other.write) return 0;
      if(result!==other.result) return 0;
    end
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="tlul_item";
    text={text,$sformatf(" addr=%0h",addr)};
    text={text,$sformatf(" data=%0h",data)};
    text={text,$sformatf(" write=%0h",write)};
    text={text,$sformatf(" result=%0h",result)};
    text={text,$sformatf(" aborted=%0h",aborted)};
    text={text,$sformatf(" extended_mode=%0h",extended_mode)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(masks[i]) text={text,$sformatf(" masks[%0d]=%0h",i,masks[i])};
    foreach(responses[i]) text={text,$sformatf(" responses[%0d]=%0h",i,responses[i])};
    text={text,$sformatf(" status=%0h",status)};
    text={text,$sformatf(" opt_addr=%0h",opt_addr)};
    text={text,$sformatf(" opt_opcode=%0h",opt_opcode)};
    text={text,$sformatf(" opt_size=%0h",opt_size)};
    text={text,$sformatf(" opt_source=%0h",opt_source)};
    text={text,$sformatf(" completion=%0h",completion)};
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("addr",addr,$bits(addr),UVM_HEX);
    recorder.record_field("data",data,$bits(data),UVM_HEX);
    recorder.record_field("write",write,$bits(write),UVM_HEX);
    recorder.record_field("result",result,$bits(result),UVM_HEX);
    recorder.record_field("aborted",aborted,$bits(aborted),UVM_HEX);
    recorder.record_field("extended_mode",extended_mode,$bits(extended_mode),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(masks[i]) recorder.record_field($sformatf("masks[%0d]",i),masks[i],$bits(masks[i]),UVM_HEX);
    foreach(responses[i]) recorder.record_field($sformatf("responses[%0d]",i),responses[i],$bits(responses[i]),UVM_HEX);
    recorder.record_field("status",status,$bits(status),UVM_HEX);
    recorder.record_field("opt_addr",opt_addr,$bits(opt_addr),UVM_HEX);
    recorder.record_field("opt_opcode",opt_opcode,$bits(opt_opcode),UVM_HEX);
    recorder.record_field("opt_size",opt_size,$bits(opt_size),UVM_HEX);
    recorder.record_field("opt_source",opt_source,$bits(opt_source),UVM_HEX);
    recorder.record_field("completion",completion,$bits(completion),UVM_HEX);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
  endfunction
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
  logic [31:0] a_user,d_user;
  time stamp;
  function new(string name="tlul_sample"); super.new(name); endfunction
endclass

class tlul_window_item extends tlul_item;
  `uvm_object_utils(tlul_window_item)
  logic [31:0] addresses[$],users[$],replies[$];
  bit [2:0] ops[$],sizes[$];
  bit [3:0] lane_masks[$];
  bit [15:0] errors;
  function new(string name="tlul_window_item");
    super.new(name);
    extended_mode=1;
  endfunction
  virtual function void do_copy(uvm_object rhs);
    tlul_window_item src;
    if(!$cast(src,rhs)) `uvm_fatal("WINDOW","Expected a window item")
    super.do_copy(rhs);
    addresses=src.addresses;
    users=src.users;
    ops=src.ops;
    sizes=src.sizes;
    lane_masks=src.lane_masks;
    replies=src.replies;
    errors=src.errors;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    tlul_window_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(addresses!==other.addresses) return 0;
    if(users!==other.users) return 0;
    if(ops!==other.ops) return 0;
    if(sizes!==other.sizes) return 0;
    if(lane_masks!==other.lane_masks) return 0;
    if(replies!==other.replies) return 0;
    if(errors!==other.errors) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
endclass
