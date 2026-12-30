# Passive register prediction

Create the monitor, feed and uvm_reg_predictor during build. Call this example from connect_phase with a locked, byte-addressed little-endian map. The last parameter of the feed and adapter must match the map width in bytes. The example uses a 4-byte map and a 128-bit interface. A passive connection does not require a source sequencer. If a frontdoor also uses the map, keep auto prediction disabled to avoid double updates.

~~~systemverilog
  import tlul_vip_pkg::*;
  typedef tlul_wide_monitor #(32,128,8,64) monitor_t;
  typedef tlul_wide_reg_feed #(32,128,8,64,4) feed_t;
  typedef tlul_wide_reg_adapter #(32,128,8,64,4) adapter_t;
  typedef uvm_reg_predictor #(tlul_reg_sample) predictor_t;
  function automatic void connect_prediction(uvm_reg_map regs,monitor_t mon,
      feed_t feed,predictor_t pred);
    adapter_t adapter=new();
    regs.set_auto_predict(0);
    pred.map=regs;
    pred.adapter=adapter;
    mon.transfers.connect(feed.analysis_export);
    feed.accesses.connect(pred.bus_in);
  endfunction
~~~

## TL-UL observations

Connect the mapped monitor and configure the project request and response integrity maps before traffic. The feed requires both handshakes with valid association, zero integrity syndromes, stable stalled payloads, no corruption and no denial. It uses the request mask and selects A data on writes or D data on reads. Observations arrive in response order even with multiple live sources.

## Address and byte handling

The feed splits physical beats into aligned register words in increasing address order. Each accesses publication contains one operation with map-relative lane numbers and an absolute byte address. Empty slices are skipped. Unknown enabled bytes suppress that slice. Disabled bytes are zero with their byte enables clear. published counts emitted words, partial counts partially enabled slices and rejected counts discarded observations or slices.

UVM field prediction assumes a field is enabled as a unit. For sparse transfers use byte enables only when they cover whole fields and the register model implements the intended access semantics. Set full_words_only before traffic to suppress partial slices for maps that cannot predict them. Avoid whole-register read comparisons on partial reads. For registers spanning multiple map words, use the predictor only if each register operation supplies all required words without competing accesses. Reset any partially assembled register predictions in the environment when resetting the DUT.

The feed observes bus completions. Device-specific read side effects, alias handling and internal state changes require the corresponding register model. Functional qualification is pending.
