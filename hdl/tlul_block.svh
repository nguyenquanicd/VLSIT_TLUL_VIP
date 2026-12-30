// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input int unsigned addr, opcode, size, source,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  int b,m;
  if(words.size()!=1 || source>15 || size>2 || !(opcode inside {0,1,4})) begin status=1; return; end
  b=1<<size; m=((1<<b)-1)<<(addr%4);
  if(addr%b || (opcode==1 && (masks.size()!=1 || (masks[0]&~m)!=0))) begin status=1; return; end
  a_opcode=opcode; a_address=addr; a_size=size; a_source=source;
  a_mask=opcode==1?masks[0]:m; a_data=opcode==4?0:words[0]; a_valid=1;
  do sample_edge(); while(a_ready!==1);
  tick(); a_valid=0; d_ready=1;
  do sample_edge(); while(d_valid!==1);
  responses.push_back({d_denied,d_corrupt,d_opcode});
  if(d_denied!==0 || d_corrupt!==0 || d_source!==source[3:0] ||
     d_size!==size[2:0] || d_opcode!==(opcode==4?3'd1:3'd0)) status=2;
  if(opcode==4) words[0]=d_data;
  tick(); d_ready=0;
  end
endtask


task automatic issue_window(input bit write_en,input logic [31:0] addresses[$],
  input logic [31:0] user_bits[$],inout logic [31:0] values[$],
  output logic [31:0] reply_user[$],output bit [15:0] errors);
  bit [15:0] seen;
  int n;
  n=addresses.size(); seen=0; errors=0; reply_user.delete();
  if(!n || n>16 || (write_en && values.size()!=n) ||
     (user_bits.size() && user_bits.size()!=n)) $fatal(1,"TL window size");
  if(!write_en) values.delete();
  foreach(addresses[i]) begin
    if(addresses[i][1:0]) $fatal(1,"Expected aligned window");
    reply_user.push_back('x); if(!write_en) values.push_back('x);
  end
  tick();
  fork
    begin
      for(int j=0;j<n;j++) begin
        a_valid=1; a_opcode=write_en?0:4; a_size=2; a_address=addresses[j];
        a_source=j; a_mask=15; a_data=write_en?values[j]:0; a_user=user_bits.size()?user_bits[j]:0;
        do sample_edge(); while(a_ready!==1); tick(); a_valid=0;
      end
      a_user=0;
    end
    begin
      d_ready=1;
      repeat(n) begin
        do sample_edge(); while(d_valid!==1);
        if($isunknown(d_source) || d_source>=n || seen[d_source]) $fatal(1,"Unexpected D source");
        seen[d_source]=1; reply_user[d_source]=d_user;
        errors[d_source]=d_denied!==0 || d_corrupt!==0 || d_size!==2 || d_opcode!==(write_en?3'd0:3'd1);
        if(!write_en) values[d_source]=d_data;
      end
      tick(); d_ready=0;
    end
  join
endtask


task automatic partial_window(input logic [31:0] addresses[$],data_words[$],user_words[$],
    input logic [3:0] strobes[$],output logic [31:0] response_user[$],output bit [15:0] errors);
  int n;
  bit [15:0] done;
  n=addresses.size(); done=0; errors=0; response_user.delete();
  if(n==0 || n>16 || data_words.size()!=n || strobes.size()!=n || user_words.size()!=n)
    $fatal(1,"Partial queue length");
  foreach(addresses[i]) begin
    if(addresses[i][1:0]) $fatal(1,"Unaligned PutPartialData");
    response_user.push_back('x);
  end
  tick();
  fork
    begin
      for(int i=0;i<n;i++) begin
        a_opcode=1; a_size=2; a_source=i; a_address=addresses[i]; a_data=data_words[i];
        a_mask=strobes[i]; a_user=user_words[i]; a_valid=1;
        do sample_edge(); while(a_ready!==1); tick(); a_valid=0;
      end
      a_user=0;
    end
    begin
      d_ready=1;
      repeat(n) begin
        do sample_edge(); while(d_valid!==1);
        if($isunknown(d_source) || d_source>=n || done[d_source]) $fatal(1,"D source");
        done[d_source]=1; response_user[d_source]=d_user;
        errors[d_source]=d_opcode!==0 || d_denied!==0 || d_corrupt!==0 || d_size!==2;
      end
      tick(); d_ready=0;
    end
  join
endtask


// Each slot owns one source until the corresponding D handshake.
task automatic mixed_window(input logic [31:0] addresses[$],users[$],
    input bit [2:0] ops[$],sizes[$],input bit [3:0] lane_masks[$],
    inout logic [31:0] values[$],output logic [31:0] replies[$],output bit [15:0] errors);
  int n;
  bit [15:0] seen;
  n=addresses.size(); errors=0; seen=0; replies.delete();
  if(!n || n>16 || n!=users.size() || n!=ops.size() || n!=sizes.size() ||
     n!=lane_masks.size() || n!=values.size()) $fatal(1,"TL mixed window dimensions");
  foreach(addresses[i]) begin
    int lanes;
    lanes=((1<<(1<<sizes[i]))-1)<<addresses[i][1:0];
    if(!(ops[i] inside {0,1,4}) || sizes[i]>2 || addresses[i]%(1<<sizes[i]) ||
       ((ops[i]==1)?((lane_masks[i]&~lanes)!=0):(lane_masks[i]!=lanes)))
      $fatal(1,"TL invalid operation at slot %0d",i);
    replies.push_back('x);
  end
  tick();
  fork
    begin
      a_param=0; a_corrupt=0;
      for(int j=0;j<n;j++) begin
        a_valid=1; a_opcode=ops[j]; a_source=j; a_address=addresses[j];
        a_user=users[j]; a_size=sizes[j]; a_mask=lane_masks[j]; a_data=ops[j]==4?0:values[j];
        do sample_edge(); while(a_ready!==1);
        tick(); a_valid=0;
      end
      a_user=0;
    end
    begin
      d_ready=1;
      repeat(n) begin
        int slot_id;
        do sample_edge(); while(d_valid!==1);
        slot_id=d_source;
        if($isunknown(d_source) || slot_id>=n || seen[slot_id]) $fatal(1,"TL invalid response source");
        seen[slot_id]=1;
        replies[slot_id]=d_user;
        errors[slot_id]=d_denied!==0 || d_corrupt!==0 || d_size!==sizes[slot_id] ||
          d_opcode!==(ops[slot_id]==4?3'd1:3'd0);
        if(ops[slot_id]==4) values[slot_id]=d_data;
      end
      tick(); d_ready=0;
    end
  join
endtask
