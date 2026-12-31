# TL-UL prerequisites and byte forwarding

Build a wide request window before adding rules. Indices refer to individual entries in items, starting at zero. One append_bytes call may generate several entries. Source reuse, mask conflicts, max_live and A/D throttling still apply. Explicit rules work even with order_overlaps and bypass_busy cleared.

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic issue(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    logic [7:0] bytes[$];
    repeat(4) bytes.push_back(0);
    seq.command.bypass_busy=1;
    seq.command.source_pool_size=1;
    if(!seq.command.append_bytes(0,40'h104,2,bytes)) $fatal(1,"read");
    if(!seq.command.append_bytes(1,40'h208,3,bytes)) $fatal(1,"write");
    if(!seq.command.append_bytes(0,40'h300,4,bytes)) $fatal(1,"independent");
    if(!seq.command.append_bytes(1,40'h400,2,bytes)) $fatal(1,"doorbell");
    if(!seq.command.depend(0,1,1,4,8,4)) $fatal(1,"copy");
    if(!seq.command.fence(3,1)) $fatal(1,"fence");
    seq.start(src.sequencer);
    $display("status %0d issued %p skipped %p",seq.command.status,
             seq.command.issue_order,seq.command.skipped);
  endtask
~~~

On a 128-bit bus the four bytes from address 0x104 occupy lanes 4 through 7. Request 1 writes them to lanes 8 through 11 at address 0x208. Request 2 may bypass request 1 while the read is pending. Request 3 uses source 2 again and requires all three predecessors to succeed.

## Rules

* depend(parent,child) requires a successful response before the child can be offered. Pass zero as the third argument for ordering alone. Parents must precede children. The helper checks indices immediately. The scheduler validates the complete plan before driving.
* For data forwarding, supply src_lane, dst_lane and bytes after require_ok. Lanes count from the least significant byte. A nonempty copy requires a Get parent and a PutFullData or PutPartialData child. Every copied byte must be enabled by both masks. Multiple rules can assemble disjoint destination ranges. Overlapping destinations, out-of-range lanes and invalid operation types reject the window with status 1. Unmapped bytes retain the original write payload.
* fence(boundary,require_ok) adds a dependency from every earlier entry to every entry at or beyond boundary. The default waits for retirement regardless of response status. Set require_ok to suppress the later group on failure. Call fence after the last append. Its storage scales with the product of the group sizes.
* For direct interface calls, pass a queue of dependency_t as the dependencies argument of exchange_with_flips. Each entry contains parent, child, src_lane, dst_lane, bytes and require_ok in that order. The UVM helper places require_ok third for the common ordering-only case.

## Results

Data forwarding always requires a valid successful response. A denied, corrupt, malformed or integrity-failing response cancels success-dependent descendants at the D handshake. X/Z in a copied byte also suppresses the affected write. Cancellation propagates immediately. Ordering-only successors treat a skipped entry as retired. Independent traffic continues. Status 2 indicates response or forwarding failure unless a transport fault supersedes it.

skipped lists canceled indices. These entries have no A or D handshake and retain unknown response placeholders. issue_order and completion_order contain actual handshake indices. offered_items follows issue_order and records the accepted A payload after merging bytes. The input items queue stays unchanged. Request integrity is encoded after merging and before optional flips. A timeout, reset or unexpected D source can leave partial results.

These are scheduling policies local to the source. They do not create atomic bus transactions or prevent accesses by other managers. Runtime qualification remains pending.

## Byte range forwarding

See [append_copy](byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

## Partial read results

See [Extract partial TL-UL reads across faults and recycled source IDs](partial_reads.md). Runtime qualification remains NOT_RUN.

## Timed request release

See [Schedule TL UL request release cycles inside a mapped exchange](release_cycles.md). Runtime qualification remains NOT_RUN.

## Streaming scatter and gather

See [Stream TL UL scatter gather copies across multiple arbitrary spans](stream_scatter.md). Runtime qualification remains NOT_RUN.
