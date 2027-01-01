# TileLink-UL · Mixed TL-UL operations and configurable wide integrity fields

## Usage

Instantiate tlul_mapped_if #(AW,DW,SW,UW). Configure request_map and response_map with set_row or add_crc using field offset, width, payload LSB, length, polynomial, seed, final XOR and reflection flag. Reflected operation uses a reflected polynomial. Each field covers a slice of the corresponding packed request or response, with data at bit zero. Use exchange with parallel request and USER queues. Responses and syndromes return in request order. Status 5 indicates an illegal response source.

## Integration

Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC.

Use sim/tlul_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/tlul_profile.sv](../hdl/tlul_profile.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — TileLink 1.8.1 TL-UL and project user extension. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Ticketed multi-source TL-UL target with response integrity

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](scheduling.md).

## Explicit ordering

See [prerequisites, fences and byte forwarding](dependencies.md) for dependent requests within one window.

## Byte range forwarding

See [append_copy](byte_copy.md) for mixed alignment, overlapping ranges and snapshot or streaming operation.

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
