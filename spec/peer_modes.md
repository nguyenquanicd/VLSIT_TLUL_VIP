# TileLink-UL · Ticketed multi-source TL-UL target with response integrity

## Usage

Run tlul_mapped_if.target with an external requester. captured_t carries request, ticket, user, syndrome and malformed. Queue a zero-initialized reply_t in pending with the same ticket, data, user, latency, denied and corrupt. The response map encodes D USER. Set flip to XOR selected bits after encoding. stall_a and capacity control intake. Replies may return in any source order.

## Integration

Reset cancels pending work. deny_bad_integrity defaults on. Use one consumer of captured per target.

Use sim/tlul_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/tlul_profile.sv](../hdl/tlul_profile.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — TileLink 1.8.1 TL-UL and project user extension. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](scheduling.md).

## Optional mapped storage policy

Enable the [sparse TL-UL target](sparse_target.md) for local replies, byte corruption tracking and region permissions. Use one captured consumer in external mode or for mapped external regions.

## Mixed sparse and external regions

See [Mixed sparse and external TL-UL regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
