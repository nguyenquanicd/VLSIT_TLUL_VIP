# Mapped TL-UL storage responder

Set sparse_mode before target() starts. The default mode retains the external captured and pending mailbox API. In sparse mode the target schedules its own replies for local storage. Add external regions to allow selected requests to use the external mailbox API. Configure the integrity maps for the connected bus before traffic.

```systemverilog
  logic clk,rst_n;
  tlul_mapped_if #(48,128,8,32) link(clk,rst_n);
  initial begin
    link.sparse_mode=1;
    link.sparse_track_corrupt=1;
    link.add_sparse_region(48'h1_0000_0000,48'h1_0000_ffff,1,1,6);
    link.add_sparse_region(48'h2_0000_0000,48'h2_0000_ffff,1,0,1);
    link.sparse_bytes[48'h2_0000_0000]=8'hb2;
    link.sparse_poison[48'h2_0000_0001]=1;
    link.sparse_echo_mask=32'hff00;
    link.capacity=8;
    link.target();
  end
```

## Transactions and timing

With no regions, every legal address permits reads and writes. add_sparse_region takes inclusive endpoints, read and write enables and a delay in cycles. Register disjoint regions before starting. The entire nominal transfer must fit a single region even for PutPartialData. Permission failures use the matching region delay. Unmapped transfers and malformed requests have no added delay.

Get snapshots selected bytes on acceptance. Missing bytes read as sparse_fill (initially zero), unused lanes return zero. PutFullData and PutPartialData commit only selected lanes on the A handshake. Address keys use the instance AW. Read and write visibility follows acceptance order even when different sources complete out of order. Capacity, ready patterns, D backpressure and the shared ticket scheduler apply. Keep sources unique until their D handshakes.

## Error policy

- Malformed transfers, duplicate live sources, unknown selected write bytes, unknown corrupt flags and corrupt Gets are denied before mutation. A source remains live through its D handshake cycle. If duplicates are accepted, their D replies follow acceptance order for that source, while different sources may still complete out of order.
- With deny_bad_integrity enabled, a nonzero or unknown request syndrome denies access. Sparse mode samples this policy at acceptance. Denied Gets return zero and assert D corrupt.
- A corrupt Put is denied by default. Enable sparse_track_corrupt to store the selected bytes with poison flags. A clean Put clears flags only on overwritten bytes. Any selected poisoned byte raises D corrupt on a Get without forcing denial. sparse_poison can also be preloaded.
- sparse_echo_mask selects A USER bits to return in D USER. Other bits come from sparse_user. The D integrity map overwrites its assigned positions, then sparse_flip applies the requested XOR faults.

## Reset and counters

Reset cancels replies. sparse_clear_on_reset also clears both byte and poison tables, including preloads when starting during reset. Counters persist. sparse_reads and sparse_writes count accepted non-denied operations, sparse_corrupt_reads counts poisoned reads, and sparse_denials counts rejected operations.

This storage policy supplies stimulus. Independent RTL qualification remains pending. Runtime status is NOT_RUN.

## Sparse reply rules

See [Select TL UL sparse replies by source opcode and active byte lanes](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Sparse rules for USER and size

See [Match TL UL sparse reply rules on request metadata and size](metadata_rules.md). Runtime qualification remains NOT_RUN.

## Mixed sparse and external regions

See [Mixed sparse and external TL-UL regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
