# Unreleased

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Get, PutFullData and PutPartialData with 1/2/4-byte sizes, masks, source IDs and D response capture. Verification deferred.


## Responder extension

Pipelined TL-UL target with queued sources, D response routing, user and integrity passthrough. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Concurrent partial writes and configurable integrity generation. See [integration notes](spec/extensions.md).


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


## Source-local response recovery

The monitor checks address alignment, masks, opcode, parameter, source reuse and D opcode/size matching. Unmatched responses are visible as malformed records. A timed-out source reserves one D completion per expired request so late replies cannot complete newer requests. Reset before reusing sources if a response has been permanently discarded.

Runtime qualification remains deferred.
