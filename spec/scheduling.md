# TL-UL window scheduling

Use the following command fields on tlul_wide_seq. Direct calls to exchange_with_flips take the same options after allow_reuse. The defaults preserve submission order, permit all distinct IDs to be live and keep D ready.

* Set source_pool_size on the command to permit ID reuse, or allow_reuse for direct calls. A source stays busy through its D handshake, including denial or an integrity error.
* Set bypass_busy to select the earliest eligible request, skipping a blocked head. A candidate waits for all earlier unfinished requests with the same source or a conflicting byte mask. This includes predecessors still waiting to issue. Two reads of the same word can proceed on distinct IDs. A write conflicts when any enabled byte overlaps within the same bus word.
* Set order_overlaps alone to wait for these dependencies without changing issue order. Bypass always enables the conflict checks. Use explicit dependencies for device ordering, aliases or read-to-write forwarding. Automatic overlap detection only sees supplied addresses and masks.
* max_live caps accepted requests awaiting responses. Zero removes this extra cap. Once offered, the A payload and USER stay fixed until acceptance or an interrupted window.
* ready_pattern repeats on D from the first offered cycle of each exchange. A one asserts ready. An empty queue keeps it high. An all-zero pattern rejects the command. On the target, set a_ready_pattern before reset release for independent A throttling. The target snapshots the pattern per reset epoch and rejects an all-zero pattern. Capacity and stall_a still take priority. Both patterns advance on every local cycle, including idle cycles.

## Example

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic issue(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    logic [7:0] bytes[$];
    repeat(16) bytes.push_back(8'h35);
    seq.command.source_pool_size=1;
    seq.command.max_live=2;
    seq.command.bypass_busy=1;
    seq.command.ready_pattern='{1,0,0,1};
    if(!seq.command.append_bytes(1,40'h100,7,bytes)) $fatal(1,"write");
    if(!seq.command.append_bytes(0,40'h100,7,bytes)) $fatal(1,"dependent");
    if(!seq.command.append_bytes(0,40'h200,9,bytes)) $fatal(1,"independent");
    seq.start(src.sequencer);
    $display("status %0d A %p D %p",seq.command.status,
             seq.command.issue_order,seq.command.completion_order);
  endtask
~~~

If the first response is delayed, the read on source 9 can issue before the read on source 7. For a target with alternating acceptance, set bus.a_ready_pattern to '{1,0} before the target starts. Answer individual tickets as they arrive.

## Trace and monitoring

issue_order and completion_order on the interface and command list the original request indices at A and D handshakes. A same-cycle D is matched after registering its A. Replies, returned USER values and syndromes stay in submission order. On an interrupted window, use the traces to distinguish issued, completed and untouched indices. Reset or drain the link before reusing source IDs after an abort.

The passive wide monitor reports a_wait and d_wait as consecutive valid cycles without a handshake immediately before acceptance. changed_a and changed_d flag changes to payload or USER during that interval. They are observations independent of malformed framing and syndromes. Dropping valid ends that channel's interval.

The budget counts full sampled bus cycles. A last-cycle D handshake can finish the window. An accepted error retires its dependency and sets status 2. Reset, timeout or association failure ends the exchange. Runtime qualification is pending.

## Explicit ordering

See [prerequisites, fences and byte forwarding](dependencies.md) for dependent requests within one window.

## Byte range forwarding

See [append_copy](byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

## Timed request release

See [Schedule TL UL request release cycles inside a mapped exchange](release_cycles.md). Runtime qualification remains NOT_RUN.
