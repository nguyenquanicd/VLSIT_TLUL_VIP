# TileLink-UL block API

Get, PutFullData and PutPartialData with 1/2/4-byte sizes, masks, source IDs and D response capture. Reference profile — TileLink 1.8.1, TL-UL.

Create a tlul_seq and assign transaction = tlul_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

Exactly one word. Opcode 0/1/4 selects PutFullData/PutPartialData/Get. Partial data needs one mask. Return bits [4:0] encode denied, corrupt and opcode. Get replaces the word.

| Transaction field | Initial value |
|---|---|
| opt_addr | 0 |
| opt_opcode | 4 |
| opt_size | 2 |
| opt_source | 0 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Updated scope

TL-UL queued sources and user-field transport. Call issue_window(write_en, addresses, user_bits, values, reply_user, errors) for up to sixteen aligned Get or PutFullData words. The index selects source ID.

Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC. See [responder usage](responder.md).


## Extended profile

[Concurrent partial writes and configurable integrity generation](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## TL-UL user-field packing and configurable integrity codes

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Polynomial generation of integrity matrices

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Mixed TL-UL operations and configurable wide integrity fields

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Ticketed multi-source TL-UL target with response integrity

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.
