# Timed request release

Populate `release_cycles` on a `tlul_wide_item` to specify the earliest cycle on which each request can be offered. Supply one unsigned offset per request in submission order. Cycle zero is the first sampled bus cycle in the exchange. An empty schedule makes all requests eligible from cycle zero. Set the schedule after constructing the request list so its length matches. A mapped interface caller can supply the same queue as the final argument of `exchange_with_flips`.

An unreleased request blocks the head of the window when `bypass_busy` is disabled. With bypass enabled, the scheduler can select a later released request if source ownership, byte overlap, prerequisites and the live request limit permit it. Eligibility is checked before asserting A_VALID for the selected request. Once offered, it retains its payload until accepted or the exchange aborts. D_READY follows its existing schedule during wait cycles.

Release offsets consume the same cycle budget as accepted and stalled offers. A requested release at or after the budget remains eligible for timeout or dependency cancellation. Treat the issue and completion traces as the record of actual bus activity. The example prepares three single-byte Gets and allows the third to bypass the second on independent addresses.


~~~systemverilog

  import tlul_vip_pkg::*;
  task automatic timed_window();
    tlul_wide_item #(40,128,10,96) cmd;
    cmd=new("timed");
    for(int n=0;n<3;n++)
      if(!cmd.append_bytes(0,40'h100+40'(16*n),10'(n),'{8'h00}))
        $fatal(1,"Could not build TL-UL timed window");
    cmd.release_cycles='{0,12,3};
    cmd.bypass_busy=1;
    cmd.max_live=2;
    cmd.ready_pattern='{1,0,1};
    cmd.budget=40;
  endtask

~~~


Runtime qualification remains NOT_RUN.
