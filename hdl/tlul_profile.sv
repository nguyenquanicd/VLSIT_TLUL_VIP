// SPDX-License-Identifier: Apache-2.0

package tlul_profile_pkg;
  timeunit 1ns; timeprecision 1ps;
  import tlul_integrity_pkg::*;
  class user_codec;
    integrity_matrix matrix;
    int unsigned shift;
    function new();
      matrix=new(); shift=0;
    endfunction
    // File header: width, LSB offset and hex polarity. Then one 128-bit hex mask per bit.
    function void load(string path);
      int fd,n,rc; bit [31:0] inv;
      bit [127:0] masks[$],row;
      fd=$fopen(path,"r");
      if(!fd) $fatal(1,"Integrity file unavailable");
      rc=$fscanf(fd,"%d %d %h",n,shift,inv);
      if(rc!=3 || n<1 || n>32 || shift>32-n) $fatal(1,"Bad integrity header");
      repeat(n) begin
        if($fscanf(fd,"%h",row)!=1) $fatal(1,"Missing parity row");
        masks.push_back(row);
      end
      $fclose(fd); matrix.configure(masks,inv);
    endfunction
    // Generate an affine XOR matrix from a serial MSB-first CRC recurrence.
    function void use_crc(input int unsigned width,bits,offset,
                          input bit [31:0] poly,seed,final_xor);
      bit [127:0] rows[$];
      bit [31:0] state,bias,mask;
      bit feedback;
      if(!width || width>32 || offset>32-width || !bits || bits>128)
        $fatal(1,"CRC field size");
      mask='1; mask>>=32-width; shift=offset;
      repeat(width) rows.push_back(0);
      for(int column=-1;column<int'(bits);column++) begin
        state=column<0?seed:0;
        for(int k=bits-1;k>=0;k--) begin
          feedback=state[width-1]^(column==k);
          state=(state<<1)^(feedback?poly:0);
        end
        if(column<0) bias=(state^final_xor)&mask;
        else for(int j=0;j<width;j++) rows[j][column]=state[j];
      end
      matrix.configure(rows,bias);
    endfunction
    function void use_byte_parity();
      bit [127:0] masks[$];
      shift=0;
      for(int i=0;i<16;i++) masks.push_back(128'hff<<(8*i));
      matrix.configure(masks,16'hffff);
    endfunction
    function logic [127:0] pack_request(input bit [31:0] addr,data,
      input bit [3:0] mask,source,input bit [2:0] opcode,size,input bit corrupt);
      return {49'b0,corrupt,size,opcode,source,mask,addr,data};
    endfunction
    function logic [31:0] encode_user(input logic [127:0] message,input logic [31:0] user);
      logic [31:0] field_mask;
      field_mask=(32'hffffffff>>(32-matrix.width))<<shift;
      return (user&~field_mask)|(matrix.encode(message)<<shift);
    endfunction
    function logic [31:0] syndrome(input logic [127:0] message,input logic [31:0] user);
      return matrix.syndrome(message,user>>shift);
    endfunction
  endclass

  // Multiple independently placed integrity fields sharing one user bus.
  class field_map #(int PAYLOAD=256,USER=64);
    typedef logic [PAYLOAD-1:0] message_t;
    typedef logic [USER-1:0] user_t;
    bit [PAYLOAD-1:0] rows[USER];
    bit [USER-1:0] invert,used;
    function void set_row(int index,bit[PAYLOAD-1:0] mask,bit inv);
      if(index<0 || index>=USER) $fatal(1,"Field index");
      rows[index]=mask; invert[index]=inv; used[index]=1;
    endfunction
    // Arbitrary USER bit positions and payload masks. Validate the entire
    // proposed field before committing any of its rows.
    function bit add_rows(input int unsigned positions[$],input message_t masks[$],
                          input user_t polarity='0);
      bit [USER-1:0] reserved;
      reserved=used;
      if(!positions.size() || positions.size()!=masks.size()) return 0;
      foreach(positions[i]) begin
        if(positions[i]>=USER || reserved[positions[i]] ||
           $isunknown(masks[i]) || $isunknown(polarity[positions[i]])) return 0;
        reserved[positions[i]]=1;
      end
      foreach(positions[i]) set_row(positions[i],masks[i],polarity[positions[i]]);
      return 1;
    endfunction

    function bit add_parity(input int unsigned offset,first,count,group_size,
                            input bit odd=1);
      int unsigned positions[$],n;
      message_t masks[$],row;
      if(!count || !group_size || first>=PAYLOAD || count>PAYLOAD-first ||
         offset>=USER) return 0;
      n=(count-1)/group_size+1;
      if(n>USER-offset) return 0;
      for(int i=0;i<n;i++) begin
        positions.push_back(offset+i); row='0;
        for(int k=i*group_size;k<count && k-i*group_size<group_size;k++)
          row[first+k]=1;
        masks.push_back(row);
      end
      return add_rows(positions,masks,odd?'1:'0);
    endfunction

    function void add_crc(input int offset,width,lsb,count,
        input user_t polynomial,seed,xor_out,input bit reflected);
      user_t state,bias;
      bit feedback;
      if(offset<0 || width<1 || offset+width>USER || lsb<0 || count<1 ||
         lsb+count>PAYLOAD) $fatal(1,"Field range");
      for(int i=0;i<width;i++) begin
        if(used[offset+i]) $fatal(1,"Overlapping fields");
        rows[offset+i]=0;
      end
      for(int column=-1;column<count;column++) begin
        state=column<0?seed:0;
        for(int j=0;j<count;j++) begin
          if(reflected) begin
            feedback=state[0]^(column==j);
            for(int k=0;k<width-1;k++) state[k]=state[k+1];
            state[width-1]=0;
          end else begin
            feedback=state[width-1]^(column==count-1-j); state<<=1;
          end
          if(feedback) state^=polynomial;
        end
        if(column<0) bias=state^xor_out;
        else for(int i=0;i<width;i++) rows[offset+i][lsb+column]=state[i];
      end
      for(int j=0;j<width;j++) begin used[offset+j]=1; invert[offset+j]=bias[j]; end
    endfunction
    function user_t encode(message_t message,user_t user);
      user_t result;
      result=user;
      foreach(rows[j]) if(used[j]) result[j]=^(rows[j]&message)^invert[j];
      return result;
    endfunction
    function user_t syndrome(message_t message,user_t user);
      return (encode(message,user)^user)&used;
    endfunction
  endclass
endpackage

package tlul_bus_types_pkg;
  timeunit 1ns; timeprecision 1ps;
  class geometry #(int AW=32,DW=64,SW=8,UW=64);
    typedef struct packed {
      int unsigned parent,child,src_lane,dst_lane,bytes;
      bit require_ok;
    } dependency_t;
    localparam int B=DW/8;
    typedef struct packed {
      logic corrupt;
      logic [2:0] size,opcode;
      logic [SW-1:0] source;
      logic [B-1:0] mask;
      logic [AW-1:0] address;
      logic [DW-1:0] data;
    } request_t;
    typedef struct packed {
      logic denied,corrupt;
      logic [2:0] size,opcode;
      logic [SW-1:0] source;
      logic [DW-1:0] data;
    } response_t;
    typedef struct packed {
      longint unsigned ticket;
      request_t request;
      logic [UW-1:0] user,syndrome;
      bit malformed;
    } captured_t;
    typedef struct packed {
      longint unsigned ticket;
      logic [DW-1:0] data;
      logic [UW-1:0] user,flip;
      bit denied,corrupt;
      int unsigned latency;
    } reply_t;
  endclass
endpackage

interface tlul_mapped_if #(parameter int AW=32,DW=64,SW=8,UW=64)(input logic clk,rst_n);
  timeunit 1ns; timeprecision 1ps;
  localparam int B=DW/8;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) types_t;
  typedef types_t::request_t request_t;
  typedef types_t::response_t response_t;
  tlul_profile_pkg::field_map #($bits(request_t),UW) request_map=new();
  tlul_profile_pkg::field_map #($bits(response_t),UW) response_map=new();
  request_t a;
  response_t d;
  logic [UW-1:0] a_user,d_user;
  logic a_valid=0,a_ready,d_valid,d_ready=0;
  initial if(DW<8 || DW>1024 || (DW&(DW-1)) || AW<1 || SW<1 || UW<1)
    $fatal(1,"TL-UL parameters");
  bit recycle_sources=0;
  // Original request indices, appended only on successful handshakes.
  typedef types_t::dependency_t dependency_t;
  int unsigned issue_order[$],completion_order[$],skipped[$];
  request_t offered_items[$];
  function automatic bit conflicts(input request_t before_req,after_req);
    if(before_req.source==after_req.source) return 1;
    if(before_req.opcode==4 && after_req.opcode==4) return 0;
    return (before_req.address/B==after_req.address/B) &&
           |(before_req.mask & after_req.mask);
  endfunction
  task automatic exchange(input request_t items[$],input logic[UW-1:0] users[$],
      input int unsigned budget,output response_t replies[$],
      output logic[UW-1:0] returned[$],syndromes[$],output int status);
    logic [UW-1:0] no_flips[$];
    exchange_with_flips(items,users,no_flips,budget,replies,returned,syndromes,status);
  endtask
  task automatic exchange_with_flips(input request_t items[$],input logic[UW-1:0] users[$],
      input logic[UW-1:0] flips[$],input int unsigned budget,output response_t replies[$],
      output logic[UW-1:0] returned[$],syndromes[$],output int status,input bit allow_reuse=0,
      input bit bypass_busy=0,input bit order_overlaps=0,input int unsigned max_live=0,
      input bit ready_pattern[$]='{},input dependency_t dependencies[$]='{},
      input int unsigned known_gets[$]='{},release_cycles[$]='{});
    typedef int unsigned links_t[$];
    links_t incoming[],outgoing[];
    bit [B-1:0] copied[];
    bit failed[],check_data[];
    int slots[bit[SW-1:0]];
    bit issued[],seen[],done,fault,recycle,any_ready;
    int head,oldest,selected,phase_idx;
    recycle=recycle_sources || allow_reuse;
    issue_order.delete(); completion_order.delete(); skipped.delete(); offered_items.delete();
    replies.delete(); returned.delete(); syndromes.delete(); status=1;
    if(flips.size() && flips.size()!=items.size()) return;
    if(release_cycles.size() && release_cycles.size()!=items.size()) return;
    foreach(release_cycles[k]) if($isunknown(release_cycles[k])) return;
    if(!budget || !items.size() || users.size()!=items.size()) return;
    foreach(ready_pattern[k]) any_ready|=ready_pattern[k];
    if(ready_pattern.size() && !any_ready) return;
    issued=new[items.size()]; seen=new[items.size()]; failed=new[items.size()];
    outgoing=new[items.size()]; incoming=new[items.size()]; copied=new[items.size()];
    foreach(items[i]) begin
      if(request_error(items[i]) || (!recycle && slots.exists(items[i].source))) return;
      slots[items[i].source]=i;
    end
    check_data=new[items.size()];
    foreach(known_gets[k]) begin
      if(known_gets[k]>=items.size() || items[known_gets[k]].opcode!=4) return;
      check_data[known_gets[k]]=1;
    end
    // Only forward dependencies are legal. Validate before offering A.
    foreach(dependencies[k]) begin
      dependency_t edge_spec;
      edge_spec=dependencies[k];
      if(edge_spec.child>=items.size() || edge_spec.parent>=edge_spec.child) return;
      incoming[edge_spec.child].push_back(k);
      outgoing[edge_spec.parent].push_back(k);
      if(edge_spec.bytes) begin
        if(items[edge_spec.parent].opcode!=4 || items[edge_spec.child].opcode==4 ||
           edge_spec.bytes>B || edge_spec.src_lane>B-edge_spec.bytes ||
           edge_spec.dst_lane>B-edge_spec.bytes) return;
        for(int j=0;j<edge_spec.bytes;j++) begin
          int lane;
          lane=edge_spec.dst_lane+j;
          if(!items[edge_spec.parent].mask[edge_spec.src_lane+j] ||
             !items[edge_spec.child].mask[lane] || copied[edge_spec.child][lane]) return;
          copied[edge_spec.child][lane]=1;
        end
      end
    end
    repeat(items.size()) begin
      replies.push_back('x); returned.push_back('x); syndromes.push_back('x);
    end
    slots.delete();
    status=0; head=0; oldest=0; selected=-1; phase_idx=0;
    fork begin
      fork
        begin
          @(negedge clk);
          for(int unsigned cycle=0;cycle<budget;cycle++) begin
            // Select once per offer. Never change A during backpressure.
            if(selected<0 && (!max_live || slots.num()<max_live)) begin
              while(head<items.size() && issued[head]) head++;
              while(oldest<items.size() && seen[oldest]) oldest++;
              for(int i=head;i<items.size();i++) begin
                bit blocked;
                if(issued[i]) continue;
                blocked=slots.exists(items[i].source) ||
                        (release_cycles.size()!=0 && cycle<release_cycles[i]);
                for(int m=0;m<incoming[i].size();m++)
                  if(!seen[dependencies[incoming[i][m]].parent]) blocked=1;
                // A bypass must respect unissued predecessors as well as
                // live ones. Compare byte masks within the bus word.
                if(!blocked && (bypass_busy || order_overlaps)) begin
                  for(int j=oldest;j<i;j++) begin
                    if(!seen[j] && conflicts(items[j],items[i])) begin
                      blocked=1; break;
                    end
                  end
                end
                if(!blocked) begin
                  selected=i; a=items[i];
                  // Merge only successful reads before computing integrity.
                  for(int m=0;m<incoming[i].size();m++) begin
                    dependency_t dep;
                    dep=dependencies[incoming[i][m]];
                    for(int j=0;j<dep.bytes;j++)
                      a.data[8*(dep.dst_lane+j)+:8]=replies[dep.parent].data[8*(dep.src_lane+j)+:8];
                  end
                  a_user=request_map.encode(a,users[i]) ^ (flips.size()?flips[i]:'0);
                  break;
                end
                if(!bypass_busy) break;
              end
            end
            a_valid=selected>=0;
            d_ready=ready_pattern.size()?ready_pattern[phase_idx]:1;
            @(posedge clk);
            if(rst_n!==1) break;
            // Register A first so a zero-latency D can retire it immediately.
            if(a_valid && a_ready===1) begin
              offered_items.push_back(a);
              slots[a.source]=selected;
              issued[selected]=1; issue_order.push_back(selected); selected=-1;
            end
            if(d_ready && d_valid===1) begin
              int i;
              links_t retire;
              if($isunknown(d.source) || !slots.exists(d.source)) begin fault=1; break; end
              i=slots[d.source]; slots.delete(d.source);
              seen[i]=1; completion_order.push_back(i);
              replies[i]=d; returned[i]=d_user;
              syndromes[i]=response_map.syndrome(d,d_user);
              if(syndromes[i]!==0 || d.denied!==0 || d.corrupt!==0 ||
                 d.opcode!==(items[i].opcode==4?3'd1:3'd0) || d.size!==items[i].size) begin
                failed[i]=1; status=2;
              end
              if(check_data[i]) for(int lane=0;lane<B;lane++) begin
                if(items[i].mask[lane] && $isunknown(d.data[8*lane+:8])) begin
                  failed[i]=1; status=2;
                end
              end
              // Propagate failed prerequisites at the D handshake, even
              // if no more A scheduling cycles remain in the budget.
              retire.push_back(i);
              while(retire.size()) begin
                int unsigned parent;
                parent=retire.pop_front();
                for(int m=0;m<outgoing[parent].size();m++) begin
                  dependency_t dep;
                  bit cancel;
                  dep=dependencies[outgoing[parent][m]];
                  if(seen[dep.child]) continue;
                  cancel=failed[parent] && (dep.require_ok || dep.bytes!=0);
                  for(int j=0;j<dep.bytes;j++)
                    if($isunknown(replies[parent].data[8*(dep.src_lane+j)+:8])) cancel=1;
                  if(cancel) begin
                    issued[dep.child]=1; seen[dep.child]=1; failed[dep.child]=1;
                    skipped.push_back(dep.child); status=2;
                    retire.push_back(dep.child);
                  end
                end
              end
            end
            if(ready_pattern.size()) phase_idx=(phase_idx+1)%ready_pattern.size();
            @(negedge clk);
            if(completion_order.size()+skipped.size()==items.size()) begin done=1; break; end
          end
          if(fault) @(negedge clk);
        end
        wait(rst_n!==1);
      join_any
      disable fork;
    end join
    if(fault) status=5; else if(!done) status=rst_n===1?3:4;
    a_valid=0; d_ready=0;
  endtask

  typedef types_t::captured_t captured_t;
  typedef types_t::reply_t reply_t;
  mailbox #(captured_t) captured=new();
  mailbox #(reply_t) pending=new();
  bit stall_a,deny_bad_integrity=1,target_running;
  int unsigned capacity=16;
  bit a_ready_pattern[$];
  longint unsigned next_ticket=1,discarded_replies=0;
  function automatic bit request_error(request_t item);
    logic [B-1:0] lanes;
    int bytes;
    if($isunknown({item.address,item.size,item.mask,item.source,item.opcode})) return 1;
    bytes=1<<item.size; lanes=0;
    if(bytes>B || item.size>AW || item.address%bytes || !(item.opcode inside {0,1,4})) return 1;
    for(int j=0;j<bytes;j++) lanes[item.address%B+j]=1;
    return (item.mask & ~lanes)!=0 || (item.opcode!=1 && item.mask!=lanes);
  endfunction
  // Optional byte-addressed policy for the mapped target.
  typedef bit [AW-1:0] sparse_addr_t;
  typedef struct {
    sparse_addr_t low,high;
    bit readable,writable;
    int unsigned latency;
    bit external_reply;
  } sparse_region_t;
  sparse_region_t sparse_regions[$];
  logic [7:0] sparse_bytes[sparse_addr_t];
  bit sparse_poison[sparse_addr_t];
  bit sparse_mode=0,sparse_track_corrupt=0,sparse_clear_on_reset=0;
  logic [7:0] sparse_fill='0;
  bit [UW-1:0] sparse_echo_mask='0,sparse_user='0,sparse_flip='0;
  longint unsigned sparse_reads=0,sparse_writes=0,sparse_denials=0,sparse_corrupt_reads=0;

  typedef struct packed {
    sparse_addr_t low,high;
    int opcode,size;
    bit [SW-1:0] source,source_mask;
    bit deny,corrupt_get;
    int unsigned min_latency;
    bit [UW-1:0] flip,request_user_mask,request_user_value,reply_user_mask,reply_user_value;
    longint unsigned skip,limit,hits;
  } sparse_rule_t;
  sparse_rule_t sparse_rules[$];

  function automatic void add_sparse_rule(input sparse_addr_t low,high,input int opcode,
      input bit [SW-1:0] source,source_mask,input bit deny=0,corrupt_get=0,
      input int unsigned min_latency=0,input bit [UW-1:0] flip='0,
      input longint unsigned skip=0,limit=0,input int size=-1,
      input logic [UW-1:0] request_user_mask='0,request_user_value='0,
      input logic [UW-1:0] reply_user_mask='0,reply_user_value='0);
    sparse_rule_t rule;
    if(target_running || low>high ||
       $isunknown({opcode,min_latency,skip,limit,size,request_user_mask,request_user_value,
                   reply_user_mask,reply_user_value}) ||
       !(opcode inside {-1,0,1,4}) || (corrupt_get && opcode!=4) || size< -1 || size>$clog2(B) ||
       !(deny || corrupt_get || min_latency || |flip || |reply_user_mask))
      $fatal(1,"Invalid or late TL-UL sparse rule");
    rule='{low,high,opcode,size,source,source_mask,deny,corrupt_get,min_latency,flip,
           request_user_mask,(request_user_value & request_user_mask),reply_user_mask,reply_user_value,
           skip,limit,0};
    sparse_rules.push_back(rule);
  endfunction

  function automatic void apply_sparse_rule(input request_t req,ref reply_t r,
      input logic [UW-1:0] request_user='0);
    sparse_addr_t base;
    base=req.address-req.address%B;
    foreach(sparse_rules[i]) begin
      bit hit;
      hit=0;
      if((sparse_rules[i].opcode>=0 && sparse_rules[i].opcode!=req.opcode) ||
         (sparse_rules[i].size>=0 && sparse_rules[i].size!=req.size) ||
         ((request_user & sparse_rules[i].request_user_mask)!==sparse_rules[i].request_user_value) ||
         (((req.source^sparse_rules[i].source)&sparse_rules[i].source_mask)!==0) ||
         (sparse_rules[i].limit && sparse_rules[i].hits>=sparse_rules[i].limit)) continue;
      for(int k=0;k<B;k++) if(req.mask[k]) begin
        sparse_addr_t addr;
        addr=base+k;
        if(addr>=sparse_rules[i].low && addr<=sparse_rules[i].high) begin
          hit=1; break;
        end
      end
      if(!hit) continue;
      if(sparse_rules[i].skip) begin sparse_rules[i].skip--; continue; end
      sparse_rules[i].hits++;
      if(r.latency<sparse_rules[i].min_latency) r.latency=sparse_rules[i].min_latency;
      r.denied=sparse_rules[i].deny;
      r.corrupt=sparse_rules[i].corrupt_get;
      r.flip^=sparse_rules[i].flip;
      for(int k=0;k<UW;k++) if(sparse_rules[i].reply_user_mask[k])
        r.user[k]=sparse_rules[i].reply_user_value[k];
      return;
    end
  endfunction

  function automatic void add_sparse_region(input sparse_addr_t low,high,
      input bit readable,writable,input int unsigned latency=0,input bit external_reply=0);
    sparse_region_t region;
    if(target_running || low>high) $fatal(1,"Invalid or late TL-UL region");
    foreach(sparse_regions[i])
      if(low<=sparse_regions[i].high && high>=sparse_regions[i].low)
        $fatal(1,"Overlapping TL-UL regions");
    region='{low,high,readable,writable,latency,external_reply};
    sparse_regions.push_back(region);
  endfunction

  function automatic void add_external_region(input sparse_addr_t low,high,
      input bit readable=1,writable=1,input int unsigned latency=0);
    add_sparse_region(low,high,readable,writable,latency,1);
  endfunction

  function automatic int find_sparse_region(input request_t req);
    sparse_addr_t last_byte;
    last_byte=req.address+((1<<req.size)-1);
    foreach(sparse_regions[i])
      if(req.address>=sparse_regions[i].low && last_byte<=sparse_regions[i].high) return i;
    return -1;
  endfunction

  function automatic bit region_permits(input int index,input bit is_get);
    return is_get?sparse_regions[index].readable:sparse_regions[index].writable;
  endfunction

  function automatic int external_region(input captured_t q);
    bit is_get;
    int index;
    is_get=q.request.opcode==4;
    if(q.malformed || (deny_bad_integrity && q.syndrome!==0) ||
       $isunknown(q.request.corrupt) || (is_get && q.request.corrupt) ||
       (!is_get && !selected_bytes_known(q.request.data,q.request.mask))) return -1;
    index=find_sparse_region(q.request);
    if(index<0) return -1;
    if(!sparse_regions[index].external_reply || !region_permits(index,is_get)) return -1;
    return index;
  endfunction

  function automatic reply_t sparse_response(input captured_t q);
    reply_t r;
    sparse_addr_t base,addr;
    int index;
    bit is_get,allowed;
    r='0; r.ticket=q.ticket;
    r.user=(q.user & sparse_echo_mask) | (sparse_user & ~sparse_echo_mask);
    r.flip=sparse_flip;
    is_get=q.request.opcode==4;
    r.denied=q.malformed || (deny_bad_integrity && q.syndrome!==0) ||
             $isunknown(q.request.corrupt) ||
             (q.request.corrupt && (is_get || !sparse_track_corrupt));
    if(!r.denied) begin
      index=find_sparse_region(q.request);
      allowed=!sparse_regions.size();
      if(index>=0) begin
        allowed=!sparse_regions[index].external_reply && region_permits(index,is_get);
        r.latency=sparse_regions[index].latency;
      end
      r.denied=!allowed || (!is_get && !selected_bytes_known(q.request.data,q.request.mask));
    end
    if(!r.denied && sparse_rules.size()) apply_sparse_rule(q.request,r,q.user);
    if(r.denied) begin sparse_denials++; return r; end
    // Mutate only after validating the entire nominal transfer.
    base=q.request.address-q.request.address%B;
    for(int k=0;k<B;k++) if(q.request.mask[k]) begin
      addr=base+k;
      if(is_get) begin
        r.data[8*k+:8]=sparse_bytes.exists(addr)?sparse_bytes[addr]:sparse_fill;
        if(sparse_poison.exists(addr) && sparse_poison[addr]) r.corrupt=1;
      end else begin
        sparse_bytes[addr]=q.request.data[8*k+:8];
        if(q.request.corrupt) sparse_poison[addr]=1;
        else sparse_poison.delete(addr);
      end
    end
    if(is_get) begin
      sparse_reads++;
      if(r.corrupt) sparse_corrupt_reads++;
    end else sparse_writes++;
    return r;
  endfunction

  task automatic target_epoch();
    typedef longint unsigned tag_t;
    typedef tag_t source_queue_t[$];
    captured_t outstanding[tag_t],q;
    source_queue_t sources[bit[SW-1:0]];
    tag_t current,schedule[$],t;
    reply_t replies[tag_t],r;
    int unsigned external_latency[tag_t],phase_idx;
    bit pattern[$],any_ready;
    bit local_store,source_was_live;
    local_store=sparse_mode;
    pattern=a_ready_pattern;
    foreach(pattern[i]) any_ready|=pattern[i];
    if(pattern.size() && !any_ready) $fatal(1,"No accepting phase in A ready pattern");
    phase_idx=0;
    forever begin
      @(negedge clk);
      a_ready=!stall_a && outstanding.num()<capacity &&
              (!pattern.size() || pattern[phase_idx]);
      if(pattern.size()) phase_idx=(phase_idx+1)%pattern.size();
      while(pending.try_get(r)) begin
        t=r.ticket;
        if(!external_latency.exists(t) || replies.exists(t)) begin discarded_replies++; continue; end
        if(r.latency<external_latency[t]) r.latency=external_latency[t];
        replies[t]=r; schedule.push_back(t);
      end
      for(int j=0;j<schedule.size();j++) begin
        t=schedule[j];
        if(replies[t].latency) begin replies[t].latency--; continue; end
        if(d_valid) continue;
        q=outstanding[t];
        if(!$isunknown(q.request.source) && sources[q.request.source][0]!=t) continue;
        current=t; r=replies[t]; schedule.delete(j); j--;
        d.source=q.request.source; d.size=q.request.size;
        d.opcode=q.request.opcode==4?1:0;
        d.denied=r.denied || q.malformed || (!local_store && deny_bad_integrity && q.syndrome!==0);
        d.corrupt=d.opcode==1 && (d.denied || r.corrupt);
        d.data=d.opcode==1?r.data:'0;
        d_user=response_map.encode(d,r.user)^r.flip;
        d_valid=1;
      end
      @(posedge clk);
      // The old source is live on its D handshake edge.
      source_was_live=!$isunknown(a.source) && sources.exists(a.source);
      if(d_valid && d_ready===1) begin
        if(!$isunknown(d.source) && sources.exists(d.source)) begin
          void'(sources[d.source].pop_front());
          if(!sources[d.source].size()) sources.delete(d.source);
        end
        outstanding.delete(current); replies.delete(current); external_latency.delete(current);
        d_valid<=0;
      end
      if(a_valid===1 && a_ready) begin
        q.ticket=next_ticket++; q.request=a; q.user=a_user;
        q.syndrome=request_map.syndrome(a,a_user);
        q.malformed=request_error(a) || source_was_live;
        if(!$isunknown(a.source)) begin
          if(!sources.exists(a.source)) sources[a.source]={};
          sources[a.source].push_back(q.ticket);
        end
        outstanding[q.ticket]=q;
        if(local_store) begin
          int index;
          index=external_region(q);
          if(index>=0) begin
            external_latency[q.ticket]=sparse_regions[index].latency;
            captured.put(q);
          end else begin
            replies[q.ticket]=sparse_response(q);
            schedule.push_back(q.ticket);
          end
        end else begin
          external_latency[q.ticket]=0;
          captured.put(q);
        end
      end
    end
  endtask
  task automatic target();
    captured_t q; reply_t r;
    if(target_running) $fatal(1,"Target already started");
    target_running=1;
    forever begin
      a_ready=0; d_valid=0; d='0; d_user='0;
      if(sparse_mode && sparse_clear_on_reset && rst_n!==1) begin
        sparse_bytes.delete(); sparse_poison.delete();
      end
      wait(rst_n===1);
      fork begin
        fork
          target_epoch();
          wait(rst_n!==1);
        join_any
        disable fork;
      end join
      while(captured.try_get(q)) begin end
      while(pending.try_get(r)) discarded_replies++;
    end
  endtask

  // Opt-in checks use the actual instance widths.
  bit strict_pins=0;
  function automatic bit selected_bytes_known(input logic [DW-1:0] value,
                                               input logic [DW/8-1:0] lanes);
    for(int k=0;k<DW/8;k++)
      if(lanes[k] && $isunknown(value[k*8+:8])) return 0;
    return 1;
  endfunction
  function automatic bit mask_in_range(input request_t req);
    logic [B-1:0] span;
    int unsigned first;
    first=int'(req.address%B);
    span='0;
    for(int k=0;k<B;k++)
      span[k]=(k>=first && k<first+(1<<req.size));
    return (req.size<=$clog2(B)) && (first%(1<<req.size)==0) &&
      ((req.opcode==1) ? !(|(req.mask & ~span)) : req.mask==span);
  endfunction
  a_wide_control: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1) |-> (!$isunknown({a_valid,a_ready,d_valid,d_ready})));
  c_wide_control: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1));
  a_wide_request: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid) |-> (!$isunknown({a.opcode,a.size,a.source,a.address,a.mask,a.corrupt,a_user}) &&
      (a.opcode inside {0,1,4}) && mask_in_range(a) &&
      (a.opcode==4 ? !a.corrupt : selected_bytes_known(a.data,a.mask))));
  c_wide_request: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (a_valid));
  a_wide_reply: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid) |-> (!$isunknown({d.opcode,d.size,d.source,d.denied,d.corrupt,d_user}) &&
      d.size<=$clog2(B) && (d.opcode inside {0,1}) &&
      (d.opcode==0 ? !d.corrupt : (!d.denied || d.corrupt))));
  c_wide_reply: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (d_valid));
endinterface

// Merge hosts onto one target while keeping their source ID spaces distinct.
module tlul_host_socket #(
  parameter int N=2, AW=32, DW=64, SW=8, UW=64,
  parameter bit REMAP_INTEGRITY=0
)(
  input logic clk, rst_n,
  tlul_mapped_if hosts[N],
  tlul_mapped_if target,
  output logic [N-1:0] bad_host_source,
  output logic bad_target_source
);
  timeunit 1ns; timeprecision 1ps;
  localparam int HOST_SW=SW-$clog2(N);
  localparam logic [SW-1:0] HOST_MASK={SW{1'b1}} >> $clog2(N);
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) geometry_t;
  typedef geometry_t::request_t request_t;
  typedef geometry_t::response_t response_t;

  wire [N-1:0] offered, eligible, accept_reply, reply_match;
  wire request_ready=target.a_ready, reply_valid=target.d_valid;
  wire request_t requests[N];
  wire [UW-1:0] users[N];
  wire response_t tagged_reply=target.d;
  wire [UW-1:0] tagged_user=target.d_user;
  wire [SW-1:0] reply_tag=tagged_reply.source >> HOST_SW;
  response_t reply, reply_delta;
  request_t outgoing, original, request_delta;
  logic [UW-1:0] outgoing_user;
  int unsigned cursor, held_host;
  int selected;
  bit holding;

  initial begin
    if (N<1 || HOST_SW<1 || target.AW!=AW || target.DW!=DW ||
        target.SW!=SW || target.UW!=UW)
      $fatal(1,"Invalid TL-UL host socket geometry");
  end

  for (genvar port=0; port<N; port++) begin : gen_host
    initial begin
      if (hosts[port].AW!=AW || hosts[port].DW!=DW ||
          hosts[port].SW!=SW || hosts[port].UW!=UW)
        $fatal(1,"Invalid TL-UL host socket port geometry");
    end
    assign requests[port]=hosts[port].a;
    assign users[port]=hosts[port].a_user;
    assign offered[port]=hosts[port].a_valid===1'b1;
    assign accept_reply[port]=hosts[port].d_ready;
    assign bad_host_source[port]=rst_n===1'b1 && offered[port] &&
      ($isunknown(requests[port].source) || (requests[port].source & ~HOST_MASK)!=0);
    assign eligible[port]=offered[port] && !bad_host_source[port];
    assign reply_match[port]=reply_tag===SW'(port);

    assign hosts[port].a_ready=(selected==port) && request_ready;
    assign hosts[port].d_valid=rst_n===1'b1 && reply_valid && reply_match[port];
    assign hosts[port].d=reply_match[port]?reply:'0;
    if (REMAP_INTEGRITY) begin : gen_reply_integrity
      // Adjust only check bits affected by the source ID rewrite.
      assign hosts[port].d_user=reply_match[port]?
        tagged_user ^ hosts[port].response_map.encode(reply_delta,'0) ^
                      hosts[port].response_map.encode('0,'0) : '0;
    end else begin : gen_reply_passthrough
      assign hosts[port].d_user=reply_match[port]?tagged_user:'0;
    end
  end

  always_comb begin
    selected=-1;
    if (rst_n===1'b1) begin
      if (holding) begin
        if (eligible[held_host]) selected=int'(held_host);
      end else begin
        for (int step=0; step<N; step++) begin
          int unsigned candidate;
          candidate=(cursor+step)%N;
          if (selected<0 && eligible[candidate]) selected=int'(candidate);
        end
      end
    end

    original='0;
    outgoing_user='0;
    if (selected>=0) begin
      original=requests[selected];
      outgoing_user=users[selected];
    end
    outgoing=original;
    if (selected>=0) outgoing.source=original.source | (SW'(selected) << HOST_SW);

    request_delta='0;
    request_delta.source=outgoing.source ^ original.source;
    reply=tagged_reply;
    reply.source=tagged_reply.source & HOST_MASK;
    reply_delta='0;
    reply_delta.source=tagged_reply.source ^ reply.source;
    bad_target_source=rst_n===1'b1 && reply_valid===1'b1 && reply_match=='0;
  end

  // The mapped link initializes A valid and D ready for standalone use.
  always @* begin
    target.a_valid=selected>=0;
    target.a=outgoing;
    target.a_user=outgoing_user;
    if (REMAP_INTEGRITY)
      target.a_user=outgoing_user ^ target.request_map.encode(request_delta,'0) ^
                                    target.request_map.encode('0,'0);
    target.d_ready=rst_n===1'b1 && |(reply_match & accept_reply);
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cursor<=0;
      held_host<=0;
      holding<=0;
    end else if (selected>=0) begin
      if (request_ready===1'b1) begin
        cursor<=(selected+1)%N;
        holding<=0;
      end else begin
        held_host<=selected;
        holding<=1;
      end
    end
  end
endmodule

// Decode a host request by address and arbitrate independent device replies.
module tlul_device_socket #(
  parameter int N=2, AW=32, DW=64, SW=8, UW=64, MAX_LIVE=16,
  parameter logic [AW-1:0] LOW[N]='{default:'0},
  parameter logic [AW-1:0] HIGH[N]='{default:'1},
  parameter bit [N-1:0] TRANSLATE_ADDRESS='0,
  parameter logic [AW-1:0] TARGET_BASE[N]='{default:'0},
  parameter bit CHECK_ADDRESS_SPAN=0
)(
  input logic clk, rst_n,
  tlul_mapped_if host,
  tlul_mapped_if targets[N],
  output logic decode_error,
  output logic [N-1:0] bad_target_response
);
  timeunit 1ns; timeprecision 1ps;
  localparam int LOCAL_REPLY=N;
  localparam int BYTES=DW/8, EXT_AW=AW+1;
  localparam int SPAN_BITS=EXT_AW<9?9:EXT_AW;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) geometry_t;
  typedef geometry_t::request_t request_t;
  typedef geometry_t::response_t response_t;
  wire request_t offered=host.a;
  wire [UW-1:0] offered_user=host.a_user;
  wire response_t device_reply[N];
  wire [UW-1:0] device_user[N];
  wire [N-1:0] device_ready, device_valid;

  logic [MAX_LIVE-1:0] live;
  logic [SW-1:0] source[MAX_LIVE];
  int unsigned route[MAX_LIVE];
  logic [2:0] local_size[MAX_LIVE];
  bit local_get[MAX_LIVE];
  int free_slot, destination, reply_slot[N+1], selected_reply;
  int unsigned reply_cursor, local_cursor, buffered_slot;
  bit request_enabled, a_fire, d_fire, can_buffer, early_reply[N];
  bit buffer_valid;
  response_t buffered_reply, local_reply;
  logic [UW-1:0] buffered_user;

  initial begin
    if (N<1 || MAX_LIVE<1 || host.AW!=AW || host.DW!=DW ||
        host.SW!=SW || host.UW!=UW)
      $fatal(1,"Invalid TL-UL device socket geometry");
  end
  for (genvar port=0; port<N; port++) begin : gen_device
    localparam logic [EXT_AW-1:0] TARGET_LIMIT=
      {1'b0,TARGET_BASE[port]}+({1'b0,HIGH[port]}-{1'b0,LOW[port]});
    request_t translated,address_delta;
    initial begin
      if ($isunknown({LOW[port],HIGH[port]}) || LOW[port]>HIGH[port] ||
          targets[port].AW!=AW || targets[port].DW!=DW ||
          targets[port].SW!=SW || targets[port].UW!=UW)
        $fatal(1,"Invalid TL-UL device socket port");
      if (TRANSLATE_ADDRESS[port] &&
          ($isunknown(TARGET_BASE[port]) || TARGET_LIMIT[AW] ||
           (TARGET_BASE[port]&(BYTES-1))!=(LOW[port]&(BYTES-1))))
        $fatal(1,"TL-UL translated window overflows or changes byte lanes");
    end
    assign device_ready[port]=targets[port].a_ready;
    assign device_valid[port]=targets[port].d_valid;
    assign device_reply[port]=targets[port].d;
    assign device_user[port]=targets[port].d_user;
    // Mapped interfaces initialize these controls for standalone use.
    always @* begin
      targets[port].a_valid=request_enabled && destination==port;
      translated=offered;
      address_delta='0;
      if(TRANSLATE_ADDRESS[port] && destination==port) begin
        translated.address=TARGET_BASE[port]+(offered.address-LOW[port]);
        address_delta.address=translated.address^offered.address;
      end
      targets[port].a=translated;
      targets[port].a_user=offered_user;
      if(TRANSLATE_ADDRESS[port] && destination==port)
        targets[port].a_user=offered_user ^ targets[port].request_map.encode(address_delta,'0) ^
                                           targets[port].request_map.encode('0,'0);
      targets[port].d_ready=selected_reply==port;
    end
    assign bad_target_response[port]=rst_n===1'b1 && device_valid[port]===1'b1 &&
      (reply_slot[port]<0 || (early_reply[port] && selected_reply==port && !a_fire));
  end

  always_comb begin
    int matches;
    bit source_busy;
    logic [SPAN_BITS-1:0] last_byte;
    last_byte=SPAN_BITS'(offered.address)+(SPAN_BITS'(1)<<offered.size)-1'b1;
    matches=0;
    destination=LOCAL_REPLY;
    for (int port=0; port<N; port++) begin
      if ((offered.address>=LOW[port] && offered.address<=HIGH[port])===1'b1) begin
        matches++;
        destination=port;
      end
    end
    if (matches!=1 || $isunknown(offered.address)) destination=LOCAL_REPLY;
    else if(CHECK_ADDRESS_SPAN || TRANSLATE_ADDRESS[destination]) begin
      if($isunknown(offered.size) || offered.size>$clog2(BYTES) || (last_byte>>AW)!=0 ||
         last_byte[AW-1:0]>HIGH[destination]) destination=LOCAL_REPLY;
    end

    free_slot=-1;
    source_busy=0;
    for (int slot=0; slot<MAX_LIVE; slot++) begin
      if (!live[slot] && free_slot<0) free_slot=slot;
      if (live[slot] && source[slot]===offered.source) source_busy=1;
    end
    request_enabled=rst_n===1'b1 && host.a_valid===1'b1 && free_slot>=0 &&
                    !source_busy && !$isunknown(offered.source);
    decode_error=rst_n===1'b1 && host.a_valid===1'b1 && destination==LOCAL_REPLY;
  end
  assign host.a_ready=request_enabled &&
    ((destination==LOCAL_REPLY) || (device_ready[destination]===1'b1));
  assign a_fire=host.a_ready;

  assign host.d_valid=rst_n===1'b1 && buffer_valid;
  assign host.d=buffered_reply;
  assign host.d_user=buffered_user;
  assign d_fire=host.d_valid && host.d_ready===1'b1;
  assign can_buffer=!buffer_valid || d_fire;

  always_comb begin
    for (int port=0; port<=N; port++) reply_slot[port]=-1;
    for (int slot=0; slot<MAX_LIVE; slot++) begin
      if (!live[slot] || (buffer_valid && buffered_slot==slot)) continue;
      if (route[slot]!=LOCAL_REPLY && device_valid[route[slot]]===1'b1 &&
          device_reply[route[slot]].source===source[slot])
        reply_slot[route[slot]]=slot;
    end

    for (int step=0; step<MAX_LIVE; step++) begin
      int unsigned slot;
      slot=(local_cursor+step)%MAX_LIVE;
      if (reply_slot[LOCAL_REPLY]<0 && live[slot] && route[slot]==LOCAL_REPLY &&
          (!buffer_valid || buffered_slot!=slot)) reply_slot[LOCAL_REPLY]=int'(slot);
    end

    for (int port=0; port<N; port++) begin
      // A device may offer its reply in the same cycle as its A handshake.
      early_reply[port]=reply_slot[port]<0 && request_enabled && destination==port &&
                        device_valid[port]===1'b1 &&
                        device_reply[port].source===offered.source;
      if (early_reply[port]) reply_slot[port]=free_slot;
    end

    selected_reply=-1;
    if (rst_n===1'b1 && can_buffer) begin
      for (int step=0; step<=N; step++) begin
        int unsigned port;
        port=(reply_cursor+step)%(N+1);
        if (selected_reply<0 && reply_slot[port]>=0) selected_reply=int'(port);
      end
    end

    local_reply='0;
    if (selected_reply==LOCAL_REPLY) begin
      int slot;
      slot=reply_slot[LOCAL_REPLY];
      local_reply.source=source[slot];
      local_reply.size=local_size[slot];
      local_reply.opcode=local_get[slot]?3'd1:3'd0;
      local_reply.denied=1;
      local_reply.corrupt=local_get[slot];
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      live<='0;
      buffer_valid<=0;
      buffered_slot<=0;
      buffered_reply<='0;
      buffered_user<='0;
      reply_cursor<=0;
      local_cursor<=0;
    end else begin
      if (a_fire) begin
        live[free_slot]<=1;
        source[free_slot]<=offered.source;
        route[free_slot]<=destination;
        local_size[free_slot]<=offered.size;
        local_get[free_slot]<=offered.opcode===3'd4;
      end
      if (d_fire) begin
        live[buffered_slot]<=0;
        buffer_valid<=0;
      end
      if (selected_reply==LOCAL_REPLY) begin
        buffered_reply<=local_reply;
        buffered_user<=host.response_map.encode(local_reply,'0);
        buffered_slot<=reply_slot[LOCAL_REPLY];
        buffer_valid<=1;
        reply_cursor<=0;
        local_cursor<=(reply_slot[LOCAL_REPLY]+1)%MAX_LIVE;
      end else if (selected_reply>=0) begin
        // A device must accept the request before or with its D transfer.
        if (!early_reply[selected_reply] || a_fire) begin
          buffered_reply<=device_reply[selected_reply];
          buffered_user<=device_user[selected_reply];
          buffered_slot<=reply_slot[selected_reply];
          buffer_valid<=1;
        end
        reply_cursor<=selected_reply+1;
      end
    end
  end
endmodule

// Single-channel FIFO used independently in the A and D directions.
module tlul_cdc_fifo #(
  parameter int WIDTH=1, DEPTH=4, SYNC_STAGES=2
)(
  input logic write_clk,write_rst_n,write_valid,
  input logic [WIDTH-1:0] write_payload,
  output wire write_ready,
  input logic read_clk,read_rst_n,read_ready,
  output wire read_valid,
  output wire [WIDTH-1:0] read_payload
);
  timeunit 1ns; timeprecision 1ps;
  localparam int INDEX_BITS=DEPTH>=2?$clog2(DEPTH):1;
  localparam int STAGES=SYNC_STAGES>=2?SYNC_STAGES:2;
  typedef logic [INDEX_BITS:0] pointer_t;
  // A full FIFO has the same index and the opposite wrap phase.
  localparam pointer_t FULL_MASK={2'b11,{(INDEX_BITS-1){1'b0}}};
  logic [WIDTH-1:0] storage[DEPTH];
  pointer_t write_ptr,read_ptr,write_gray,read_gray;
  (* ASYNC_REG = "TRUE" *) pointer_t write_seen[STAGES],read_seen[STAGES];

  initial if (WIDTH<1 || DEPTH<2 || (DEPTH & (DEPTH-1)) || SYNC_STAGES<2)
    $fatal(1,"Invalid TL-UL FIFO geometry");

  function automatic pointer_t gray(input pointer_t value);
    return value ^ (value >> 1);
  endfunction

  assign write_ready=write_rst_n && write_gray!=(read_seen[STAGES-1] ^ FULL_MASK);
  assign read_valid=read_rst_n && read_gray!=write_seen[STAGES-1];
  assign read_payload=read_valid?storage[read_ptr[INDEX_BITS-1:0]]:'0;

  always_ff @(posedge write_clk or negedge write_rst_n) begin
    if (!write_rst_n) begin
      write_ptr<='0;
      write_gray<='0;
      foreach (read_seen[i]) read_seen[i]<='0;
    end else begin
      read_seen[0]<=read_gray;
      for (int stage=1;stage<STAGES;stage++) read_seen[stage]<=read_seen[stage-1];
      if (write_valid===1'b1 && write_ready===1'b1) begin
        storage[write_ptr[INDEX_BITS-1:0]]<=write_payload;
        write_ptr<=write_ptr+1'b1;
        write_gray<=gray(write_ptr+1'b1);
      end
    end
  end

  always_ff @(posedge read_clk or negedge read_rst_n) begin
    if (!read_rst_n) begin
      read_ptr<='0;
      read_gray<='0;
      foreach (write_seen[i]) write_seen[i]<='0;
    end else begin
      write_seen[0]<=write_gray;
      for (int stage=1;stage<STAGES;stage++) write_seen[stage]<=write_seen[stage-1];
      if (read_valid===1'b1 && read_ready===1'b1) begin
        read_ptr<=read_ptr+1'b1;
        read_gray<=gray(read_ptr+1'b1);
      end
    end
  end
endmodule

module tlul_async_link #(
  parameter int AW=32,DW=64,SW=8,UW=64,A_DEPTH=4,D_DEPTH=4,SYNC_STAGES=2
)(
  tlul_mapped_if host,
  tlul_mapped_if target,
  output wire host_link_rst_n,target_link_rst_n
);
  timeunit 1ns; timeprecision 1ps;
  typedef tlul_bus_types_pkg::geometry #(AW,DW,SW,UW) geometry_t;
  typedef geometry_t::request_t request_t;
  typedef geometry_t::response_t response_t;
  localparam int STAGES=SYNC_STAGES>=2?SYNC_STAGES:2;
  wire reset_n=host.rst_n && target.rst_n;
  (* ASYNC_REG = "TRUE" *) logic [STAGES-1:0] host_release='0,target_release='0;
  wire a_valid,d_ready;
  wire [$bits(request_t)+UW-1:0] a_payload;
  wire [$bits(response_t)+UW-1:0] d_payload;

  initial begin
    if (host.AW!=AW || host.DW!=DW || host.SW!=SW || host.UW!=UW ||
        target.AW!=AW || target.DW!=DW || target.SW!=SW || target.UW!=UW)
      $fatal(1,"TL-UL asynchronous link port widths disagree");
  end

  always @(posedge host.clk or negedge reset_n) begin
    if (!reset_n) host_release<='0;
    else host_release<={host_release[STAGES-2:0],1'b1};
  end
  always @(posedge target.clk or negedge reset_n) begin
    if (!reset_n) target_release<='0;
    else target_release<={target_release[STAGES-2:0],1'b1};
  end
  assign host_link_rst_n=reset_n && host_release[STAGES-1];
  assign target_link_rst_n=reset_n && target_release[STAGES-1];

  tlul_cdc_fifo #(.WIDTH($bits(request_t)+UW),.DEPTH(A_DEPTH),.SYNC_STAGES(SYNC_STAGES)) a_fifo (
    .write_clk(host.clk),.write_rst_n(host_link_rst_n),.write_valid(host.a_valid),
    .write_payload({host.a,host.a_user}),.write_ready(host.a_ready),
    .read_clk(target.clk),.read_rst_n(target_link_rst_n),.read_ready(target.a_ready),
    .read_valid(a_valid),.read_payload(a_payload)
  );
  tlul_cdc_fifo #(.WIDTH($bits(response_t)+UW),.DEPTH(D_DEPTH),.SYNC_STAGES(SYNC_STAGES)) d_fifo (
    .write_clk(target.clk),.write_rst_n(target_link_rst_n),.write_valid(target.d_valid),
    .write_payload({target.d,target.d_user}),.write_ready(d_ready),
    .read_clk(host.clk),.read_rst_n(host_link_rst_n),.read_ready(host.d_ready),
    .read_valid(host.d_valid),.read_payload(d_payload)
  );

  assign {host.d,host.d_user}=d_payload;
  // The mapped interface initializes A valid and D ready for standalone use.
  always @* begin
    {target.a,target.a_user}=a_payload;
    target.a_valid=a_valid;
    target.d_ready=d_ready;
  end
endmodule
