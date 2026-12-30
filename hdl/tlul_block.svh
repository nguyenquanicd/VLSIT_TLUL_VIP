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
