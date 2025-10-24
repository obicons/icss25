open Prims
type read_coil_request = {
  address: Prims.int }
let (__proj__Mkread_coil_request__item__address :
  read_coil_request -> Prims.int) =
  fun projectee -> match projectee with | { address;_} -> address
type read_input_register_request = {
  address1: Prims.int }
let (__proj__Mkread_input_register_request__item__address :
  read_input_register_request -> Prims.int) =
  fun projectee -> match projectee with | { address1 = address;_} -> address
type read_input_register_response = {
  data: Prims.int }
let (__proj__Mkread_input_register_response__item__data :
  read_input_register_response -> Prims.int) =
  fun projectee -> match projectee with | { data;_} -> data
type write_single_coil_request = {
  address2: Prims.int ;
  data1: Prims.int }
let (__proj__Mkwrite_single_coil_request__item__address :
  write_single_coil_request -> Prims.int) =
  fun projectee ->
    match projectee with | { address2 = address; data1 = data;_} -> address
let (__proj__Mkwrite_single_coil_request__item__data :
  write_single_coil_request -> Prims.int) =
  fun projectee ->
    match projectee with | { address2 = address; data1 = data;_} -> data
type write_single_coil_response = {
  data2: Prims.int }
let (__proj__Mkwrite_single_coil_response__item__data :
  write_single_coil_response -> Prims.int) =
  fun projectee -> match projectee with | { data2 = data;_} -> data
type modbus_msg =
  | ReadCoil of read_coil_request 
  | ReadInputRegisterRequest of read_input_register_request 
  | ReadInputRegisterResponse of read_input_register_response 
  | WriteCoilRequest of write_single_coil_request 
  | WriteCoilResponse of write_single_coil_response 
let (uu___is_ReadCoil : modbus_msg -> Prims.bool) =
  fun projectee ->
    match projectee with | ReadCoil _0 -> true | uu___ -> false
let (__proj__ReadCoil__item___0 : modbus_msg -> read_coil_request) =
  fun projectee -> match projectee with | ReadCoil _0 -> _0
let (uu___is_ReadInputRegisterRequest : modbus_msg -> Prims.bool) =
  fun projectee ->
    match projectee with
    | ReadInputRegisterRequest _0 -> true
    | uu___ -> false
let (__proj__ReadInputRegisterRequest__item___0 :
  modbus_msg -> read_input_register_request) =
  fun projectee -> match projectee with | ReadInputRegisterRequest _0 -> _0
let (uu___is_ReadInputRegisterResponse : modbus_msg -> Prims.bool) =
  fun projectee ->
    match projectee with
    | ReadInputRegisterResponse _0 -> true
    | uu___ -> false
let (__proj__ReadInputRegisterResponse__item___0 :
  modbus_msg -> read_input_register_response) =
  fun projectee -> match projectee with | ReadInputRegisterResponse _0 -> _0
let (uu___is_WriteCoilRequest : modbus_msg -> Prims.bool) =
  fun projectee ->
    match projectee with | WriteCoilRequest _0 -> true | uu___ -> false
let (__proj__WriteCoilRequest__item___0 :
  modbus_msg -> write_single_coil_request) =
  fun projectee -> match projectee with | WriteCoilRequest _0 -> _0
let (uu___is_WriteCoilResponse : modbus_msg -> Prims.bool) =
  fun projectee ->
    match projectee with | WriteCoilResponse _0 -> true | uu___ -> false
let (__proj__WriteCoilResponse__item___0 :
  modbus_msg -> write_single_coil_response) =
  fun projectee -> match projectee with | WriteCoilResponse _0 -> _0
let (turn_on_actuator : write_single_coil_request) =
  { address2 = Prims.int_zero; data1 = Prims.int_one }
let (turn_off_actuator : write_single_coil_request) =
  { address2 = Prims.int_zero; data1 = Prims.int_zero }
let (read_sensor_req : read_input_register_request) =
  { address1 = Prims.int_zero }
let (master : Prims.int) = Prims.int_zero
let (p0 : Prims.int) = Prims.int_one
let (p1 : Prims.int) = (Prims.of_int (2))
let (v0 : Prims.int) = (Prims.of_int (3))
let (v1 : Prims.int) = (Prims.of_int (4))
let (d0 : Prims.int) = (Prims.of_int (5))
let (d1 : Prims.int) = (Prims.of_int (6))
let (d2 : Prims.int) = (Prims.of_int (7))
type tank_state =
  {
  p0_starting_volume: Prims.nat ;
  p0_on_cycles: Prims.nat ;
  p1_starting_volume: Prims.nat ;
  p1_on_cycles: Prims.nat }
let (__proj__Mktank_state__item__p0_starting_volume :
  tank_state -> Prims.nat) =
  fun projectee ->
    match projectee with
    | { p0_starting_volume; p0_on_cycles; p1_starting_volume; p1_on_cycles;_}
        -> p0_starting_volume
let (__proj__Mktank_state__item__p0_on_cycles : tank_state -> Prims.nat) =
  fun projectee ->
    match projectee with
    | { p0_starting_volume; p0_on_cycles; p1_starting_volume; p1_on_cycles;_}
        -> p0_on_cycles
let (__proj__Mktank_state__item__p1_starting_volume :
  tank_state -> Prims.nat) =
  fun projectee ->
    match projectee with
    | { p0_starting_volume; p0_on_cycles; p1_starting_volume; p1_on_cycles;_}
        -> p1_starting_volume
let (__proj__Mktank_state__item__p1_on_cycles : tank_state -> Prims.nat) =
  fun projectee ->
    match projectee with
    | { p0_starting_volume; p0_on_cycles; p1_starting_volume; p1_on_cycles;_}
        -> p1_on_cycles
let (cycles_per_second : Prims.int) = Prims.int_one
type user_type =
  | ModbusMsg of modbus_msg 
  | TankState of tank_state 
let (uu___is_ModbusMsg : user_type -> Prims.bool) =
  fun projectee ->
    match projectee with | ModbusMsg _0 -> true | uu___ -> false
let (__proj__ModbusMsg__item___0 : user_type -> modbus_msg) =
  fun projectee -> match projectee with | ModbusMsg _0 -> _0
let (uu___is_TankState : user_type -> Prims.bool) =
  fun projectee ->
    match projectee with | TankState _0 -> true | uu___ -> false
let (__proj__TankState__item___0 : user_type -> tank_state) =
  fun projectee -> match projectee with | TankState _0 -> _0
let (initial_tank_state : user_type) =
  TankState
    {
      p0_starting_volume = (Prims.of_int (295));
      p0_on_cycles = Prims.int_zero;
      p1_starting_volume = (Prims.of_int (295));
      p1_on_cycles = Prims.int_zero
    }
let (prime_time_seconds : Prims.int) = (Prims.of_int (30))
let (max : Prims.int -> Prims.int -> Prims.int) =
  fun a -> fun b -> if a > b then a else b
let (min : Prims.int -> Prims.int -> Prims.int) =
  fun a -> fun b -> if a > b then b else a
let (volume_est_tank0 : tank_state -> Prims.nat) =
  fun ts ->
    max
      (ts.p0_starting_volume -
         ((ts.p0_on_cycles * (Prims.of_int (5))) / (Prims.of_int (3))))
      Prims.int_zero
let (volume_est_tank1 : tank_state -> Prims.nat) =
  fun ts ->
    max
      (ts.p1_starting_volume -
         ((ts.p1_on_cycles * (Prims.of_int (5))) / (Prims.of_int (3))))
      Prims.int_zero
let (volume_est_mixing_tank : tank_state -> Prims.nat) =
  fun ts ->
    let p0_transfer_est =
      min
        (max
           (((ts.p0_on_cycles * (Prims.of_int (5))) / (Prims.of_int (3))) -
              ((prime_time_seconds * (Prims.of_int (5))) / (Prims.of_int (3))))
           Prims.int_zero) ts.p0_starting_volume in
    let p1_transfer_est =
      min
        (max
           (((ts.p1_on_cycles * (Prims.of_int (5))) / (Prims.of_int (3))) -
              ((prime_time_seconds * (Prims.of_int (5))) / (Prims.of_int (3))))
           Prims.int_zero) ts.p1_starting_volume in
    p0_transfer_est + p1_transfer_est
let (is_sensor_read_req_msg :
  (user_type, Obj.t) Test2.prim_val -> Prims.bool Hidden.hidden) =
  fun x ->
    match x with
    | Test2.UserType (ModbusMsg (ReadInputRegisterRequest req)) ->
        Hidden.mkhidden (req = read_sensor_req)
    | uu___ -> Hidden.mkhidden false
let (is_sensor_read_resp_msg :
  (user_type, Obj.t) Test2.prim_val -> Prims.bool Hidden.hidden) =
  fun x ->
    match x with
    | Test2.UserType (ModbusMsg (ReadInputRegisterResponse req)) ->
        Hidden.mkhidden true
    | uu___ -> Hidden.mkhidden false
let (is_actuation_ctl_msg :
  (user_type, Obj.t) Test2.prim_val -> Prims.bool Hidden.hidden) =
  fun x ->
    match x with
    | Test2.UserType (ModbusMsg (WriteCoilRequest req)) ->
        Hidden.mkhidden true
    | uu___ -> Hidden.mkhidden false
let (is_actuation_ctl_resp_msg :
  (user_type, Obj.t) Test2.prim_val -> Prims.bool Hidden.hidden) =
  fun x ->
    match x with
    | Test2.UserType (ModbusMsg (WriteCoilResponse req)) ->
        Hidden.mkhidden true
    | uu___ -> Hidden.mkhidden false
let (read_sensor_req_type : user_type Test2.session_type) =
  Test2.RefType
    (Test2.StampUserType,
      (fun x ->
         match x with
         | Test2.UserType (ModbusMsg (ReadInputRegisterRequest req)) ->
             Hidden.mkhidden (req = read_sensor_req)
         | uu___ -> Hidden.mkhidden false))
let (read_sensor_resp_type : user_type Test2.session_type) =
  Test2.RefType
    (Test2.StampUserType,
      (fun x ->
         match x with
         | Test2.UserType (ModbusMsg (ReadInputRegisterResponse req)) ->
             Hidden.mkhidden true
         | uu___ -> Hidden.mkhidden false))
let (ctl_req_type : user_type Test2.session_type) =
  Test2.RefType
    (Test2.StampUserType,
      (fun x ->
         match x with
         | Test2.UserType (ModbusMsg (WriteCoilRequest req)) ->
             Hidden.mkhidden true
         | uu___ -> Hidden.mkhidden false))
let (ctl_resp_type : user_type Test2.session_type) =
  Test2.RefType
    (Test2.StampUserType,
      (fun x ->
         match x with
         | Test2.UserType (ModbusMsg (WriteCoilResponse req)) ->
             Hidden.mkhidden true
         | uu___ -> Hidden.mkhidden false))
let (tank_protocol :
  (user_type, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session) =
  Test2.Mu
    ((Prims.of_int (8)),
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
      "SetP1Resp"], Test2.KindChoice, [],
      (Test2.PrimType Test2.StampUserType),
      (Hidden.mkhidden
         (Test2.Val
            (Test2.StampUserType, (Test2.UserType initial_tank_state)))),
      (fun uu___ ->
         Test2.Choice
           ((Prims.of_int (8)), [Test2.PrimType Test2.StampUserType], master,
             d2,
             [("ReadMixingTankVolumeReq",
                (FStar_Pervasives.Mkdtuple4
                   (["ReadMixingTankVolumeResp";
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
                    "SetP1Resp"], Test2.KindChoice, read_sensor_req_type,
                     ((fun mix_req ->
                         Test2.Choice
                           ((Prims.of_int (8)),
                             [Test2.PrimType Test2.StampUserType], d2,
                             master,
                             [("ReadMixingTankVolumeResp",
                                (FStar_Pervasives.Mkdtuple4
                                   (["ReadTank0Req";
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
                                    "SetP1Resp"], Test2.KindChoice,
                                     read_sensor_resp_type,
                                     ((fun mix_resp ->
                                         Test2.Choice
                                           ((Prims.of_int (8)),
                                             [Test2.PrimType
                                                Test2.StampUserType], master,
                                             d0,
                                             [("ReadTank0Req",
                                                (FStar_Pervasives.Mkdtuple4
                                                   (["ReadTank0Resp";
                                                    "ReadTank1Req";
                                                    "ReadTank1Resp";
                                                    "SetV0Req";
                                                    "SetV0Resp";
                                                    "SetV1Req";
                                                    "SetV1Resp";
                                                    "SetP0Req";
                                                    "SetP0Resp";
                                                    "SetP1Req";
                                                    "SetP1Resp"],
                                                     Test2.KindChoice,
                                                     read_sensor_req_type,
                                                     ((fun d0_req ->
                                                         Test2.Choice
                                                           ((Prims.of_int (8)),
                                                             [Test2.PrimType
                                                                Test2.StampUserType],
                                                             d0, master,
                                                             [("ReadTank0Resp",
                                                                (FStar_Pervasives.Mkdtuple4
                                                                   (["ReadTank1Req";
                                                                    "ReadTank1Resp";
                                                                    "SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_resp_type,
                                                                    ((
                                                                    fun
                                                                    d0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    master,
                                                                    d0,
                                                                    [
                                                                    ("ReadTank1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["ReadTank1Resp";
                                                                    "SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_req_type,
                                                                    ((fun
                                                                    d1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    d1,
                                                                    master,
                                                                    [
                                                                    ("ReadTank1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_resp_type,
                                                                    ((fun
                                                                    d1_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    master,
                                                                    v0,
                                                                    [
                                                                    ("SetV0Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    v0_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    v0,
                                                                    master,
                                                                    [
                                                                    ("SetV0Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    v0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    master,
                                                                    v1,
                                                                    [
                                                                    ("SetV1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    v1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    v1,
                                                                    master,
                                                                    [
                                                                    ("SetV1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    v1_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    master,
                                                                    p0,
                                                                    [
                                                                    ("SetP0Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    p0_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    p0,
                                                                    master,
                                                                    [
                                                                    ("SetP0Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    p0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    master,
                                                                    p1,
                                                                    [
                                                                    ("SetP1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    p1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType],
                                                                    p1,
                                                                    master,
                                                                    [
                                                                    ("SetP1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    ([],
                                                                    Test2.KindEnd,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    p1_resp
                                                                    ->
                                                                    Test2.End
                                                                    ((Prims.of_int (8)),
                                                                    [
                                                                    Test2.PrimType
                                                                    Test2.StampUserType]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))])))
let (ctl_req_type_no_deadhead_no_dryrun :
  (user_type, Obj.t) Test2.stamped_val Hidden.hidden ->
    (user_type, Obj.t) Test2.stamped_val Hidden.hidden ->
      user_type Test2.session_type)
  =
  fun v_ctl ->
    fun d_reading ->
      Test2.RefType
        (Test2.StampUserType,
          (fun ctl_msg ->
             (Hidden.bind ())
               (match ctl_msg with
                | Test2.UserType (ModbusMsg (WriteCoilRequest req)) ->
                    Hidden.mkhidden true
                | uu___ -> Hidden.mkhidden false)
               (fun result ->
                  (Hidden.bind ()) d_reading
                    (fun d_reading_msg ->
                       let tank_not_empty =
                         match d_reading_msg with
                         | Test2.Val
                             (uu___, Test2.UserType (ModbusMsg
                              (ReadInputRegisterResponse { data = d;_})))
                             -> d >= (Prims.of_int (10))
                         | uu___ -> false in
                       let pump_on =
                         match ctl_msg with
                         | Test2.UserType (ModbusMsg (WriteCoilRequest
                             { address2 = uu___; data1 = uu___1;_})) when
                             (uu___ = Prims.int_zero) &&
                               (uu___1 = Prims.int_one)
                             -> true
                         | uu___ -> false in
                       if result
                       then
                         (Hidden.bind ()) v_ctl
                           (fun v_ctl_msg ->
                              match v_ctl_msg with
                              | Test2.Val
                                  (uu___, Test2.UserType (ModbusMsg
                                   (WriteCoilRequest
                                   { address2 = uu___1; data1 = uu___2;_})))
                                  when
                                  (uu___1 = Prims.int_zero) &&
                                    (uu___2 = Prims.int_one)
                                  ->
                                  Hidden.mkhidden
                                    ((pump_on = false) || tank_not_empty)
                              | uu___ ->
                                  (match ctl_msg with
                                   | Test2.UserType (ModbusMsg
                                       (WriteCoilRequest
                                       { address2 = uu___1; data1 = uu___2;_}))
                                       when
                                       (uu___1 = Prims.int_zero) &&
                                         (uu___2 = Prims.int_zero)
                                       -> Hidden.mkhidden true
                                   | uu___1 -> Hidden.mkhidden false))
                       else Hidden.mkhidden false))))
let (state_type : user_type Test2.session_type) =
  Test2.RefType
    (Test2.StampUserType,
      (fun x ->
         match x with
         | Test2.UserType (ModbusMsg uu___) -> Hidden.mkhidden false
         | Test2.UserType (TankState uu___) -> Hidden.mkhidden true))
let (tank_protocol_no_deadhead_no_dryrun :
  (user_type, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session) =
  Test2.Mu
    ((Prims.of_int (8)),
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
      "SetP1Resp"], Test2.KindChoice, [], state_type,
      (Hidden.mkhidden
         (Test2.Val
            (Test2.StampUserType, (Test2.UserType initial_tank_state)))),
      (fun st ->
         Test2.Choice
           ((Prims.of_int (8)), [state_type], master, d2,
             [("ReadMixingTankVolumeReq",
                (FStar_Pervasives.Mkdtuple4
                   (["ReadMixingTankVolumeResp";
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
                    "SetP1Resp"], Test2.KindChoice, read_sensor_req_type,
                     ((fun mix_req ->
                         Test2.Choice
                           ((Prims.of_int (8)), [state_type], d2, master,
                             [("ReadMixingTankVolumeResp",
                                (FStar_Pervasives.Mkdtuple4
                                   (["ReadTank0Req";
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
                                    "SetP1Resp"], Test2.KindChoice,
                                     read_sensor_resp_type,
                                     ((fun mix_resp ->
                                         Test2.Choice
                                           ((Prims.of_int (8)), [state_type],
                                             master, d0,
                                             [("ReadTank0Req",
                                                (FStar_Pervasives.Mkdtuple4
                                                   (["ReadTank0Resp";
                                                    "ReadTank1Req";
                                                    "ReadTank1Resp";
                                                    "SetV0Req";
                                                    "SetV0Resp";
                                                    "SetV1Req";
                                                    "SetV1Resp";
                                                    "SetP0Req";
                                                    "SetP0Resp";
                                                    "SetP1Req";
                                                    "SetP1Resp"],
                                                     Test2.KindChoice,
                                                     read_sensor_req_type,
                                                     ((fun d0_req ->
                                                         Test2.Choice
                                                           ((Prims.of_int (8)),
                                                             [state_type],
                                                             d0, master,
                                                             [("ReadTank0Resp",
                                                                (FStar_Pervasives.Mkdtuple4
                                                                   (["ReadTank1Req";
                                                                    "ReadTank1Resp";
                                                                    "SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_resp_type,
                                                                    ((
                                                                    fun
                                                                    d0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    master,
                                                                    d0,
                                                                    [
                                                                    ("ReadTank1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["ReadTank1Resp";
                                                                    "SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_req_type,
                                                                    ((fun
                                                                    d1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    d1,
                                                                    master,
                                                                    [
                                                                    ("ReadTank1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV0Req";
                                                                    "SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    read_sensor_resp_type,
                                                                    ((fun
                                                                    d1_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    master,
                                                                    v0,
                                                                    [
                                                                    ("SetV0Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV0Resp";
                                                                    "SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    v0_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    v0,
                                                                    master,
                                                                    [
                                                                    ("SetV0Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV1Req";
                                                                    "SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    v0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    master,
                                                                    v1,
                                                                    [
                                                                    ("SetV1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetV1Resp";
                                                                    "SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_req_type,
                                                                    ((fun
                                                                    v1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    v1,
                                                                    master,
                                                                    [
                                                                    ("SetV1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP0Req";
                                                                    "SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    v1_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    master,
                                                                    p0,
                                                                    [
                                                                    ("SetP0Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP0Resp";
                                                                    "SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    (ctl_req_type_no_deadhead_no_dryrun
                                                                    v0_req
                                                                    d0_resp),
                                                                    ((fun
                                                                    p0_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    p0,
                                                                    master,
                                                                    [
                                                                    ("SetP0Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP1Req";
                                                                    "SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    p0_resp
                                                                    ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    master,
                                                                    p1,
                                                                    [
                                                                    ("SetP1Req",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    (["SetP1Resp"],
                                                                    Test2.KindChoice,
                                                                    (ctl_req_type_no_deadhead_no_dryrun
                                                                    v1_req
                                                                    d1_resp),
                                                                    ((fun
                                                                    p1_req ->
                                                                    Test2.Choice
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    p1,
                                                                    master,
                                                                    [
                                                                    ("SetP1Resp",
                                                                    (FStar_Pervasives.Mkdtuple4
                                                                    ([],
                                                                    Test2.KindRecur,
                                                                    ctl_resp_type,
                                                                    ((fun
                                                                    p1_resp
                                                                    ->
                                                                    Test2.Recur
                                                                    ((Prims.of_int (8)),
                                                                    [state_type],
                                                                    Prims.int_zero,
                                                                    st))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))]))))))])))
let rec map' :
  'a 'b .
    'a Prims.list ->
      ('a -> 'b FStar_Pervasives_Native.option) ->
        'b Prims.list FStar_Pervasives_Native.option
  =
  fun l ->
    fun f ->
      match l with
      | [] -> FStar_Pervasives_Native.Some []
      | x::xs ->
          let y' = f x in
          let xs' = map' xs f in
          if
            (FStar_Pervasives_Native.uu___is_Some y') &&
              (FStar_Pervasives_Native.uu___is_Some xs')
          then
            FStar_Pervasives_Native.Some
              ((FStar_Pervasives_Native.__proj__Some__item__v y') ::
              (FStar_Pervasives_Native.__proj__Some__item__v xs'))
          else FStar_Pervasives_Native.None
let (modbus_msg_of_string :
  Prims.string ->
    (user_type * Prims.string * Prims.nat * Prims.nat)
      FStar_Pervasives_Native.option)
  =
  fun line ->
    match FStar_String.split [32] line with
    | msg_name::from::to1::address::data::[] ->
        let data' = P.int_of_string data in
        let address' = P.int_of_string address in
        let from' = P.nat_of_string from in
        let to' = P.nat_of_string to1 in
        if
          (((match address' with
             | FStar_Pervasives_Native.Some uu___ -> true
             | FStar_Pervasives_Native.None -> false) &&
              (match data' with
               | FStar_Pervasives_Native.Some uu___ -> true
               | FStar_Pervasives_Native.None -> false))
             &&
             (match from' with
              | FStar_Pervasives_Native.Some uu___ -> true
              | FStar_Pervasives_Native.None -> false))
            &&
            ((match to' with
              | FStar_Pervasives_Native.Some uu___ -> true
              | FStar_Pervasives_Native.None -> false))
        then
          let data'1 = FStar_Pervasives_Native.__proj__Some__item__v data' in
          let address'1 =
            FStar_Pervasives_Native.__proj__Some__item__v address' in
          let from'1 = FStar_Pervasives_Native.__proj__Some__item__v from' in
          let to'1 = FStar_Pervasives_Native.__proj__Some__item__v to' in
          (match msg_name with
           | "ReadMixingTankVolumeReq" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (ReadInputRegisterRequest { address1 = address'1 })),
                   msg_name, from'1, to'1)
           | "ReadTank0Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (ReadInputRegisterRequest { address1 = address'1 })),
                   msg_name, from'1, to'1)
           | "ReadTank1Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (ReadInputRegisterRequest { address1 = address'1 })),
                   msg_name, from'1, to'1)
           | "ReadMixingTankVolumeResp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (ReadInputRegisterResponse { data = data'1 })),
                   msg_name, from'1, to'1)
           | "ReadTank0Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (ReadInputRegisterResponse { data = data'1 })),
                   msg_name, from'1, to'1)
           | "ReadTank1Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (ReadInputRegisterResponse { data = data'1 })),
                   msg_name, from'1, to'1)
           | "SetV0Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (WriteCoilRequest
                        { address2 = address'1; data1 = data'1 })), msg_name,
                   from'1, to'1)
           | "SetV1Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (WriteCoilRequest
                        { address2 = address'1; data1 = data'1 })), msg_name,
                   from'1, to'1)
           | "SetP0Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (WriteCoilRequest
                        { address2 = address'1; data1 = data'1 })), msg_name,
                   from'1, to'1)
           | "SetP1Req" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg
                     (WriteCoilRequest
                        { address2 = address'1; data1 = data'1 })), msg_name,
                   from'1, to'1)
           | "SetV0Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (WriteCoilResponse { data2 = data'1 })),
                   msg_name, from'1, to'1)
           | "SetV1Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (WriteCoilResponse { data2 = data'1 })),
                   msg_name, from'1, to'1)
           | "SetP0Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (WriteCoilResponse { data2 = data'1 })),
                   msg_name, from'1, to'1)
           | "SetP1Resp" ->
               FStar_Pervasives_Native.Some
                 ((ModbusMsg (WriteCoilResponse { data2 = data'1 })),
                   msg_name, from'1, to'1)
           | uu___ -> FStar_Pervasives_Native.None)
        else FStar_Pervasives_Native.None
    | uu___ -> FStar_Pervasives_Native.None
let (uu___0 :
  (user_type * Prims.string * Prims.nat * Prims.nat)
    FStar_Pervasives_Native.option)
  = modbus_msg_of_string "ReadMixingTankVolumeReq 0 0 0 0"
