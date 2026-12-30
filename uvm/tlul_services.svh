// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class tlul_service_item extends tlul_item;
  function new(string name="tlul_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  pure virtual task execute(virtual tlul_if bus);
endclass

class tlul_service_seq #(type CMD=tlul_item) extends uvm_sequence #(tlul_item);
  typedef tlul_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="tlul_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class tlul_issue_window_cmd extends tlul_service_item;
  `uvm_object_utils(tlul_issue_window_cmd)
  bit p_write_en; // input
  logic [31:0] p_addresses[$]; // input
  logic [31:0] p_user_bits[$]; // input
  logic [31:0] p_values[$]; // inout
  logic [31:0] p_reply_user[$]; // output
  bit [15:0] p_errors; // output
  function new(string name="tlul_issue_window_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    tlul_issue_window_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_write_en=src.p_write_en;
    p_addresses=src.p_addresses;
    p_user_bits=src.p_user_bits;
    p_values=src.p_values;
    p_reply_user=src.p_reply_user;
    p_errors=src.p_errors;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    tlul_issue_window_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_write_en!==other.p_write_en) return 0;
    if(p_addresses!==other.p_addresses) return 0;
    if(p_user_bits!==other.p_user_bits) return 0;
    if(p_values!==other.p_values) return 0;
    if(p_reply_user!==other.p_reply_user) return 0;
    if(p_errors!==other.p_errors) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual tlul_if bus);
    if(!p_addresses.size() || p_addresses.size()>16 || (p_write_en && p_values.size()!=p_addresses.size()) || (p_user_bits.size() && p_user_bits.size()!=p_addresses.size())) begin status=1; return; end
    foreach(p_addresses[i]) if($isunknown(p_addresses[i]) || p_addresses[i][1:0]) begin status=1; return; end
    bus.issue_window(p_write_en,
      p_addresses,
      p_user_bits,
      p_values,
      p_reply_user,
      p_errors);
    if(p_errors) status=2;
  endtask
endclass
typedef tlul_service_seq #(tlul_issue_window_cmd) tlul_issue_window_seq;

class tlul_partial_window_cmd extends tlul_service_item;
  `uvm_object_utils(tlul_partial_window_cmd)
  logic [31:0] p_addresses[$]; // input
  logic [31:0] p_data_words[$]; // input
  logic [31:0] p_user_words[$]; // input
  logic [3:0] p_strobes[$]; // input
  logic [31:0] p_response_user[$]; // output
  bit [15:0] p_errors; // output
  function new(string name="tlul_partial_window_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    tlul_partial_window_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_addresses=src.p_addresses;
    p_data_words=src.p_data_words;
    p_user_words=src.p_user_words;
    p_strobes=src.p_strobes;
    p_response_user=src.p_response_user;
    p_errors=src.p_errors;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    tlul_partial_window_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_addresses!==other.p_addresses) return 0;
    if(p_data_words!==other.p_data_words) return 0;
    if(p_user_words!==other.p_user_words) return 0;
    if(p_strobes!==other.p_strobes) return 0;
    if(p_response_user!==other.p_response_user) return 0;
    if(p_errors!==other.p_errors) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual tlul_if bus);
    if(!p_addresses.size() || p_addresses.size()>16 || p_data_words.size()!=p_addresses.size() || p_user_words.size()!=p_addresses.size() || p_strobes.size()!=p_addresses.size()) begin status=1; return; end
    foreach(p_addresses[i]) if($isunknown(p_addresses[i]) || p_addresses[i][1:0]) begin status=1; return; end
    bus.partial_window(p_addresses,
      p_data_words,
      p_user_words,
      p_strobes,
      p_response_user,
      p_errors);
    if(p_errors) status=2;
  endtask
endclass
typedef tlul_service_seq #(tlul_partial_window_cmd) tlul_partial_window_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class tlul_chain_seq extends uvm_sequence #(tlul_item);
  `uvm_object_utils(tlul_chain_seq)
  tlul_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="tlul_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,tlul_item q);
  endfunction
  virtual task body();
    tlul_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=tlul_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass
