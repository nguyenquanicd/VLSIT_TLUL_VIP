# Wide register access

Attach tlul_wide_reg_adapter to the wide source sequencer during connect_phase. The example uses a byte-addressed little-endian map with four bytes per access on a 128-bit bus. Each map operation owns one sequence item. UVM_WRITE and UVM_BURST_WRITE both select a write. The register map issues individual bus operations.

~~~systemverilog
  import tlul_vip_pkg::*;
  typedef tlul_wide_item #(32,128,8,64) item_t;
  typedef tlul_wide_reg_adapter #(32,128,8,64,4) adapter_t;
  function automatic void connect_map(uvm_reg_map regs,uvm_sequencer #(item_t) sqr);
    adapter_t adapter=new();
    adapter.budget=1200;
    regs.set_sequencer(sqr,adapter);
    regs.set_auto_predict(1);
  endfunction
~~~

## Lane placement

The final parameter MAP_BYTES must match the map width in bytes. It defaults to the smaller of eight bytes and the physical bus width in bytes. Choose a power of two within the bus and UVM register data widths. Align addresses to MAP_BYTES. Low register bytes map to increasing physical lanes starting at address modulo bus bytes. For example a four-byte write at 0x0C with byte enable 0101 on a 128-bit bus updates lanes 12 and 14. Reads cover a complete map word. Choose the map width to avoid adjacent read side effects.

Set source and user on the adapter and configure request and response integrity maps on the connected interface. Reads issue Get. Writes use PutFullData or PutPartialData based on the enabled bytes within the map word. The adapter requires a matching D source, size and opcode with no denial, corruption or integrity syndrome.

## Results and limits

Configure a positive budget in bus clock cycles. Invalid geometry, out-of-range or misaligned addresses and empty write masks are configuration errors. The driver returns results in the original request. Failed responses, reset, partial completion and timeout yield UVM_NOT_OK. Unknown enabled data yields UVM_HAS_X on a successful transaction before conversion to the register data type. Consume data only on success. The adapter expects its own operation format. Raw passive monitor records require a separate conversion for explicit prediction.

Gate review and runtime qualification remain pending.
