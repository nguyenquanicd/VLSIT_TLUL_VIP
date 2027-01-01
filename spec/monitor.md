# TileLink-UL · TL-UL request and reply correlation

## Usage

Match accepted A and D beats by source including same-edge returns. words contains A data then D data. The record keeps both USER fields, both sizes and opcodes, the byte mask, denied and corruption flags.

Connect agent.monitor.transfers to a subscriber of tlul_transfer. The existing samples port continues to publish tlul_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Use the base 32-bit link. Wider mapped interfaces expose target tickets.

Use sim/tlul_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/tlul_if.sv](../hdl/tlul_if.sv)
- [uvm/tlul_agent.svh](../uvm/tlul_agent.svh)
- [uvm/tlul_cfg.svh](../uvm/tlul_cfg.svh)
- [uvm/tlul_driver.svh](../uvm/tlul_driver.svh)
- [uvm/tlul_item.svh](../uvm/tlul_item.svh)
- [uvm/tlul_monitor.svh](../uvm/tlul_monitor.svh)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — TileLink 1.8.1 TL-UL and project user extension. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Source-local response recovery

The monitor checks address alignment, masks, opcode, parameter, source reuse and D opcode/size matching. An earlier A using the same source remains outstanding on the cycle of its D handshake. The first A for an idle source can still pair with a zero-latency D on that edge. Unmatched responses are visible as malformed records. A timed-out source reserves one D completion per expired request so late replies cannot complete newer requests. Reset before reusing sources if a response has been permanently discarded.


## Mapped TL-UL windows

See [source reuse, channel integrity fields and passive observation](source_pool.md).

## Scheduling and backpressure

See [source reuse, masked dependencies and handshake traces](scheduling.md).

## Explicit prediction

See [passive register prediction](prediction.md) for wide monitor connections, byte handling and error filtering.
