# Streaming scatter and gather

Pass `snapshot=0` to `append_scatter_copy` for a streaming copy across one or more source and destination spans. Total source and destination lengths must match. Destination spans may touch but must be disjoint. Source spans may be out of address order, include repeated addresses, and overlap the destination spans.

Forwarding follows the byte order of the supplied lists. A destination transfer waits for successful responses to the Gets that supply its data. It also waits for each Get that physically overlaps the destination transfer, including Gets in other source spans. This protects unread source data while allowing independent destination transfers to run as soon as their relevant reads complete. The planner retains original operation indices in the dependency list.

A failed source response suppresses writes that depend on it. A failure can leave independently issued writes visible. Inspect `skipped`, `issue_order`, `completion_order` and the raw responses before interpreting a partial result. Use fences or appropriate overlap ordering around unrelated transactions. Source ID recycling, request release offsets and response backpressure use their existing window policies.

The example uses nonmonotonic source and destination addresses and a repeated source region. It enables bypass so eligible writes may proceed while unrelated reads remain outstanding.


~~~systemverilog

  import tlul_vip_pkg::*;
  task automatic scatter(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    seq.command.source_pool_size=4;
    seq.command.max_live=4;
    seq.command.bypass_busy=1;
    if(!seq.command.append_scatter_copy(
       '{40'h220,40'h101,40'h225},'{9,11,5},
       '{40'h400,40'h102,40'h220},'{8,11,6},0,4,'0,'0,0))
      $fatal(1,"Invalid streaming copy layout");
    seq.start(src.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.
