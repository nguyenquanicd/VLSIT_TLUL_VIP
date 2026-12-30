# TileLink-UL legacy single-request contract

32-bit Get and PutFullData, source 0, one outstanding. Single-request API excludes Partial writes, integrity sidebands and multiple sources.

Drive pins (name and optional width) — a_valid a_opcode:3 a_param:3 a_size:3 a_source:4 a_address:32 a_mask:4 a_data:32 a_corrupt d_ready. Sense pins — a_ready d_valid d_opcode:3 d_source:4 d_size:3 d_data:32 d_denied d_corrupt.
Request fields — addr:32 data:32 write. Default example — `addr=0; data=1; write=1;`.

Supply clk and active-low rst_n. The active driver begins on falling edges. One tick is one clk period. Configure serial timing through clk and the fields above. Use one clock period per CAN or USB bit and two per SPI or I2S bit. Connect split output enables to external pad logic. A low-drive request on an open-drain bus pulls the line low, otherwise release it. Bind passive observations to the corresponding interface pins externally.

The sequence retains the request object. Inspect its aborted flag and 32-bit result after completion. The result holds read samples for implemented read paths. Unsupported responses are outside this draft. The monitor publishes one sample per rising edge outside reset. Coverage samples the low bit of a_valid and a_ready. The assertion in requirements.csv is a proposed check only.

No approved baseline. Specification intake, protocol and independent DUT research, trace planning, architecture review and qualification remain pending.

See [block transfers](block_api.md) for extended behavior.
