open Prims
let (main : unit -> unit) =
  fun uu___ ->
    Dyn.do_dynamic_type_checking_full (Prims.of_int (8)) ()
      ["ReadMixingTankVolumeReq";
      "ReadMixingTankVolumeResp";
      "ReadTank0Req";
      "ReadTank0Resp";
      "ReadTank1Req";
      "ReadTank1Resp";
      "SetV0Req";
      "SetV0Resp";
      "SetV1Req";
      "SetV1Resp";
      "SetP0Req";
      "SetP0Resp";
      "SetP1Req";
      "SetP1Resp"] Test2.KindMu (Obj.magic []) (Obj.magic [])
      (Obj.magic Modbus.tank_protocol_no_deadhead_no_dryrun)
      (fun uu___1 -> (Obj.magic Modbus.modbus_msg_of_string) uu___1)
let (uu___0 : unit) = main ()
