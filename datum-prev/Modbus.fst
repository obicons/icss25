module Modbus

module Ty = Test2
module H = Hidden

module S = FStar.String

open FStar.Mul
open FStar.Option
open P

// We just support reads of a single coil at a time for now.
type read_coil_request = {
  address : int;
}

// We just support reads of a single input at a time for now.
type read_input_register_request = {
  address : int;
}

// We just support single responses for now.
type read_input_register_response = {
  data: int;
}

// We just support writes of a single input at a time for now.
type write_single_coil_request = {
  address : int;
  data : int;
}

// We just support single responses for now
type write_single_coil_response = {
  data : int;
}

type modbus_msg =
  | ReadCoil : read_coil_request -> modbus_msg
  | ReadInputRegisterRequest : read_input_register_request -> modbus_msg
  | ReadInputRegisterResponse : read_input_register_response -> modbus_msg
  | WriteCoilRequest : write_single_coil_request -> modbus_msg
  | WriteCoilResponse : write_single_coil_response -> modbus_msg

let turn_on_actuator : write_single_coil_request = {
  address = 0;
  data = 1;
}

let turn_off_actuator : write_single_coil_request = {
  address = 0;
  data = 0;
}

let read_sensor_req : read_input_register_request = {
  address = 0;
}

let master = 0
let p0 = 1
let p1 = 2
let v0 = 3
let v1 = 4
let d0 = 5
let d1 = 6
let d2 = 7

type tank_state = {
  p0_starting_volume : nat;
  p0_on_cycles : nat;
  p1_starting_volume : nat;
  p1_on_cycles : nat;
}

let cycles_per_second = 1

type user_type = 
  | ModbusMsg : modbus_msg -> user_type
  | TankState : tank_state -> user_type

let initial_tank_state : user_type = TankState {
  p0_on_cycles = 0;
  p1_on_cycles = 0;
  p0_starting_volume = 295;
  p1_starting_volume = 295;
}

let prime_time_seconds = 30

let max (a b : int) : (r : int {r >= a /\ r >= b /\ (r = a \/ r = b)}) = if a > b then a else b

let min (a b : int) : (r : int {r <= a /\ r <= b /\ (r = a \/ r = b)}) = if a > b then b else a

let volume_est_tank0 (ts : tank_state) : nat = max (ts.p0_starting_volume - (ts.p0_on_cycles * 5/3)) 0
let volume_est_tank1 (ts : tank_state) : nat = max (ts.p1_starting_volume - (ts.p1_on_cycles * 5/3)) 0

let volume_est_mixing_tank (ts : tank_state) : nat = 
  let p0_transfer_est = min (max (ts.p0_on_cycles * 5 / 3 - prime_time_seconds * 5 / 3) 0) ts.p0_starting_volume in
  let p1_transfer_est = min (max (ts.p1_on_cycles * 5 / 3 - prime_time_seconds * 5 / 3) 0) ts.p1_starting_volume in
  p0_transfer_est + p1_transfer_est

unfold let is_sensor_read_req_msg (x : Ty.prim_val user_type Ty.StampUserType) : H.hidden bool =
  match x with 
  | Ty.UserType (ModbusMsg (ReadInputRegisterRequest req)) -> H.mkhidden (req = read_sensor_req)
  | _ -> H.mkhidden false

unfold let is_sensor_read_resp_msg (x : Ty.prim_val user_type Ty.StampUserType) : H.hidden bool =
  match x with 
  | Ty.UserType (ModbusMsg (ReadInputRegisterResponse req)) -> H.mkhidden true
  | _ -> H.mkhidden false

unfold let is_actuation_ctl_msg (x : Ty.prim_val user_type Ty.StampUserType) : H.hidden bool =
  match x with 
  | Ty.UserType (ModbusMsg (WriteCoilRequest req)) -> H.mkhidden true
  | _ -> H.mkhidden false

unfold let is_actuation_ctl_resp_msg (x : Ty.prim_val user_type Ty.StampUserType) : H.hidden bool =
  match x with 
  | Ty.UserType (ModbusMsg (WriteCoilResponse req)) -> H.mkhidden true
  | _ -> H.mkhidden false

let read_sensor_req_type = (Ty.RefType #user_type #Ty.StampUserType is_sensor_read_req_msg)

let read_sensor_resp_type = (Ty.RefType #user_type #Ty.StampUserType is_sensor_read_resp_msg)

let ctl_req_type = (Ty.RefType #user_type #Ty.StampUserType is_actuation_ctl_msg)

let ctl_resp_type = (Ty.RefType #user_type #Ty.StampUserType is_actuation_ctl_resp_msg)

#push-options "--fuel 100 --split_queries always"
let tank_protocol = 
  Ty.Mu #user_type  // Payload type.
        #8          // Number of participants.
        #_          // List of labels.
        #_          // Session kind.
        #[]         // Recursive context.
        (Ty.PrimType Ty.StampUserType)
        (H.mkhidden (Ty.Val (Ty.UserType initial_tank_state)))
        (fun _ -> 
          Ty.Choice master // Request from master.
                    d2     // To d2.
                    [
                      Ty.mkoption #_          // Number of participants.
                                  #_          // Payload type.
                                  #_          // Recursive context.
                                  #_          // Labels introduced.
                                  #_          // The next kind of session.
                                  #read_sensor_req_type // Type of message being sent.
                                  "ReadMixingTankVolumeReq"
                                  (fun (mix_req : Ty.proto_val read_sensor_req_type) -> 
                                    Ty.Choice d2     // Reply from d2.
                                              master // Reply to master.
                                              [
                                                Ty.mkoption #_          // Number of participants.
                                                            #_          // Payload type.
                                                            #_          // Recursive context.
                                                            #_          // Labels introduced.
                                                            #_          // The next kind of session.
                                                            #read_sensor_resp_type // Type of the payload.
                                                            "ReadMixingTankVolumeResp"
                                                            (fun (mix_resp : Ty.proto_val read_sensor_resp_type) ->
                                                              Ty.Choice master // Request from master.
                                                                        d0     // To d0.
                                                                        [
                                                                          Ty.mkoption  
                                                                            #_          // Number of participants.
                                                                            #_          // Payload type.
                                                                            #_          // Recursive context.
                                                                            #_          // Labels introduced.
                                                                            #_          // The next kind of session.
                                                                            #read_sensor_req_type
                                                                            "ReadTank0Req"
                                                                            (fun (d0_req : Ty.proto_val read_sensor_req_type) -> 
                                                                              Ty.Choice d0     // Reply from d0.
                                                                                        master // Reply to master.
                                                                                        [
                                                                                          Ty.mkoption
                                                                                            #_          // Number of participants.
                                                                                            #_          // Payload type.
                                                                                            #_          // Recursive context.
                                                                                            #_          // Labels introduced.
                                                                                            #_          // The next kind of session.
                                                                                            #read_sensor_resp_type // Type of the payload.
                                                                                            "ReadTank0Resp"
                                                                                            (fun (d0_resp : Ty.proto_val read_sensor_resp_type) ->
                                                                                              Ty.Choice master // Request from master.
                                                                                                        d0     // To d1.
                                                                                                        [
                                                                                                          Ty.mkoption  
                                                                                                            #_          // Number of participants.
                                                                                                            #_          // Payload type.
                                                                                                            #_          // Recursive context.
                                                                                                            #_          // Labels introduced.
                                                                                                            #_          // The next kind of session.
                                                                                                            #read_sensor_req_type
                                                                                                            "ReadTank1Req"
                                                                                                            (fun (d1_req : Ty.proto_val read_sensor_req_type) -> 
                                                                                                              Ty.Choice d1     // Reply from d1.
                                                                                                                        master // Reply to master.
                                                                                                                        [
                                                                                                                          Ty.mkoption
                                                                                                                          #_          // Number of participants.
                                                                                                                          #_          // Payload type.
                                                                                                                          #_          // Recursive context.
                                                                                                                          #_          // Labels introduced.
                                                                                                                          #_          // The next kind of session.
                                                                                                                          #read_sensor_resp_type // Type of the payload.
                                                                                                                          "ReadTank1Resp"
                                                                                                                          (fun (d1_resp : Ty.proto_val read_sensor_resp_type) ->
                                                                                                                            Ty.Choice master // Request from master.
                                                                                                                                      v0     // To v0.
                                                                                                                                      [
                                                                                                                                        Ty.mkoption  
                                                                                                                                        #_          // Number of participants.
                                                                                                                                        #_          // Payload type.
                                                                                                                                        #_          // Recursive context.
                                                                                                                                        #_          // Labels introduced.
                                                                                                                                        #_          // The next kind of session.
                                                                                                                                        #ctl_req_type
                                                                                                                                        "SetV0Req"
                                                                                                                                        (fun (v0_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                          Ty.Choice 
                                                                                                                                            v0     // Reply from v0.
                                                                                                                                            master // Reply to master.
                                                                                                                                            [
                                                                                                                                              Ty.mkoption
                                                                                                                                                #_          // Number of participants.
                                                                                                                                                #_          // Payload type.
                                                                                                                                                #_          // Recursive context.
                                                                                                                                                #_          // Labels introduced.
                                                                                                                                                #_          // The next kind of session.
                                                                                                                                                #ctl_resp_type // Type of the payload.
                                                                                                                                                "SetV0Resp"
                                                                                                                                                (fun (v0_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                  Ty.Choice 
                                                                                                                                                    master // Request from master.
                                                                                                                                                    v1     // To v1.
                                                                                                                                                    [
                                                                                                                                                      Ty.mkoption  
                                                                                                                                                        #_          // Number of participants.
                                                                                                                                                        #_          // Payload type.
                                                                                                                                                        #_          // Recursive context.
                                                                                                                                                        #_          // Labels introduced.
                                                                                                                                                        #_          // The next kind of session.
                                                                                                                                                        #ctl_req_type
                                                                                                                                                        "SetV1Req"
                                                                                                                                                        (fun (v1_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                                          Ty.Choice 
                                                                                                                                                            v1     // Reply from v1.
                                                                                                                                                            master // Reply to master.
                                                                                                                                                            [
                                                                                                                                                              Ty.mkoption
                                                                                                                                                                #_          // Number of participants.
                                                                                                                                                                #_          // Payload type.
                                                                                                                                                                #_          // Recursive context.
                                                                                                                                                                #_          // Labels introduced.
                                                                                                                                                                #_          // The next kind of session.
                                                                                                                                                                #ctl_resp_type // Type of the payload.
                                                                                                                                                                "SetV1Resp"
                                                                                                                                                                (fun (v1_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                  Ty.Choice 
                                                                                                                                                                    master // Request from master.
                                                                                                                                                                    p0     // To p0.
                                                                                                                                                                    [
                                                                                                                                                                      Ty.mkoption  
                                                                                                                                                                        #_          // Number of participants.
                                                                                                                                                                        #_          // Payload type.
                                                                                                                                                                        #_          // Recursive context.
                                                                                                                                                                        #_          // Labels introduced.
                                                                                                                                                                        #_          // The next kind of session.
                                                                                                                                                                        #ctl_req_type
                                                                                                                                                                        "SetP0Req"
                                                                                                                                                                        (fun (p0_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                                                          Ty.Choice 
                                                                                                                                                                            p0     // Reply from p0.
                                                                                                                                                                            master // Reply to master.
                                                                                                                                                                            [
                                                                                                                                                                              Ty.mkoption
                                                                                                                                                                              #_          // Number of participants.
                                                                                                                                                                              #_          // Payload type.
                                                                                                                                                                              #_          // Recursive context.
                                                                                                                                                                              #_          // Labels introduced.
                                                                                                                                                                              #_          // The next kind of session.
                                                                                                                                                                              #ctl_resp_type // Type of the payload.
                                                                                                                                                                              "SetP0Resp"
                                                                                                                                                                              (fun (p0_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                                Ty.Choice 
                                                                                                                                                                                  master // Request from master.
                                                                                                                                                                                  p1     // To p1.
                                                                                                                                                                                  [
                                                                                                                                                                                    Ty.mkoption  
                                                                                                                                                                                      #_          // Number of participants.
                                                                                                                                                                                      #_          // Payload type.
                                                                                                                                                                                      #_          // Recursive context.
                                                                                                                                                                                      #_          // Labels introduced.
                                                                                                                                                                                      #_          // The next kind of session.
                                                                                                                                                                                      #ctl_req_type
                                                                                                                                                                                      "SetP1Req"
                                                                                                                                                                                      (fun (p1_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                                                                        Ty.Choice 
                                                                                                                                                                                          p1     // Reply from p1.
                                                                                                                                                                                          master // Reply to master.
                                                                                                                                                                                          [
                                                                                                                                                                                            Ty.mkoption
                                                                                                                                                                                              #_          // Number of participants.
                                                                                                                                                                                              #_          // Payload type.
                                                                                                                                                                                              #_          // Recursive context.
                                                                                                                                                                                              #_          // Labels introduced.
                                                                                                                                                                                              #_          // The next kind of session.
                                                                                                                                                                                              #ctl_resp_type // Type of the payload.
                                                                                                                                                                                              "SetP1Resp"
                                                                                                                                                                                              (fun (p1_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                                                Ty.End)
                                                                                                                                                                                          ])
                                                                                                                                                                                  ])
                                                                                                                                                                          ])
                                                                                                                                                                      ]
                                                                                                                                                                  )
                                                                                                                                                            ])
                                                                                                                                                    ])
                                                                                                                                            ])
                                                                                                                                        ])
                                                                                                                         ])
                                                                                                        ])
                                                                                        ])
                                                                        ])
                                              ])
                    ]
          )
#pop-options

let ctl_req_type_no_deadhead_no_dryrun (v_ctl : Ty.proto_val ctl_req_type) (d_reading : Ty.proto_val read_sensor_resp_type)  = 
    Ty.RefType #user_type #Ty.StampUserType
      (fun ctl_msg -> H.bind (is_actuation_ctl_msg ctl_msg) 
                          (fun (result : bool {H.mkhidden result == is_actuation_ctl_msg ctl_msg}) ->
                            H.bind d_reading 
                                   (fun (d_reading_msg : Ty.stamped_val (Ty.RefType #user_type #Ty.StampUserType is_sensor_read_resp_msg)) ->
                                     let tank_not_empty = (match d_reading_msg with 
                                       | Ty.Val (Ty.UserType (ModbusMsg (ReadInputRegisterResponse {data = d}))) -> d >= 10
                                       | _ -> false) in
                                     let (pump_on : bool) = (match ctl_msg with
                                              | (Ty.UserType (ModbusMsg (WriteCoilRequest {address = 0; data = 1}))) -> true
                                              | _ -> false) in
                                   if result then 
                                     H.bind v_ctl
                                            (fun (v_ctl_msg : Ty.stamped_val (Ty.RefType #user_type #Ty.StampUserType is_actuation_ctl_msg)) -> 
                                              match v_ctl_msg with
                                              | Ty.Val (Ty.UserType (ModbusMsg (WriteCoilRequest {address = 0; data = 1}))) -> H.mkhidden ((pump_on = false) || tank_not_empty)
                                              | _ -> begin
                                                match ctl_msg with
                                              | (Ty.UserType (ModbusMsg (WriteCoilRequest {address = 0; data = 0}))) -> H.mkhidden true
                                              | _ -> H.mkhidden false
                                              end
                                            )
                                   else 
                                     H.mkhidden false)))

let state_type = 
  Ty.RefType
    #user_type
    #Ty.StampUserType
    (fun (x : Ty.prim_val user_type Ty.StampUserType) -> 
      match x with 
      | Ty.UserType (ModbusMsg _) -> H.mkhidden false
      | Ty.UserType (TankState _) -> H.mkhidden true)


#push-options "--fuel 100 --split_queries always"
let tank_protocol_no_deadhead_no_dryrun = 
  Ty.Mu #user_type  // Payload type.
        #8          // Number of participants.
        #_          // List of labels.
        #_          // Session kind.
        #[]         // Recursive context.
        state_type
        (H.mkhidden (Ty.Val (Ty.UserType initial_tank_state)))
        (fun (st : Ty.proto_val state_type) -> 
          Ty.Choice master // Request from master.
                    d2     // To d2.
                    [
                      Ty.mkoption #_          // Number of participants.
                                  #_          // Payload type.
                                  #_          // Recursive context.
                                  #_          // Labels introduced.
                                  #_          // The next kind of session.
                                  #read_sensor_req_type // Type of message being sent.
                                  "ReadMixingTankVolumeReq"
                                  (fun (mix_req : Ty.proto_val read_sensor_req_type) -> 
                                    Ty.Choice d2     // Reply from d2.
                                              master // Reply to master.
                                              [
                                                Ty.mkoption #_          // Number of participants.
                                                            #_          // Payload type.
                                                            #_          // Recursive context.
                                                            #_          // Labels introduced.
                                                            #_          // The next kind of session.
                                                            #read_sensor_resp_type // Type of the payload.
                                                            "ReadMixingTankVolumeResp"
                                                            (fun (mix_resp : Ty.proto_val read_sensor_resp_type) ->
                                                              Ty.Choice master // Request from master.
                                                                        d0     // To d0.
                                                                        [
                                                                          Ty.mkoption  
                                                                            #_          // Number of participants.
                                                                            #_          // Payload type.
                                                                            #_          // Recursive context.
                                                                            #_          // Labels introduced.
                                                                            #_          // The next kind of session.
                                                                            #read_sensor_req_type
                                                                            "ReadTank0Req"
                                                                            (fun (d0_req : Ty.proto_val read_sensor_req_type) -> 
                                                                              Ty.Choice d0     // Reply from d0.
                                                                                        master // Reply to master.
                                                                                        [
                                                                                          Ty.mkoption
                                                                                            #_          // Number of participants.
                                                                                            #_          // Payload type.
                                                                                            #_          // Recursive context.
                                                                                            #_          // Labels introduced.
                                                                                            #_          // The next kind of session.
                                                                                            #read_sensor_resp_type // Type of the payload.
                                                                                            "ReadTank0Resp"
                                                                                            (fun (d0_resp : Ty.proto_val read_sensor_resp_type) ->
                                                                                              Ty.Choice master // Request from master.
                                                                                                        d0     // To d1.
                                                                                                        [
                                                                                                          Ty.mkoption  
                                                                                                            #_          // Number of participants.
                                                                                                            #_          // Payload type.
                                                                                                            #_          // Recursive context.
                                                                                                            #_          // Labels introduced.
                                                                                                            #_          // The next kind of session.
                                                                                                            #read_sensor_req_type
                                                                                                            "ReadTank1Req"
                                                                                                            (fun (d1_req : Ty.proto_val read_sensor_req_type) -> 
                                                                                                              Ty.Choice d1     // Reply from d1.
                                                                                                                        master // Reply to master.
                                                                                                                        [
                                                                                                                          Ty.mkoption
                                                                                                                          #_          // Number of participants.
                                                                                                                          #_          // Payload type.
                                                                                                                          #_          // Recursive context.
                                                                                                                          #_          // Labels introduced.
                                                                                                                          #_          // The next kind of session.
                                                                                                                          #read_sensor_resp_type // Type of the payload.
                                                                                                                          "ReadTank1Resp"
                                                                                                                          (fun (d1_resp : Ty.proto_val read_sensor_resp_type) ->
                                                                                                                            Ty.Choice master // Request from master.
                                                                                                                                      v0     // To v0.
                                                                                                                                      [
                                                                                                                                        Ty.mkoption  
                                                                                                                                        #_          // Number of participants.
                                                                                                                                        #_          // Payload type.
                                                                                                                                        #_          // Recursive context.
                                                                                                                                        #_          // Labels introduced.
                                                                                                                                        #_          // The next kind of session.
                                                                                                                                        #ctl_req_type
                                                                                                                                        "SetV0Req"
                                                                                                                                        (fun (v0_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                          Ty.Choice 
                                                                                                                                            v0     // Reply from v0.
                                                                                                                                            master // Reply to master.
                                                                                                                                            [
                                                                                                                                              Ty.mkoption
                                                                                                                                                #_          // Number of participants.
                                                                                                                                                #_          // Payload type.
                                                                                                                                                #_          // Recursive context.
                                                                                                                                                #_          // Labels introduced.
                                                                                                                                                #_          // The next kind of session.
                                                                                                                                                #ctl_resp_type // Type of the payload.
                                                                                                                                                "SetV0Resp"
                                                                                                                                                (fun (v0_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                  Ty.Choice 
                                                                                                                                                    master // Request from master.
                                                                                                                                                    v1     // To v1.
                                                                                                                                                    [
                                                                                                                                                      Ty.mkoption  
                                                                                                                                                        #_          // Number of participants.
                                                                                                                                                        #_          // Payload type.
                                                                                                                                                        #_          // Recursive context.
                                                                                                                                                        #_          // Labels introduced.
                                                                                                                                                        #_          // The next kind of session.
                                                                                                                                                        #ctl_req_type
                                                                                                                                                        "SetV1Req"
                                                                                                                                                        (fun (v1_req : Ty.proto_val ctl_req_type) ->
                                                                                                                                                          Ty.Choice 
                                                                                                                                                            v1     // Reply from v1.
                                                                                                                                                            master // Reply to master.
                                                                                                                                                            [
                                                                                                                                                              Ty.mkoption
                                                                                                                                                                #_          // Number of participants.
                                                                                                                                                                #_          // Payload type.
                                                                                                                                                                #_          // Recursive context.
                                                                                                                                                                #_          // Labels introduced.
                                                                                                                                                                #_          // The next kind of session.
                                                                                                                                                                #ctl_resp_type // Type of the payload.
                                                                                                                                                                "SetV1Resp"
                                                                                                                                                                (fun (v1_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                  Ty.Choice 
                                                                                                                                                                    master // Request from master.
                                                                                                                                                                    p0     // To p0.
                                                                                                                                                                    [
                                                                                                                                                                      Ty.mkoption  
                                                                                                                                                                        #_          // Number of participants.
                                                                                                                                                                        #_          // Payload type.
                                                                                                                                                                        #_          // Recursive context.
                                                                                                                                                                        #_          // Labels introduced.
                                                                                                                                                                        #_          // The next kind of session.
                                                                                                                                                                        #(ctl_req_type_no_deadhead_no_dryrun v0_req d0_resp)
                                                                                                                                                                        "SetP0Req"
                                                                                                                                                                        (fun (p0_req : Ty.proto_val (ctl_req_type_no_deadhead_no_dryrun v0_req d0_resp)) ->
                                                                                                                                                                          Ty.Choice 
                                                                                                                                                                            p0     // Reply from p0.
                                                                                                                                                                            master // Reply to master.
                                                                                                                                                                            [
                                                                                                                                                                              Ty.mkoption
                                                                                                                                                                              #_          // Number of participants.
                                                                                                                                                                              #_          // Payload type.
                                                                                                                                                                              #_          // Recursive context.
                                                                                                                                                                              #_          // Labels introduced.
                                                                                                                                                                              #_          // The next kind of session.
                                                                                                                                                                              #ctl_resp_type // Type of the payload.
                                                                                                                                                                              "SetP0Resp"
                                                                                                                                                                              (fun (p0_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                                Ty.Choice 
                                                                                                                                                                                  master // Request from master.
                                                                                                                                                                                  p1     // To p1.
                                                                                                                                                                                  [
                                                                                                                                                                                    Ty.mkoption  
                                                                                                                                                                                      #_          // Number of participants.
                                                                                                                                                                                      #_          // Payload type.
                                                                                                                                                                                      #_          // Recursive context.
                                                                                                                                                                                      #_          // Labels introduced.
                                                                                                                                                                                      #_          // The next kind of session.
                                                                                                                                                                                      #(ctl_req_type_no_deadhead_no_dryrun v1_req d1_resp)
                                                                                                                                                                                      "SetP1Req"
                                                                                                                                                                                      (fun (p1_req : Ty.proto_val (ctl_req_type_no_deadhead_no_dryrun v1_req d1_resp)) ->
                                                                                                                                                                                        Ty.Choice 
                                                                                                                                                                                          p1     // Reply from p1.
                                                                                                                                                                                          master // Reply to master.
                                                                                                                                                                                          [
                                                                                                                                                                                            Ty.mkoption
                                                                                                                                                                                              #_          // Number of participants.
                                                                                                                                                                                              #_          // Payload type.
                                                                                                                                                                                              #_          // Recursive context.
                                                                                                                                                                                              #_          // Labels introduced.
                                                                                                                                                                                              #_          // The next kind of session.
                                                                                                                                                                                              #ctl_resp_type // Type of the payload.
                                                                                                                                                                                              "SetP1Resp"
                                                                                                                                                                                              (fun (p1_resp : Ty.proto_val ctl_resp_type) -> 
                                                                                                                                                                                                (Ty.Recur 0 st))
                                                                                                                                                                                          ])
                                                                                                                                                                                  ])
                                                                                                                                                                          ])
                                                                                                                                                                      ]
                                                                                                                                                                  )
                                                                                                                                                            ])
                                                                                                                                                    ])
                                                                                                                                            ])
                                                                                                                                        ])
                                                                                                                         ])
                                                                                                        ])
                                                                                        ])
                                                                        ])
                                              ])
                    ]
          )
#pop-options

// let abs (x : int) : nat = if x < 0 then (-x) else x

// let volume_alert_threshold = 10

// let resp_type_d0 (st : Ty.proto_val state_type)
//     =
//     Ty.RefType
//       #user_type
//       #Ty.StampUserType 
//       (fun (x : Ty.prim_val user_type Ty.StampUserType) ->
//         match x with
//         | Ty.UserType (ModbusMsg (ReadInputRegisterResponse {data = d})) ->
//           H.bind 
//             st 
//             (fun (st : Ty.stamped_val state_type) ->
//               match st with 
//               | Ty.Val (Ty.UserType (TankState ts)) -> 
//                 let vol_tank0 = volume_est_tank0 ts in
//                 H.mkhidden (abs (vol_tank0 - d) < volume_alert_threshold)
//               )
//         | _ -> H.mkhidden false)

// #push-options "--fuel 100 --split_queries always"
// let tank_protocol_no_deadhead_no_dryrun_pbad = 
//   Ty.Mu #user_type  // Payload type.
//         #8          // Number of participants.
//         #_          // List of labels.
//         #_          // Session kind.
//         #[]         // Recursive context.
//         state_type
//         (H.mkhidden (Ty.Val (Ty.UserType initial_tank_state)))
//         (fun (st : Ty.proto_val state_type) -> 
//           Ty.Choice master // Request from master.
//                     d2     // To d2.
//                     [
//                       Ty.mkoption #_          // Number of participants.
//                                   #_          // Payload type.
//                                   #_          // Recursive context.
//                                   #_          // Labels introduced.
//                                   #_          // The next kind of session.
//                                   #read_sensor_req_type // Type of message being sent.
//                                   "ReadMixingTankVolumeReq"
//                                   (fun (mix_req : Ty.proto_val read_sensor_req_type) -> 
//                                     Ty.Choice d2     // Reply from d2.
//                                               master // Reply to master.
//                                               [
//                                                 Ty.mkoption #_          // Number of participants.
//                                                             #_          // Payload type.
//                                                             #_          // Recursive context.
//                                                             #_          // Labels introduced.
//                                                             #_          // The next kind of session.
//                                                             #read_sensor_resp_type // Type of the payload.
//                                                             "ReadMixingTankVolumeResp"
//                                                             (fun (mix_resp : Ty.proto_val read_sensor_resp_type) ->
//                                                               Ty.Choice master // Request from master.
//                                                                         d0     // To d0.
//                                                                         [
//                                                                           Ty.mkoption  
//                                                                             #_          // Number of participants.
//                                                                             #_          // Payload type.
//                                                                             #_          // Recursive context.
//                                                                             #_          // Labels introduced.
//                                                                             #_          // The next kind of session.
//                                                                             #read_sensor_req_type
//                                                                             "ReadTank0Req"
//                                                                             (fun (d0_req : Ty.proto_val read_sensor_req_type) -> 
//                                                                               Ty.Choice d0     // Reply from d0.
//                                                                                         master // Reply to master.
//                                                                                         [
//                                                                                           Ty.mkoption
//                                                                                             #_          // Number of participants.
//                                                                                             #_          // Payload type.
//                                                                                             #_          // Recursive context.
//                                                                                             #_          // Labels introduced.
//                                                                                             #_          // The next kind of session.
//                                                                                             #(resp_type_d0 st) // Type of the payload.
//                                                                                             "ReadTank0Resp"
//                                                                                             (fun (d0_resp : Ty.proto_val (resp_type_d0 st)) ->
//                                                                                               Ty.Choice master // Request from master.
//                                                                                                         d0     // To d1.
//                                                                                                         [
//                                                                                                           Ty.mkoption  
//                                                                                                             #_          // Number of participants.
//                                                                                                             #_          // Payload type.
//                                                                                                             #_          // Recursive context.
//                                                                                                             #_          // Labels introduced.
//                                                                                                             #_          // The next kind of session.
//                                                                                                             #read_sensor_req_type
//                                                                                                             "ReadTank1Req"
//                                                                                                             (fun (d1_req : Ty.proto_val read_sensor_req_type) -> 
//                                                                                                               Ty.Choice d1     // Reply from d1.
//                                                                                                                         master // Reply to master.
//                                                                                                                         [
//                                                                                                                           Ty.mkoption
//                                                                                                                           #_          // Number of participants.
//                                                                                                                           #_          // Payload type.
//                                                                                                                           #_          // Recursive context.
//                                                                                                                           #_          // Labels introduced.
//                                                                                                                           #_          // The next kind of session.
//                                                                                                                           #read_sensor_resp_type // Type of the payload.
//                                                                                                                           "ReadTank1Resp"
//                                                                                                                           (fun (d1_resp : Ty.proto_val read_sensor_resp_type) ->
//                                                                                                                             Ty.Choice master // Request from master.
//                                                                                                                                       v0     // To v0.
//                                                                                                                                       [
//                                                                                                                                         Ty.mkoption  
//                                                                                                                                         #_          // Number of participants.
//                                                                                                                                         #_          // Payload type.
//                                                                                                                                         #_          // Recursive context.
//                                                                                                                                         #_          // Labels introduced.
//                                                                                                                                         #_          // The next kind of session.
//                                                                                                                                         #ctl_req_type
//                                                                                                                                         "SetV0Req"
//                                                                                                                                         (fun (v0_req : Ty.proto_val ctl_req_type) ->
//                                                                                                                                           Ty.Choice 
//                                                                                                                                             v0     // Reply from v0.
//                                                                                                                                             master // Reply to master.
//                                                                                                                                             [
//                                                                                                                                               Ty.mkoption
//                                                                                                                                                 #_          // Number of participants.
//                                                                                                                                                 #_          // Payload type.
//                                                                                                                                                 #_          // Recursive context.
//                                                                                                                                                 #_          // Labels introduced.
//                                                                                                                                                 #_          // The next kind of session.
//                                                                                                                                                 #ctl_resp_type // Type of the payload.
//                                                                                                                                                 "SetV0Resp"
//                                                                                                                                                 (fun (v0_resp : Ty.proto_val ctl_resp_type) -> 
//                                                                                                                                                   Ty.Choice 
//                                                                                                                                                     master // Request from master.
//                                                                                                                                                     v1     // To v1.
//                                                                                                                                                     [
//                                                                                                                                                       Ty.mkoption  
//                                                                                                                                                         #_          // Number of participants.
//                                                                                                                                                         #_          // Payload type.
//                                                                                                                                                         #_          // Recursive context.
//                                                                                                                                                         #_          // Labels introduced.
//                                                                                                                                                         #_          // The next kind of session.
//                                                                                                                                                         #ctl_req_type
//                                                                                                                                                         "SetV1Req"
//                                                                                                                                                         (fun (v1_req : Ty.proto_val ctl_req_type) ->
//                                                                                                                                                           Ty.Choice 
//                                                                                                                                                             v1     // Reply from v1.
//                                                                                                                                                             master // Reply to master.
//                                                                                                                                                             [
//                                                                                                                                                               Ty.mkoption
//                                                                                                                                                                 #_          // Number of participants.
//                                                                                                                                                                 #_          // Payload type.
//                                                                                                                                                                 #_          // Recursive context.
//                                                                                                                                                                 #_          // Labels introduced.
//                                                                                                                                                                 #_          // The next kind of session.
//                                                                                                                                                                 #ctl_resp_type // Type of the payload.
//                                                                                                                                                                 "SetV1Resp"
//                                                                                                                                                                 (fun (v1_resp : Ty.proto_val ctl_resp_type) -> 
//                                                                                                                                                                   Ty.Choice 
//                                                                                                                                                                     master // Request from master.
//                                                                                                                                                                     p0     // To p0.
//                                                                                                                                                                     [
//                                                                                                                                                                       Ty.mkoption  
//                                                                                                                                                                         #_          // Number of participants.
//                                                                                                                                                                         #_          // Payload type.
//                                                                                                                                                                         #_          // Recursive context.
//                                                                                                                                                                         #_          // Labels introduced.
//                                                                                                                                                                         #_          // The next kind of session.
//                                                                                                                                                                         #(ctl_req_type_no_deadhead_no_dryrun v0_req d0_resp)
//                                                                                                                                                                         "SetP0Req"
//                                                                                                                                                                         (fun (p0_req : Ty.proto_val (ctl_req_type_no_deadhead_no_dryrun v0_req d0_resp)) ->
//                                                                                                                                                                           Ty.Choice 
//                                                                                                                                                                             p0     // Reply from p0.
//                                                                                                                                                                             master // Reply to master.
//                                                                                                                                                                             [
//                                                                                                                                                                               Ty.mkoption
//                                                                                                                                                                               #_          // Number of participants.
//                                                                                                                                                                               #_          // Payload type.
//                                                                                                                                                                               #_          // Recursive context.
//                                                                                                                                                                               #_          // Labels introduced.
//                                                                                                                                                                               #_          // The next kind of session.
//                                                                                                                                                                               #ctl_resp_type // Type of the payload.
//                                                                                                                                                                               "SetP0Resp"
//                                                                                                                                                                               (fun (p0_resp : Ty.proto_val ctl_resp_type) -> 
//                                                                                                                                                                                 Ty.Choice 
//                                                                                                                                                                                   master // Request from master.
//                                                                                                                                                                                   p1     // To p1.
//                                                                                                                                                                                   [
//                                                                                                                                                                                     Ty.mkoption  
//                                                                                                                                                                                       #_          // Number of participants.
//                                                                                                                                                                                       #_          // Payload type.
//                                                                                                                                                                                       #_          // Recursive context.
//                                                                                                                                                                                       #_          // Labels introduced.
//                                                                                                                                                                                       #_          // The next kind of session.
//                                                                                                                                                                                       #(ctl_req_type_no_deadhead_no_dryrun v1_req d1_resp)
//                                                                                                                                                                                       "SetP1Req"
//                                                                                                                                                                                       (fun (p1_req : Ty.proto_val (ctl_req_type_no_deadhead_no_dryrun v1_req d1_resp)) ->
//                                                                                                                                                                                         Ty.Choice 
//                                                                                                                                                                                           p1     // Reply from p1.
//                                                                                                                                                                                           master // Reply to master.
//                                                                                                                                                                                           [
//                                                                                                                                                                                             Ty.mkoption
//                                                                                                                                                                                               #_          // Number of participants.
//                                                                                                                                                                                               #_          // Payload type.
//                                                                                                                                                                                               #_          // Recursive context.
//                                                                                                                                                                                               #_          // Labels introduced.
//                                                                                                                                                                                               #_          // The next kind of session.
//                                                                                                                                                                                               #ctl_resp_type // Type of the payload.
//                                                                                                                                                                                               "SetP1Resp"
//                                                                                                                                                                                               (fun (p1_resp : Ty.proto_val ctl_resp_type) -> 
//                                                                                                                                                                                                 (Ty.Recur 0 st))
//                                                                                                                                                                                           ])
//                                                                                                                                                                                   ])
//                                                                                                                                                                           ])
//                                                                                                                                                                       ]
//                                                                                                                                                                   )
//                                                                                                                                                             ])
//                                                                                                                                                     ])
//                                                                                                                                             ])
//                                                                                                                                         ])
//                                                                                                                          ])
//                                                                                                         ])
//                                                                                         ])
//                                                                         ])
//                                               ])
//                     ]
//           )
// #pop-options


let rec map' (l : list 'a) (f : 'a -> option 'b) : option (list 'b) = 
  match l with 
  | [] -> Some []
  | x :: xs -> 
    let y' = f x in 
    let xs' = map' xs f in
    if Some? y' && Some? xs' then
      Some ((Some?.v y') :: (Some?.v xs'))
    else None

let modbus_msg_of_string (line : string) : option (user_type & string & nat & nat) =
  match S.split [' '] line with
  | [msg_name; from; to; address; data] -> 
    let data' = int_of_string data in
    let address' = int_of_string address in
    let from' = nat_of_string from in
    let to' = nat_of_string to in
    if isSome address' && isSome data' && isSome from' && isSome to' then
      let data' = Some?.v data' in
      let address' = Some?.v address' in 
      let from' = Some?.v from' in
      let to' = Some?.v to' in
      match msg_name with 
      | "ReadMixingTankVolumeReq" | "ReadTank0Req" | "ReadTank1Req"
        -> Some (ModbusMsg (ReadInputRegisterRequest {address=address'}), msg_name, from', to')
      | "ReadMixingTankVolumeResp" | "ReadTank0Resp" | "ReadTank1Resp"
        -> Some (ModbusMsg (ReadInputRegisterResponse {data=data'}), msg_name, from', to')
      | "SetV0Req" | "SetV1Req" | "SetP0Req" | "SetP1Req" -> 
        Some (ModbusMsg (WriteCoilRequest {address=address'; data=data'}), msg_name, from', to')
      | "SetV0Resp" | "SetV1Resp" | "SetP0Resp" | "SetP1Resp" ->
        Some (ModbusMsg (WriteCoilResponse {data=data'}), msg_name, from', to')
      | _ -> None
    else
      None
  | _ -> None

// Some test cases to validate this.
let _ = modbus_msg_of_string "ReadMixingTankVolumeReq 0 0 0 0"
