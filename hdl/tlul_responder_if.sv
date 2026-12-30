// SPDX-License-Identifier: Apache-2.0
package tlul_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface tlul_responder_if  (
  input logic clk,rst_n,
  input logic a_valid,d_ready,a_corrupt,input logic [2:0] a_opcode,a_size,
  input logic [3:0] a_source,a_mask,input logic [31:0] a_address,a_data,a_user,
  output logic a_ready,d_valid,d_denied,d_corrupt,output logic [2:0] d_opcode,d_size,
  output logic [3:0] d_source,output logic [31:0] d_data,d_user
);
  timeunit 1ns; timeprecision 1ps;
  import tlul_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  packet pending[$]; bit [15:0] busy;

  task automatic idle();
    a_ready=0; d_valid=0; d_denied=0; d_corrupt=0; d_data=0; d_user=0; d_source=0; d_size=0; d_opcode=0; pending.delete(); busy=0;
  endtask

  task automatic respond();
    packet q,r;
    fork
      forever begin
        @(negedge clk); a_ready=!a_valid || !busy[a_source];
        @(posedge clk);
        if(a_valid && a_ready) begin
          q=new(); q.address=a_address; q.id=a_source; q.meta={a_corrupt,a_opcode,a_size};
          q.write=a_opcode!=4; q.data.push_back(a_data); q.mask.push_back(a_mask); q.side.push_back(a_user);
          pending.push_back(q); busy[a_source]=1; requests.put(q);
        end
      end
      forever begin
        packet a;
        do @(negedge clk); while(!pending.size());
        a=pending.pop_front(); next_reply(r);
        repeat(r.delay_cycles) @(negedge clk);
        d_opcode=a.write?0:1; d_source=a.id; d_size=a.meta[2:0];
        d_denied=r.code[0]; d_corrupt=r.code[1]; d_data=r.word(0); d_user=r.aux(0);
        d_valid=1; do @(posedge clk); while(d_ready!==1);
        busy[a.id]=0; @(negedge clk); d_valid=0;
      end
    join
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
    end
  endtask
endinterface
