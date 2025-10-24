module Ex

open FStar.Ghost
open FStar.Tactics.V2
  
module D = Dyn
module R = Test2
module H = Hidden
module M = Modbus


let main () = 
  D.do_dynamic_type_checking_full
    []
    M.tank_protocol_no_deadhead_no_dryrun
    M.modbus_msg_of_string

#push-options "--warn_error -272"
let _ = main ()
#pop-options
