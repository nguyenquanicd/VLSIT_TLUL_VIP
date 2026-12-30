# TileLink-UL · Concurrent partial writes and configurable integrity generation

## API

Use partial_window for aligned words with independent byte strobes and user fields. Index is the source ID. Configure tlul_integrity_pkg::integrity_matrix with one 128-bit XOR mask per output bit and a check polarity vector. Call encode before posting and syndrome on receipt. A nonzero syndrome indicates a mismatch for that matrix.

## Integration limits

Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC.

Use the updated sim/tlul_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/tlul_advanced.sv](../hdl/tlul_advanced.sv)
- [hdl/tlul_responder_if.sv](../hdl/tlul_responder_if.sv)
- [hdl/tlul_if.sv](../hdl/tlul_if.sv)
- [hdl/tlul_block.svh](../hdl/tlul_block.svh)

## Reference and evidence

Design reference — TileLink 1.8.1 TL-UL and project user extension. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## TL-UL user-field packing and configurable integrity codes

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Polynomial generation of integrity matrices

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Mixed TL-UL operations and configurable wide integrity fields

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Ticketed multi-source TL-UL target with response integrity

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
