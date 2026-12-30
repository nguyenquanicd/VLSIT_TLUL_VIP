class tlul_seq extends uvm_sequence #(tlul_item);
  `uvm_object_utils(tlul_seq)
  tlul_item transaction;
  function new(string name="tlul_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=tlul_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
