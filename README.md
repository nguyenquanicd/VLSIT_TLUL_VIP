# TileLink-UL · tlul_vip

**Development preview · NOT_RUN · no approved gates**

Get, PutFullData and PutPartialData with 1/2/4-byte sizes, masks, source IDs and D response capture. See [current limits](spec/responder.md).

[Draft contract](spec/tlul_vip_spec.md) · [Interface and transfer task](hdl/tlul_if.sv) · [Active example](examples/quickstart/tlul_quickstart.sv) · [Passive example](examples/passive/tlul_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate tlul_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/tlul_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Responder extension

Pipelined TL-UL target with queued sources, D response routing, user and integrity passthrough. [Integration and limitations](spec/responder.md). Verification deferred.


Call issue_window(write_en, addresses, user_bits, values, reply_user, errors) for up to sixteen aligned Get or PutFullData words. The index selects source ID.

**Current limits** — Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC.


## Extended profile

[Concurrent partial writes and configurable integrity generation](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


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

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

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
