# Unreleased

Aligned TL-UL source reuse with TileLink 1.8.1 at the D handshake boundary. The mapped responder and passive monitors keep same-source replies in acceptance order when handling duplicate requests.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Get, PutFullData and PutPartialData with 1/2/4-byte sizes, masks, source IDs and D response capture. Verification deferred.


## Responder extension

Pipelined TL-UL target with queued sources, D response routing, user and integrity passthrough. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Concurrent partial writes and configurable integrity generation. See [integration notes](spec/extensions.md).


## TL-UL user-field packing and configurable integrity codes

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Polynomial generation of integrity matrices

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## Mixed TL-UL operations and configurable wide integrity fields

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Ticketed multi-source TL-UL target with response integrity

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## TL-UL request and reply correlation

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Source-local response recovery

The monitor checks address alignment, masks, opcode, parameter, source reuse and D opcode/size matching. Unmatched responses are visible as malformed records. A timed-out source reserves one D completion per expired request so late replies cannot complete newer requests. Reset before reusing sources if a response has been permanently discarded.

Runtime qualification remains deferred.


## Out-of-order D responses

Each source may have one pending request. The first eligible request in arrival order drives D. Delay counts reference cycles after posting. A stalled D beat retains its data. A readiness samples 1 ps after the falling edge, so the half period must exceed 1 ps.

See [response policy and reset behavior](spec/responder.md).


## Parameterized UVM integration

AW, DW, SW and UW select address, data, source and user widths. Supply one user value per request. Optional flips are XOR masks applied after request USER encoding. An empty queue injects nothing. The direct task is exchange_with_flips. Configure both field maps for the connected device. Inspect returned, syndromes and replies in issue order.

See [interface types and example](spec/typed_uvm.md).


## Mapped TL-UL windows

See [source reuse, channel integrity fields and passive observation](spec/source_pool.md).

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](spec/scheduling.md).

## UVM register layer

See [wide register access](spec/registers.md) for map geometry, byte enables and error handling.

## Explicit prediction

See [passive register prediction](spec/prediction.md) for wide monitor connections, byte handling and error filtering.

## Explicit ordering

See [prerequisites, fences and byte forwarding](spec/dependencies.md) for dependent requests within one window.

## Byte range forwarding

See [append_copy](spec/byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

## Parameterized pin checks

Added 3 optional [pin assertions and trigger covers](spec/wide_checks.md) for tlul_mapped_if. Runtime verification is deferred.

## Optional mapped storage policy

Enable the [sparse TL-UL target](spec/sparse_target.md) for local replies, byte corruption tracking and region permissions. Use one captured consumer in external mode or for mapped external regions.

## Masked byte writes

See [Generate masked TL-UL byte writes with source recycling](spec/masked_bytes.md). Runtime qualification remains NOT_RUN.

## Scatter and gather

See [Forward TL-UL scatter gather byte ranges through a shared read snapshot](spec/scatter_copy.md). Runtime qualification remains NOT_RUN.

## Partial read results

See [Extract partial TL-UL reads across faults and recycled source IDs](spec/partial_reads.md). Runtime qualification remains NOT_RUN.

## Sparse reply rules

See [Select TL UL sparse replies by source opcode and active byte lanes](spec/sparse_rules.md). Runtime qualification remains NOT_RUN.

## Timed request release

See [Schedule TL UL request release cycles inside a mapped exchange](spec/release_cycles.md). Runtime qualification remains NOT_RUN.

## Streaming scatter and gather

See [Stream TL UL scatter gather copies across multiple arbitrary spans](spec/stream_scatter.md). Runtime qualification remains NOT_RUN.

## Sparse rules for USER and size

See [Match TL UL sparse reply rules on request metadata and size](spec/metadata_rules.md). Runtime qualification remains NOT_RUN.

## Mixed sparse and external regions

See [Mixed sparse and external TL-UL regions](spec/mixed_regions.md). Runtime qualification remains NOT_RUN.

## TL-UL multi-host socket

Merge requests round robin and route out-of-order D replies by a source ID tag, with optional USER integrity adjustment. See [host socket](spec/host_socket.md).

## TL-UL device socket

Route requests by address, track outstanding sources, merge out-of-order target responses and generate local denied completions. See [device socket](spec/device_socket.md).

## Independent-clock TL-UL link

Buffer request and response channels independently across clock domains, preserving fields and flushing both directions on reset. See [async link](spec/async_link.md).
