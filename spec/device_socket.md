# TL-UL one-to-many device socket

Use `tlul_device_socket` in `hdl/tlul_profile.sv` between one `tlul_mapped_if` host and an array of target links with the same parameters, clock and reset. Set `N` to the port count. Set `LOW` and `HIGH` to inclusive address windows in target order. Address is the only routing input. By default, the original address, source ID and USER pass through to the selected target. A target receives the request when its A channel accepts it.

The socket supports up to `MAX_LIVE` outstanding requests. A source ID is held until the host accepts its D response. Replies from different targets can complete out of order. The socket tracks the requester-visible source and its destination and arbitrates eligible replies round robin into a one-response register that holds the payload stable under host backpressure. A legal D offer in the same cycle as its matching A handshake is supported.

An unmapped, ambiguous or unknown address asserts `decode_error` while A is offered. When that request is accepted, the socket schedules a local denied D completion with the original size and source. Get gets AccessAckData with corrupt set. Put gets AccessAck. Local responses use the host response map for their USER checks. Target responses keep the original USER fields, so configure consistent check maps on both sides.

Unknown, unsolicited and wrong-target response IDs assert `bad_target_response`. These offers are ineligible for routing. If a device transfers a zero-latency reply without accepting the matching request, the same output reports the fault and the payload is discarded. Reset clears outstanding requests and the response register. Reset all connected links together.

Use [the multi-host socket](host_socket.md) upstream when several hosts need to share this address map. Each composed host sees its original source ID on D.

[OpenTitan TL-UL 1:N sockets and source routing](https://opentitan.org/book/hw/ip/tlul/#tl-ul-socket-1n)

Place an [independent-clock link](async_link.md) on a host or device leg that uses another clock domain.

## Target-local address windows

Set `TRANSLATE_ADDRESS[port]` to present `TARGET_BASE[port] + (host_address - LOW[port])` to that target. For example, two devices can both expose local addresses starting at zero while occupying disjoint host windows. The source ID, size, mask, opcode and write data are retained. The target base and host window base must agree in their byte-lane bits, and the entire translated window must fit in the configured address width.

~~~systemverilog
tlul_device_socket #(
  .N(2), .AW(32), .DW(64), .SW(8), .UW(64),
  .LOW('{32'h4000_0000,32'h5000_0000}),
  .HIGH('{32'h4000_0fff,32'h5000_0fff}),
  .TRANSLATE_ADDRESS(2'b11), .TARGET_BASE('{32'h0,32'h0})
) socket(clk,rst_n,host,targets,decode_error,bad_target_response);
~~~

A translated access must fit entirely inside its host window, according to `a_size`. Set `CHECK_ADDRESS_SPAN=1` to apply the same check to untranslated ports. An overrun, unknown size or size larger than the data bus receives the existing local denied completion. A request matching two windows at its starting byte remains ambiguous. The device socket does not split it.

Configure the same request integrity map on the host and translated target. The socket adjusts only the check contribution from the rewritten address; unrelated USER attributes and any existing integrity mismatch are preserved. Replies keep the original source ID and USER bits. The socket's outstanding tracking, reply arbitration and same-cycle A/D support apply to both translated and untranslated ports.

Runtime qualification remains NOT_RUN.
