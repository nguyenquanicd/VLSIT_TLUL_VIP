class tlul_st_test_base;
  static function void check_defaults();
    tlul_item item=new();
    if (!tlul_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
