# Scatter and gather forwarding

Use append_scatter_copy on tlul_wide_item. Pass input addresses, input lengths, output addresses, output lengths, first read source and first write source. Optional arguments select read USER, write USER and snapshot (default enabled). All lengths count bytes. Both lists must be nonempty with positive lengths and matching totals up to 2147483647. Output intervals may touch but must not overlap each other. Source intervals may overlap each other and any destination.

The planner concatenates the inputs in list order and partitions that stream in output order. Every range starts a separate naturally aligned transfer plan. Source numbers advance across ranges unless source_pool_size selects recycling, in which case each range starts at the corresponding pool base. Invalid layouts or source conflicts leave the original command intact.

The [copy dependency policy](byte_copy.md) applies to the whole list. In snapshot mode every selected input byte must return known and every read must succeed before any write. The first successful Put releases later writes. Streaming mode instead protects each write with its forwarding and physical overlap dependencies across all spans. Writes have no rollback or isolation from external writers. Use fences when composing with earlier operations.

The example redistributes 32 bytes, writing back into two input ranges and a third destination.

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic scatter(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    seq.command.source_pool_size=4;
    seq.command.max_live=4;
    seq.command.bypass_busy=1;
    if(!seq.command.append_scatter_copy(
       '{40'h101,40'h220},'{11,21},
       '{40'h220,40'h101,40'h400},'{8,11,13},0,4))
      $fatal(1,"Invalid copy layout");
    seq.start(src.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Streaming scatter and gather

See [Stream TL UL scatter gather copies across multiple arbitrary spans](stream_scatter.md). Runtime qualification remains NOT_RUN.
