# TileLink-UL responder

Pipelined TL-UL target with queued sources, D response routing, user and integrity passthrough.

## Connection

Compile sim/tlul_vip.f with UVM. Use tlul_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The tlul_responder component in tlul_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual tlul_responder_if)::set(this,"peer","vif",bus);
peer = tlul_vip_pkg::tlul_responder::type_id::create("peer",this);
~~~

Declare peer as tlul_vip_pkg::tlul_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use tlul_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

Set reply.side[0] for D user bits. Reply code bits 0 and 1 select denied and corrupt.

## Limits

One distinct source per in-flight request, power-of-two data widths 8–1024. Integrity placement and polynomials follow the SoC configuration. See [extension API](extensions.md) for details. No qualification results.

## Companion API

Call issue_window(write_en, addresses, user_bits, values, reply_user, errors) for up to sixteen aligned Get or PutFullData words. The index selects source ID.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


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
