# Parameterized pin checks

Set the instance bit `strict_pins` before releasing reset. It defaults to zero. Reset or disabling checks aborts pending obligations.

```systemverilog
  logic clk,rst_n;
  tlul_mapped_if #(40,128,10,32) bus(clk,rst_n);
  initial bus.strict_pins=1;
```

The mapped A and D channels check the supported single-beat opcodes, size, control and USER vectors. A checks natural alignment, full or partial masks and selected write bytes. D checks denied and corrupt combinations. This assumes all USER bits are driven. Integrity syndrome and cross-channel matching are separate from these local predicates.

| Assertion | Trigger cover |
| --- | --- |
| a_wide_control | c_wide_control |
| a_wide_request | c_wide_request |
| a_wide_reply | c_wide_reply |

Covers count antecedent occurrences only. Runtime verification status is NOT_RUN.
