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
endpackage
