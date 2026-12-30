// SPDX-License-Identifier: Apache-2.0
class tlul_block_seq extends uvm_sequence #(tlul_item);
  `uvm_object_utils(tlul_block_seq)
  tlul_cfg cfg;
  tlul_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit [31:0] address;
  rand bit [3:0] source_id,lanes;
  rand bit [1:0] size;
  rand bit [2:0] opcode;
  constraint legal {
    count==1; size<=2; opcode inside {0,1,4}; address%(1<<size)==0;
    (opcode==1) -> (lanes!=0 && (lanes & ~(((1<<(1<<size))-1)<<address[1:0]))==0);
  }

  function new(string name="tlul_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(tlul_item q);
    q.opt_addr=address; q.opt_opcode=opcode; q.opt_source=source_id; q.opt_size=size;
    if(opcode==1) q.masks.push_back(lanes);
  endfunction
  virtual task body();
    tlul_item q;
    if(!uvm_config_db #(tlul_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("TLUL_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("TLUL_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=tlul_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class tlul_get_seq extends tlul_block_seq;
  `uvm_object_utils(tlul_get_seq)
  constraint variant { opcode==4; }
  function new(string name="tlul_get_seq");
    super.new(name);
  endfunction
endclass

class tlul_put_full_seq extends tlul_block_seq;
  `uvm_object_utils(tlul_put_full_seq)
  constraint variant { opcode==0; }
  function new(string name="tlul_put_full_seq");
    super.new(name);
  endfunction
endclass

class tlul_put_partial_seq extends tlul_block_seq;
  `uvm_object_utils(tlul_put_partial_seq)
  constraint variant { opcode==1; }
  function new(string name="tlul_put_partial_seq");
    super.new(name);
  endfunction
endclass

class tlul_byte_seq extends tlul_block_seq;
  `uvm_object_utils(tlul_byte_seq)
  constraint variant { size==0; }
  function new(string name="tlul_byte_seq");
    super.new(name);
  endfunction
endclass

class tlul_window_seq extends uvm_sequence #(tlul_item);
  `uvm_object_utils(tlul_window_seq)
  tlul_window_item last_item;
  bit prepared;
  rand int unsigned count;
  rand logic [31:0] addresses[],users[],data[];
  rand bit [2:0] ops[],sizes[];
  rand bit [3:0] lanes[];
  constraint shape {
    count inside {[1:16]};
    addresses.size()==count; data.size()==count; users.size()==count;
    ops.size()==count; sizes.size()==count; lanes.size()==count;
    foreach(ops[i]) {
      ops[i] inside {0,1,4}; sizes[i]<=2; addresses[i]%(1<<sizes[i])==0;
      if(ops[i]==1) {
        lanes[i]!=0;
        (lanes[i]&~(((1<<(1<<sizes[i]))-1)<<addresses[i][1:0]))==0;
      } else lanes[i]==(((1<<(1<<sizes[i]))-1)<<addresses[i][1:0]);
    }
  }
  function new(string name="tlul_window_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  task body();
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("WINDOW","Inconsistent window constraints")
    end
    prepared=0;
    last_item=tlul_window_item::type_id::create("window");
    start_item(last_item);
    last_item.addresses=addresses; last_item.users=users;
    last_item.ops=ops; last_item.sizes=sizes; last_item.lane_masks=lanes;
    last_item.words=data;
    finish_item(last_item);
  endtask
endclass

class tlul_error_seq extends uvm_sequence #(tlul_item);
  `uvm_object_utils(tlul_error_seq)
  tlul_item last_item;
  function new(string name="tlul_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=tlul_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=tlul_item::RESERVED_OPCODE;
    last_item.exp_chk_id=tlul_chk_pkg::FAULT_ID;
    finish_item(last_item);
  endtask
endclass
