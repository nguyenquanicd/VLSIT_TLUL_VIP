# TileLink-UL responder

Pipelined TL-UL target with queued sources, D response routing, user and integrity passthrough.

## Connection

Compile sim/tlul_vip.f with UVM. Use tlul_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The tlul_responder component in tlul_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default widths see the parameterized UVM integration guide.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual tlul_responder_if)::set(this,"peer","vif",bus);
peer = tlul_vip_pkg::tlul_responder::type_id::create("peer",this);
~~~

Declare peer as tlul_vip_pkg::tlul_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use tlul_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Legacy queue contents persist by default. Set flush_on_reset to discard stale policy entries.

Set reply.side[0] for D user bits. Reply code bits 0 and 1 select denied and corrupt.

## Limits

Use source_pool_size to recycle IDs after D completion. Each live request needs a distinct ID. Select power-of-two DW 8–1024 and map A and D integrity fields to the SoC. See [extension API](extensions.md) for details. No qualification results.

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


## Out-of-order D responses

Each source may have one pending request. The first eligible request in arrival order drives D. Delay counts reference cycles after posting. A stalled D beat retains its data. A readiness samples 1 ps after the falling edge, so the half period must exceed 1 ps.

Set bus.ticket_mode before starting serve. The default is FIFO. When ticket mode is enabled, respond once to each published packet whose needs_reply flag is set. Use the original handle delivered through peer.observed or bus.requests. Keep all published packets read-only. A missing reply waits until reset. A response submitted with post cannot resolve a ticket.

~~~systemverilog
// In a subscriber with access to peer and the observed request q
tlul_responder_pkg::packet r = new();
r.data.push_back(32'h12);
if (q.needs_reply && !peer.reply_to(q,r))
  $warning("Stale or duplicate request");
~~~

reply_to returns zero for a foreign, duplicate, stale or unissued handle. It copies an accepted response before returning. Reset revokes outstanding tickets and their answers even when legacy queues persist. Direct interfaces provide the same reply_to function.

### Reset and ownership

Each observation is a packet snapshot with a monotonically increasing ticket and the current reset epoch. The UVM post method copies its argument. Configure flush_on_reset before service to discard pending requests and queued responses at an asserted reset during service. This includes any keyed policies, AXI read replies, UART mirror or USB endpoint queues present in this interface. Configuration tables and mapped storage remain separate. The default retains queued traffic. Direct users can call discard_queued while service is quiescent. Runtime qualification remains deferred.


## Parameterized UVM integration

AW, DW, SW and UW select address, data, source and user widths. Supply one user value per request. Optional flips are XOR masks applied after request USER encoding. An empty queue injects nothing. The direct task is exchange_with_flips. Configure both field maps for the connected device. Inspect returned, syndromes and replies in issue order.

See [interface types and example](typed_uvm.md).

## Optional mapped storage policy

Enable the [sparse TL-UL target](sparse_target.md) for local replies, byte corruption tracking and region permissions. Use one captured consumer in external mode or for mapped external regions.

## Mixed sparse and external regions

See [Mixed sparse and external TL-UL regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
