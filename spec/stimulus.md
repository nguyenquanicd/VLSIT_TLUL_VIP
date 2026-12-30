# TLUL stimulus and coverage

Use tlul_window_seq for 1–16 concurrent mixed Get, PutFullData and PutPartialData requests. Set addresses, data, users, ops, sizes and lanes in slot order. Source equals slot index. Size encodes log2(bytes). Inspect last_item.words for read data, replies for D user and errors for the per-source error bitmap. Data is lane positioned.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in tlul_error_seq drives RESERVED_OPCODE for one sample and restores idle. Its exp_chk_id names tlul_chk_pkg::FAULT_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- tlul_block_seq
- tlul_get_seq
- tlul_put_full_seq
- tlul_put_partial_seq
- tlul_byte_seq
- tlul_window_seq
- tlul_error_seq

## Example inside a UVM task

```systemverilog
tlul_block_seq s = new();
if (!s.randomize() with { count == 1; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-TLUL-OUTCOME samples malformed and reset-aborted records. COV-TLUL-MODES excludes those records and crosses opcode with span and each remaining field individually.

Observed fields include opcode, size, mask, denied, reply_corrupt, source. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/tlul_block.svh](../hdl/tlul_block.svh)
- [hdl/tlul_checker.sv](../hdl/tlul_checker.sv)
- [hdl/tlul_chk_pkg.sv](../hdl/tlul_chk_pkg.sv)
- [uvm/tlul_agent.svh](../uvm/tlul_agent.svh)
- [uvm/tlul_coverage.svh](../uvm/tlul_coverage.svh)
- [uvm/tlul_driver.svh](../uvm/tlul_driver.svh)
- [uvm/tlul_item.svh](../uvm/tlul_item.svh)
- [uvm/tlul_monitor.svh](../uvm/tlul_monitor.svh)
- [uvm/tlul_vip_pkg.sv](../uvm/tlul_vip_pkg.sv)
- [uvm/seq/tlul_library.svh](../uvm/seq/tlul_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.
