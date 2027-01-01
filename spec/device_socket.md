# TL-UL one-to-many device socket

Use `tlul_device_socket` in `hdl/tlul_profile.sv` between one `tlul_mapped_if` host and an array of target links with the same parameters, clock and reset. Set `N` to the port count. Set `LOW` and `HIGH` to inclusive address windows in target order. Address is the only routing input. The original address, source ID and USER pass through to the selected target. A target receives the request when its A channel accepts it.

The socket supports up to `MAX_LIVE` outstanding requests. A source ID is held until the host accepts its D response. Replies from different targets can complete out of order. The socket tracks the requester-visible source and its destination and arbitrates eligible replies round robin into a one-response register that holds the payload stable under host backpressure. A legal D offer in the same cycle as its matching A handshake is supported.

An unmapped, ambiguous or unknown address asserts `decode_error` while A is offered. When that request is accepted, the socket schedules a local denied D completion with the original size and source. Get gets AccessAckData with corrupt set. Put gets AccessAck. Local responses use the host response map for their USER checks. Target responses keep the original USER fields, so configure consistent check maps on both sides.

Unknown, unsolicited and wrong-target response IDs assert `bad_target_response`. These offers are ineligible for routing. If a device transfers a zero-latency reply without accepting the matching request, the same output reports the fault and the payload is discarded. Reset clears outstanding requests and the response register. Reset all connected links together.

Use [the multi-host socket](host_socket.md) upstream when several hosts need to share this address map. Each composed host sees its original source ID on D.

[OpenTitan TL-UL 1:N sockets and source routing](https://opentitan.org/book/hw/ip/tlul/#tl-ul-socket-1n)

Place an [independent-clock link](async_link.md) on a host or device leg that uses another clock domain.
