# Independent-clock TL-UL link

Use `tlul_async_link` from `hdl/tlul_profile.sv` to connect two `tlul_mapped_if` links with independent clocks. Connect the initiator or upstream socket to `host` and the device or downstream socket to `target`. Both interfaces use matching address, data, source and USER widths. A and D use separate FIFOs and can stall independently. The bridge passes all fields, including source ID and USER, unchanged. Responses are returned in the order in which the target enqueues them on D.

Set `A_DEPTH` and `D_DEPTH` independently to powers of two of at least two entries. Set `SYNC_STAGES` to at least two. Each write waits for capacity visible in the write clock domain. Each read holds its payload while the receiving side stalls. The outstanding request budget at the host is still limited by source reuse rules and downstream capacity. Configure compatible USER maps on both endpoints.

Asserting either interface reset flushes both FIFOs. Each bridge direction resumes only after reset release has synchronized to its local clock. Use `host_link_rst_n` and `target_link_rst_n` as domain-local bridge status outputs. Both endpoint transaction trackers must cancel outstanding transfers when either reset asserts. If a bench resets only one interface, terminate or reset any affected transaction owners on the other side before resuming traffic. Flushing a buffered reply cannot undo a write already accepted by the device.

The FIFO uses Gray-coded pointer synchronization and a dual-clock storage path. Apply the implementation flow's reset, clock-domain and inter-bit skew constraints when mapping this optional block to hardware.

[OpenTitan TL-UL asynchronous FIFO profile](https://opentitan.org/book/hw/ip/tlul/#tlul_fifo_async)
