# TLUL sequenced operations

Use aligned words and up to 16 slots. Partial writes require equal-length strobes, user words and data. Inspect p_errors by source. Use tlul_window_seq for mixed operations.

## Example inside a UVM task

```systemverilog
tlul_issue_window_seq s = new();
s.command.p_write_en=0;
s.command.p_addresses='{0,4,8};
s.start(agent.sequencer);
```

[Service commands](../uvm/tlul_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| tlul_issue_window_seq | p_write_en, p_addresses, p_user_bits | p_values | p_reply_user, p_errors |
| tlul_partial_window_seq | p_addresses, p_data_words, p_user_words, p_strobes | — | p_response_user, p_errors |

## Dependent operations

Queue distinct tlul_item instances or the corresponding command classes (replace the final _seq with _cmd) in tlul_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.


## Mapped TL-UL windows

See [source reuse, channel integrity fields and passive observation](source_pool.md).

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.

## Explicit ordering

See [prerequisites, fences and byte forwarding](dependencies.md) for dependent requests within one window.

## Byte range forwarding

See [append_copy](byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

## Parameterized pin checks

Added 3 optional [pin assertions and trigger covers](wide_checks.md) for tlul_mapped_if. Runtime verification is deferred.

## Optional mapped storage policy

Enable the [sparse TL-UL target](sparse_target.md) for local replies, byte corruption tracking and region permissions. Use one captured consumer in external mode or for mapped external regions.

## Masked byte writes

See [Generate masked TL-UL byte writes with source recycling](masked_bytes.md). Runtime qualification remains NOT_RUN.

## Scatter and gather

See [Forward TL-UL scatter gather byte ranges through a shared read snapshot](scatter_copy.md). Runtime qualification remains NOT_RUN.

## Partial read results

See [Extract partial TL-UL reads across faults and recycled source IDs](partial_reads.md). Runtime qualification remains NOT_RUN.

## Sparse reply rules

See [Select TL UL sparse replies by source opcode and active byte lanes](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Timed request release

See [Schedule TL UL request release cycles inside a mapped exchange](release_cycles.md). Runtime qualification remains NOT_RUN.

## Streaming scatter and gather

See [Stream TL UL scatter gather copies across multiple arbitrary spans](stream_scatter.md). Runtime qualification remains NOT_RUN.

## Sparse rules for USER and size

See [Match TL UL sparse reply rules on request metadata and size](metadata_rules.md). Runtime qualification remains NOT_RUN.

## Mixed sparse and external regions

See [Mixed sparse and external TL-UL regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
