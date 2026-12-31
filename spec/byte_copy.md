# TL-UL byte range forwarding

Call append_copy(from_addr,to_addr,length,read_source,write_source,snapshot,read_user,write_user) on a tlul_wide_item. Addresses and length are in bytes. The last three parameters default to one, zero and zero respectively. Use on memory where reads and writes have the intended semantics. No additional manager or atomic operation is introduced.

The helper builds all Gets followed by all PutFullData operations using [append_bytes](source_pool.md). Each range is partitioned independently into naturally aligned transfers. The logical byte offsets determine [forwarding dependencies](dependencies.md), so a write can source lanes from several responses and one response can feed multiple writes. Source IDs come from the two specified starting points. With source_pool_size set, each side cycles through that many IDs. The pools may overlap when recycling is enabled. Otherwise allocate distinct unused IDs for every operation. Invalid address ranges, empty lengths and rejected source plans return zero without appending either half.

## Scheduling policies

* With snapshot enabled, every read must complete successfully before the first write is offered. An unknown bit on any selected read byte counts as a failed response. Denial, corruption, size or opcode mismatch and integrity errors also block the first write. Every later write depends on the first write succeeding. This keeps the number of added prerequisites linear in the transfer count. Later writes can complete independently. A failed write does not undo earlier writes.
* With snapshot clear, writes depend on the returned bytes they need and on successful reads of all physically overlapping source addresses. This supports either direction of overlap without clobbering unread input. Failure can leave an independently issued portion of the destination updated. Enable bypass_busy for eligible operations to advance past blocked requests.
* The rules apply within this copy. Use fences or order_overlaps when combining copies with other operations that touch the same addresses. Concurrent external writers can change the source during the read sequence. Neither policy provides isolation from other managers.

## Results and direct use

Inspect status, skipped, offered_items, issue_order and completion_order. The planned write data is a placeholder. The accepted data is merged before calculating request integrity. With a direct interface pass the command's dependencies followed by known_gets to exchange_with_flips. The optional known_gets queue contains zero-based Get indices requiring known data on enabled lanes. Out-of-range and non-Get entries reject the window before the first A offer. Unselected lanes may remain unknown.

## Example

A 37-byte source at 103h and destination at 109h overlap and start on different lanes of a 128-bit bus. The read pool contains IDs 2 through 4 and the write pool IDs 5 through 7. The source throttles D and allows four live transactions. Provide a responding target and a suitable window budget.

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic move_bytes(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    seq.command.source_pool_size=3;
    seq.command.max_live=4;
    seq.command.bypass_busy=1;
    seq.command.ready_pattern='{1,0,1};
    if(!seq.command.append_copy(40'h103,40'h109,37,2,5,1))
      $fatal(1,"Invalid copy plan");
    seq.start(src.sequencer);
    $display("Status %0d, issued %p, skipped %p",seq.command.status,
             seq.command.issue_order,seq.command.skipped);
  endtask
~~~

Runtime qualification remains deferred.

## Scatter and gather

See [Forward TL-UL scatter gather byte ranges through a shared read snapshot](scatter_copy.md). Runtime qualification remains NOT_RUN.

## Partial read results

See [Extract partial TL-UL reads across faults and recycled source IDs](partial_reads.md). Runtime qualification remains NOT_RUN.

## Streaming scatter and gather

See [Stream TL UL scatter gather copies across multiple arbitrary spans](stream_scatter.md). Runtime qualification remains NOT_RUN.
