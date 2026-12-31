# Sparse TL-UL reply rules

Register rules with add_sparse_rule before target startup in sparse_mode. The first eligible rule wins. Use an inclusive byte range, an opcode (PutFullData 0, PutPartialData 1, Get 4 or -1 for any), and source value and mask. A zero mask ignores source. At least one active byte lane must overlap the range. Disabled PutPartialData lanes do not match.

Rules apply once per A handshake after normal format, region, permissions and configured request integrity checks. A skip count passes over that many eligible handshakes. A limit caps hits, with zero allowing unlimited hits. Earlier skipped rules can fall through to later rules. Counts persist across reset. The same source may use the same rule again after its earlier D handshake retires.

Use deny to suppress the entire storage operation. A denied Get returns zero data with corrupt asserted. Use corrupt_get for opcode 4 to set corrupt on the read snapshot without changing stored bytes or their poison state. Flip is XORed with sparse_flip and applied after response integrity encoding. Select the intended D USER positions according to the configured response map.

The effective reply latency is the maximum of the region delay and min_latency. Existing ticket scheduling lets another ready source finish first. The D payload and check bits are held while backpressured. Inspect sparse_rules[i].hits to count selected responses and read_results to classify recorded bytes.

The example denies one masked write from source 4 and marks matching reads from source 5 corrupt.

~~~systemverilog
  task automatic configure(virtual tlul_mapped_if #(40,128,10,96) target);
    target.sparse_mode=1;
    target.add_sparse_region(0,4095,1,1,1);
    target.add_sparse_rule(40'h100,40'h13f,1,10'h004,10'h3ff,
                           .deny(1),.min_latency(6),.limit(1));
    target.add_sparse_rule(40'h100,40'h13f,4,10'h005,10'h3ff,
                           .corrupt_get(1),.min_latency(3));
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Sparse rules for USER and size

See [Match TL UL sparse reply rules on request metadata and size](metadata_rules.md). Runtime qualification remains NOT_RUN.
