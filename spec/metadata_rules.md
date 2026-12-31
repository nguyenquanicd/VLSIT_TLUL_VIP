# Sparse rules for USER and size

Extend `add_sparse_rule` with an optional size encoding and request USER mask and value. Size selects the A channel log2 byte count. Its default value of -1 leaves size unrestricted. A zero request mask ignores USER. Selected USER bits must be known and match the configured value. Matching still combines with opcode, source, active byte range, skip and hit limit.

A rule can also set selected D USER bits with `reply_user_mask` and `reply_user_value`. The target starts with its existing constant and echoed values, applies the rule's USER override, encodes response integrity, and finally applies the configured bit flips. Select application metadata positions if the override must reach the wire unchanged. Any positions owned by the integrity map receive their encoded values.

Rules run only for requests that pass the existing format, region, permissions and configured integrity policy. A USER mismatch does not consume a rule's skip or hit budget. A matched deny rule still suppresses storage effects, and wait or metadata-only rules preserve the operation. The example gives a selected Get a delayed, tagged reply and denies one matching partial Put.


~~~systemverilog

  task automatic configure(virtual tlul_mapped_if #(40,128,10,96) target);
    target.sparse_mode=1;
    target.add_sparse_region(0,4095,1,1,1);
    target.add_sparse_rule(40'h100,40'h13f,4,10'h5,10'h3ff,
      .min_latency(6),.size(2),
      .request_user_mask(96'h3),.request_user_value(96'h1),
      .reply_user_mask(96'hf00),.reply_user_value(96'h900));
    target.add_sparse_rule(40'h100,40'h13f,1,10'h5,10'h3ff,
      .deny(1),.limit(1),.request_user_mask(96'h3),.request_user_value(96'h2));
  endtask

~~~


Runtime qualification remains NOT_RUN.
