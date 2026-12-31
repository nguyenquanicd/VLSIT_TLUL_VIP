# Masked TL-UL byte ranges

The wide command append_bytes helper accepts two additional trailing arguments after user and flip. Supply enabled as one bit per input byte in ascending address order or leave it empty to select every byte. Use force_partial to emit PutPartialData even for fully selected transfers. Both options apply only to writes.

Partitioning uses the original byte range, including disabled positions. Each transfer is naturally aligned and fits the data bus. A fully enabled chunk defaults to PutFullData. A partially enabled chunk uses PutPartialData with zero data in unused lanes. An empty chunk issues no request. Source allocation and USER queues advance only for emitted requests. An entirely masked valid range returns success without modifying the window. Do not submit an empty window.

The helper validates address range, mask length and source availability before publishing the new operations. Use the difference in items.size() before and after append to locate the new requests for [dependencies](dependencies.md). Request integrity is computed on the final mask, opcode and payload. Configure [source reuse](source_pool.md) when the window exceeds the available source identifiers.

On a 64-bit bus the example emits a full write at 0x100, skips 0x108, emits mask 0xDB at 0x110 and issues another full write at 0x118. The source IDs are 0, 1 and 0 in plan order.

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic example(tlul_wide_source #(32,64,2,32) src);
    tlul_wide_seq #(32,64,2,32) s=new();
    logic [7:0] bytes[$];
    bit enabled[$];
    for(int i=0;i<32;i++) begin
      bytes.push_back(i);
      enabled.push_back(i<8 || (i>=16 && i!=18 && i!=21));
    end
    s.command.source_pool_size=2;
    s.command.bypass_busy=1;
    if(!s.command.append_bytes(1,'h100,0,bytes,0,0,enabled)) return;
    s.start(src.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Scatter and gather

See [Forward TL-UL scatter gather byte ranges through a shared read snapshot](scatter_copy.md). Runtime qualification remains NOT_RUN.
