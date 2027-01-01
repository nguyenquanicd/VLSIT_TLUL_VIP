# Source reuse and mapped integrity

## Bounded source pool

Set source_pool_size on tlul_wide_seq.command before calling append_bytes. A positive size selects consecutive source IDs beginning at first_source and wraps within that range. Every append starts at its specified first source. The entire pool must fit SW. Zero retains the original unique-source window.

Set recycle_sources on tlul_mapped_if for direct calls or pass allow_reuse as the final exchange_with_flips argument. The UVM driver opts in automatically for a nonzero pool. The source waits through the preceding D handshake cycle before issuing another A with the same ID. Different IDs may remain outstanding and finish in any order. Replies, USER values and syndromes stay in input order. An error response also retires its source. By default a busy source at the head of the queue delays later requests. Set bypass_busy to allow independent requests to proceed. Size budget for the complete window and reset or drain the link after an interrupted transfer before reusing IDs.

## Integrity maps

Configure request_map and response_map before traffic. Each map covers its own packed payload. The lowest bits hold data. add_rows takes USER positions, an equally sized queue of payload masks and an optional USER-wide polarity vector indexed by absolute bit position. Each selected bit is the parity of the masked payload XOR its polarity. Unselected USER bits pass through. The call returns zero for a duplicate or occupied position, invalid width, unknown row or unknown selected polarity. No partial field is installed on failure.

add_parity(offset,first,count,group_size,odd) partitions consecutive payload bits into groups starting at first and places their checks at successive USER positions from offset. A partial last group is allowed. Odd parity is the default. Use add_crc for CRC fields. Choose the actual rows and conventions from the connected design. The example below illustrates a custom layout.

## Passive observation

Create tlul_wide_monitor #(AW,DW,SW,UW) with a matching virtual interface in the UVM configuration database. Its transfers port publishes packed observation_t values. Use have_a and have_d before reading the corresponding fields. The monitor flags an accepted A as malformed if its source was live at the start of the cycle, even when the old D retires on that edge. It matches known-source observations in acceptance order, so a malformed duplicate cannot replace the original. Unknown A sources and orphan D responses produce malformed one-sided records. Reset emits one reset_abort per pending request. For an idle source, A and its matching zero-latency D may complete on the same edge. The monitor does not consume the target's captured mailbox.

Inspect a_syndrome and d_syndrome independently using four-state comparisons. A nonzero syndrome, a target denial and malformed framing are different observations. Keep the original payload and both USER vectors when diagnosing a fault.

## Example

The 64-bit bus below carries twelve aligned reads using four source IDs. The target policy must answer accepted requests without waiting for all twelve.

~~~systemverilog
  import tlul_vip_pkg::*;
  typedef tlul_bus_types_pkg::geometry #(32,64,2,32) types_t;
  typedef virtual tlul_mapped_if #(32,64,2,32) bus_t;
  task automatic configure_and_read(bus_t bus,tlul_wide_source #(32,64,2,32) src);
    tlul_wide_seq #(32,64,2,32) seq=new();
    int unsigned positions[$]='{14,19};
    types_t::request_t rows[$],mask;
    logic [7:0] bytes[$];
    mask='0; mask.address='1; rows.push_back(mask);
    mask='0; mask.source='1; mask.opcode='1; rows.push_back(mask);
    if(!bus.request_map.add_rows(positions,rows)) $fatal(1,"A map");
    if(!bus.request_map.add_parity(0,0,64,8)) $fatal(1,"A data");
    if(!bus.response_map.add_parity(8,0,64,8)) $fatal(1,"D data");
    repeat(96) bytes.push_back(0);
    seq.command.source_pool_size=4;
    if(!seq.command.append_bytes(0,32'h100,0,bytes)) $fatal(1,"Read range");
    seq.start(src.sequencer);
  endtask
~~~

Only static compilation has been performed. Runtime qualification remains pending.

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](scheduling.md).

## Explicit ordering

See [prerequisites, fences and byte forwarding](dependencies.md) for dependent requests within one window.

## Byte range forwarding

See [append_copy](byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

## Masked byte writes

See [Generate masked TL-UL byte writes with source recycling](masked_bytes.md). Runtime qualification remains NOT_RUN.

## Partial read results

See [Extract partial TL-UL reads across faults and recycled source IDs](partial_reads.md). Runtime qualification remains NOT_RUN.

## Sparse reply rules

See [Select TL UL sparse replies by source opcode and active byte lanes](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Timed request release

See [Schedule TL UL request release cycles inside a mapped exchange](release_cycles.md). Runtime qualification remains NOT_RUN.

## Sparse rules for USER and size

See [Match TL UL sparse reply rules on request metadata and size](metadata_rules.md). Runtime qualification remains NOT_RUN.

## Sharing a target among hosts

See the [multi-host socket](host_socket.md) for source namespace separation, round-robin requests and out-of-order reply routing.
