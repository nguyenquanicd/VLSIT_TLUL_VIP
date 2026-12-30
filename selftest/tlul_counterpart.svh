// Expected constructor values only. No DUT behavior.
class tlul_counterpart;
  static function bit matches(input tlul_item item);
    return {item.addr, item.data, item.write} === 65'd3;
  endfunction
endclass
