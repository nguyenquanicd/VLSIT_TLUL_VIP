# TileLink-UL · TL-UL user-field packing and configurable integrity codes

## Usage

Construct tlul_profile_pkg::user_codec. Call use_byte_parity for odd parity per byte or load a text file with decimal width, decimal field offset, hexadecimal polarity and one 128-bit hex row mask per output. pack_request packs data at bit zero, then address, mask, source, opcode, size and corrupt. encode_user preserves unrelated fields. syndrome checks the configured field.

## Integration

Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC.

Use sim/tlul_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/tlul_profile.sv](../hdl/tlul_profile.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — TileLink 1.8.1 TL-UL and project user extension. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Polynomial generation of integrity matrices

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Mixed TL-UL operations and configurable wide integrity fields

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Ticketed multi-source TL-UL target with response integrity

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.


## Mapped TL-UL windows

See [source reuse, channel integrity fields and passive observation](source_pool.md).
