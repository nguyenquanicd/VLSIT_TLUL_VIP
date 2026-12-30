// SPDX-License-Identifier: Apache-2.0

package tlul_integrity_pkg;
  timeunit 1ns; timeprecision 1ps;
  // Each row specifies which payload bits feed one check bit.
  class integrity_matrix;
    bit [127:0] rows[32];
    bit [31:0] invert;
    int unsigned width;
    function void configure(input bit [127:0] masks[$],input bit [31:0] polarity);
      if(!masks.size() || masks.size()>32) $fatal(1,"Integrity matrix width");
      width=masks.size(); invert=polarity;
      foreach(masks[i]) rows[i]=masks[i];
    endfunction
    function logic [31:0] encode(input logic [127:0] payload);
      logic [31:0] value;
      if(!width) $fatal(1,"Configure the project integrity matrix first");
      value=0;
      for(int j=0;j<width;j++) value[j]=(^(rows[j]&payload))^invert[j];
      return value;
    endfunction
    function logic [31:0] syndrome(input logic [127:0] payload,input logic [31:0] received);
      return (encode(payload)^received)&(32'hffffffff>>(32-width));
    endfunction
  endclass
endpackage
