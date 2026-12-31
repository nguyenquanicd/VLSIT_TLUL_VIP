# TLUL parameterized UVM integration

AW, DW, SW and UW select address, data, source and user widths. Supply one user value per request. Optional flips are XOR masks applied after request USER encoding. An empty queue injects nothing. The direct task is exchange_with_flips. Configure both field maps for the connected device. Inspect returned, syndromes and replies in issue order.

Import uvm_pkg and select the same parameter tuple on the interface and UVM classes. Instantiate only the role owned by the testbench. Call the corresponding connection function during build. Connect dst.observed to a subscriber before traffic. Pass its original notice to supply or to an application-specific policy. The example sends one read and illustrates a zero-data response. The source and target can be used separately. Give only one consumer ownership of each captured and pending channel. Reset invalidates outstanding notices. A duplicate, stale or unrelated response handle returns zero.

Use command.budget to bound the entire window. Status 0 means completion, 1 invalid input, 2 response error, 3 timeout, 4 reset and 5 response association failure. Inspect status before consuming output. An interrupted window can have partial results.

## Byte ranges

Call command.append_bytes(wr,address,tag,bytes) before starting a sequence. Read placeholders set the length. Use a fresh command for a new window. Save the initial queue size and number of appended entries. After a successful read, command.read_bytes(first,count,bytes) extracts those entries in increasing byte order. Both helpers return a success bit. Data is placed in little-endian lanes and the helpers avoid accessing adjacent bytes.

The tag is the first source. With the default source_pool_size of zero, each aligned chunk uses the next source in items. Insufficient tag space, source collisions and address overflow reject the append before changing the window. Optional user and flip arguments apply to every generated chunk.

## Integration example

~~~systemverilog
typedef tlul_vip_pkg::tlul_wide_source #(40,128,10,96) source_t;
typedef tlul_vip_pkg::tlul_wide_target #(40,128,10,96) target_t;
typedef tlul_vip_pkg::tlul_wide_seq #(40,128,10,96) sequence_t;
typedef tlul_bus_types_pkg::geometry #(40,128,10,96) geometry_t;
typedef virtual tlul_mapped_if #(40,128,10,96) bus_t;
source_t src;
target_t dst;
function void connect_source(uvm_component env,bus_t bus);
  uvm_config_db #(bus_t)::set(env,"src","vif",bus);
  src=source_t::type_id::create("src",env);
endfunction
function void connect_target(uvm_component env,bus_t bus);
  uvm_config_db #(bus_t)::set(env,"dst","vif",bus);
  dst=target_t::type_id::create("dst",env);
endfunction
task automatic send_read();
  sequence_t seq=new();
  geometry_t::request_t op='0;
  op.address='h100; op.source=1; op.opcode=4; op.size=4; op.mask='1;
  seq.command.items.push_back(op);
  seq.command.users.push_back('0);
  seq.command.flips.push_back('0);

  seq.start(src.sequencer);
endtask
function bit supply(target_t::notice_t notice);
  geometry_t::reply_t response;
  response='0;
  response.latency=1;
  return dst.reply_to(notice,response);
endfunction
~~~

The example is a compilation reference. Runtime qualification is deferred.


## Mapped TL-UL windows

See [source reuse, channel integrity fields and passive observation](source_pool.md).

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](scheduling.md).

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.

## Explicit prediction

See [passive register prediction](prediction.md) for wide monitor connections, byte handling and error filtering.

## Explicit ordering

See [prerequisites, fences and byte forwarding](dependencies.md) for dependent requests within one window.

## Masked byte writes

See [Generate masked TL-UL byte writes with source recycling](masked_bytes.md). Runtime qualification remains NOT_RUN.
