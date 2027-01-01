# Mixed sparse and external TL-UL regions

Set sparse_mode before starting the mapped target. Use add_sparse_region for local byte storage and add_external_region for windows handled by an external policy. Both APIs take inclusive, disjoint address ranges. The whole nominal transfer must be inside one region, including masked puts. An external region can allow or deny reads and writes independently. Its latency is a minimum delay applied after the policy supplies a reply.

```systemverilog
tlul_mapped_if #(48,128,8,32) link(clk,rst_n);
initial begin
  link.sparse_mode=1;
  link.add_sparse_region(48'h1_0000_0000,48'h1_0000_ffff,1,1,6);
  link.add_external_region(48'h2_0000_0000,48'h2_0000_00ff,1,0,2);
  link.target();
end
```

Only accepted external-region requests appear in captured. Use one mailbox consumer, or bind the existing typed UVM target and reply to its notice. Preserve D response semantics for the supplied request. The interface retains the request's source and size and applies the configured D USER integrity and fault map.

Malformed, unmapped and disallowed requests produce local denied responses. The configured request integrity policy applies before forwarding. An external policy receives the corrupt flag on eligible puts and decides how to handle it. Local sparse reply rules and poisoned byte storage apply only to local storage regions.

Both routes share capacity, D backpressure, resets and source ID tracking. A delayed external reply leaves other accepted local requests eligible for completion. Reset invalidates tickets. Unknown, duplicate and local-only reply tickets are discarded. With sparse_mode disabled, all requests continue through the existing external API.

See [TileLink 1.8.1 TL-UL requests](https://starfivetech.com/uploads/tilelink_spec_1.8.1.pdf#page=48) and [data responses](https://starfivetech.com/uploads/tilelink_spec_1.8.1.pdf#page=51).

Runtime qualification remains NOT_RUN.
