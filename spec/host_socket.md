# TL-UL multi-host socket

Connect several same-clock TL-UL hosts to one device with `tlul_host_socket` in `hdl/tlul_profile.sv`. Use `N` upstream `tlul_mapped_if` instances and one downstream `tlul_mapped_if` instance with the same address, data, source and USER widths. Connect all interfaces to the socket clock and reset. Drive each host link from a requester and the target link from a device or a responder.

The socket reserves the high `$clog2(N)` source bits for the host index. A host can use all remaining low bits for its local IDs, including multiple outstanding requests. For example, with three hosts and an eight-bit source field, each host can use IDs 0 through 63. Host 2's local ID 5 travels downstream as 133 and returns upstream as 5. Keep each host's local source IDs unique until its D handshakes. A D reply can complete out of order across source IDs and goes to the host named by the returned tag. The selected host's D ready propagates back to the device.

The socket chooses A offers round robin and holds an offered port through downstream stalls. With reset asserted the socket suppresses transfer handshakes and clears its arbitration state. Invalid or unknown source bits on an offered upstream request raise that host's `bad_host_source` and exclude it from selection. An unknown or out-of-range downstream response tag raises `bad_target_source` and stalls that response for diagnosis. A normal link monitor should still correlate responses with live requests.

USER passes through by default. If USER check fields depend on source bits, enable `REMAP_INTEGRITY` and configure identical request maps and identical response maps across the links before traffic. The socket adjusts the existing USER checks for the source rewrite, preserving other attributes and the original syndrome so injected integrity faults remain visible. Use the mapped target's existing integrity policies for response generation and error handling.

[OpenTitan TL-UL source identifiers and M:1 sockets](https://opentitan.org/book/hw/ip/tlul/)

Use the [one-to-many device socket](device_socket.md) on the downstream link to route requests to several devices by address.
