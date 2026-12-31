# Reading results from interrupted or failed windows

After a wide command returns, call read_results(first,count,bytes,flags) for a consecutive range of Get operations in the original item list. Count measures requests. Output bytes follow request order and ascending active lane order inside each request. The method uses issue and completion indices so bypass, reordering and source reuse do not change the mapping.

The method returns false with empty outputs for an invalid range, a non-Get in the selected range, missing result arrays or inconsistent completion indices. A true result indicates extraction succeeded. Only bytes with zero flags are usable. All other positions contain X. Use replies, returned and syndromes for the raw response. The original read_bytes still requires a successful window.

| Flag mask (decimal) | Meaning |
|---|---|
| 1 | No accepted A handshake |
| 2 | A accepted, awaiting D at interruption |
| 4 | Skipped due to failed prerequisite |
| 8 | Unexpected source, size or response opcode |
| 16 | Denied or unknown denial |
| 32 | Corrupt or unknown corruption indicator |
| 64 | Nonzero or unknown integrity syndrome |
| 128 | Unknown bits in this byte of an otherwise clean response |

Response flags 8 through 64 can combine. Results describe recorded handshakes before termination. Always inspect command status for unmatched D responses, reset and watchdog expiry. Drain or reset the bus before reusing unfinished source IDs.

~~~systemverilog
  import tlul_vip_pkg::*;
  task automatic example(tlul_wide_source #(40,128,10,96) src);
    tlul_wide_seq #(40,128,10,96) seq=new();
    logic [7:0] data[$];
    bit [7:0] flags[$];
    repeat(45) data.push_back(0);
    seq.command.source_pool_size=2;
    seq.command.bypass_busy=1;
    if(!seq.command.append_bytes(0,40'h107,1,data)) return;
    seq.start(src.sequencer);
    if(!seq.command.read_results(0,seq.command.items.size(),data,flags)) return;
    foreach(flags[k]) if(!flags[k]) $display("byte %0d = %h",k,data[k]);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Sparse reply rules

See [Select TL UL sparse replies by source opcode and active byte lanes](sparse_rules.md). Runtime qualification remains NOT_RUN.
