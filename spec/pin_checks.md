# Pin checker inventory

The [requirements table](requirements.csv) lists the concurrent assertions and cover properties in the [base checker](../hdl/tlul_checker.sv). Each row includes the property label, expression and disable condition. The first two columns retain the original baseline IDs and kinds. Status records runtime execution only. All entries remain NOT_RUN.

Enable the additional checks before releasing reset by setting the checker instance's strict_pins bit to one. For a base interface instance named bus use the following in the surrounding testbench.

~~~systemverilog
initial bus.u_checker.strict_pins = 1'b1;
~~~

Leave the bit clear for the original configuration and intentional fault injection. All properties sample on the rising reference clock. A trigger cover counts opportunities for a conditional check. It cannot establish successful completion of the consequent. These properties apply to the base interface instance. Compile-time alternatives and wide interfaces need their own signal mappings.

Check request and response controls for the 32-bit profile. Extend the A-channel hold check to source, size, parameter and corrupt. Hold the complete D response under backpressure.

| Additional assertion | Trigger | Required result |
|---|---|---|
| a_tlul_handshake | `(1)` | Same sample `(!$isunknown({a_valid,a_ready,d_valid,d_ready}))` |
| a_tlul_request | `(a_valid)` | Same sample `(!$isunknown({a_opcode,a_param,a_size,a_source,a_address,a_mask,a_corrupt}) && a_size<=2 && a_param==0)` |
| a_tlul_reply | `(d_valid)` | Same sample `(!$isunknown({d_opcode,d_size,d_source,d_denied,d_corrupt}) && d_size<=2 && d_opcode inside {0,1})` |
| a_tlul_d_hold | `(d_valid && !d_ready)` | Next sample `(d_valid && $stable({d_opcode,d_source,d_size,d_data,d_denied,d_corrupt}))` |
| a_tlul_extra_hold | `(a_valid && !a_ready)` | Next sample `($stable({a_size,a_source,a_param,a_corrupt}))` |
