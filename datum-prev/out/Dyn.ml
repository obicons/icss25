open Prims
let rec (do_dynamic_type_checking :
  Prims.nat ->
    unit ->
      Test2.label Prims.list ->
        Test2.global_session_kind ->
          Obj.t Test2.session_type Prims.list ->
            (Test2.label Prims.list, Obj.t Test2.session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session ->
                (Prims.string ->
                   (Obj.t * Prims.string) FStar_Pervasives_Native.option)
                  -> unit)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun s ->
                fun p ->
                  let next_line = FStar_IO.read_line FStar_IO.stdin in
                  let ty' = p next_line in
                  if FStar_Pervasives_Native.uu___is_None ty'
                  then
                    (FStar_IO.print_string "false\n";
                     do_dynamic_type_checking nparticipants () l k rec_ctx
                       ctx s p)
                  else
                    (let uu___1 =
                       FStar_Pervasives_Native.__proj__Some__item__v ty' in
                     match uu___1 with
                     | (ty, label) ->
                         let comm =
                           (Prims.int_zero, Prims.int_zero, label,
                             (Prims.Mkdtuple2
                                (Test2.StampUserType, (Test2.UserType ty)))) in
                         let uu___2 =
                           Hidden.ml_of_hidden
                             (Test2.comm_conforms nparticipants () l k
                                rec_ctx ctx comm s
                                FStar_Pervasives_Native.None) in
                         (match uu___2 with
                          | (ok, maybe_next_sess) ->
                              (if ok
                               then
                                 (let uu___4 =
                                    FStar_Pervasives_Native.__proj__Some__item__v
                                      maybe_next_sess in
                                  match uu___4 with
                                  | FStar_Pervasives.Mkdtuple5
                                      (l', rec_ctx', k', ctx', s') ->
                                      (FStar_IO.print_string "true\n";
                                       do_dynamic_type_checking nparticipants
                                         () l' k' rec_ctx' ctx' s' p))
                               else FStar_IO.print_string "false\n";
                               do_dynamic_type_checking nparticipants () l k
                                 rec_ctx ctx s p)))
let rec (do_dynamic_type_checking_full :
  Prims.nat ->
    unit ->
      Test2.label Prims.list ->
        Test2.global_session_kind ->
          Obj.t Test2.session_type Prims.list ->
            (Test2.label Prims.list, Obj.t Test2.session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) Test2.global_session ->
                (Prims.string ->
                   (Obj.t * Prims.string * Prims.nat * Prims.nat)
                     FStar_Pervasives_Native.option)
                  -> unit)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun s ->
                fun p ->
                  let next_line = FStar_IO.read_line FStar_IO.stdin in
                  let ty' = p next_line in
                  if FStar_Pervasives_Native.uu___is_None ty'
                  then
                    (FStar_IO.print_string "false\n";
                     do_dynamic_type_checking_full nparticipants () l k
                       rec_ctx ctx s p)
                  else
                    (let uu___1 =
                       FStar_Pervasives_Native.__proj__Some__item__v ty' in
                     match uu___1 with
                     | (ty, label, from, to1) ->
                         let comm =
                           (from, to1, label,
                             (Prims.Mkdtuple2
                                (Test2.StampUserType, (Test2.UserType ty)))) in
                         let uu___2 =
                           Hidden.ml_of_hidden
                             (Test2.comm_conforms nparticipants () l k
                                rec_ctx ctx comm s
                                FStar_Pervasives_Native.None) in
                         (match uu___2 with
                          | (ok, maybe_next_sess) ->
                              (if ok
                               then
                                 (let uu___4 =
                                    FStar_Pervasives_Native.__proj__Some__item__v
                                      maybe_next_sess in
                                  match uu___4 with
                                  | FStar_Pervasives.Mkdtuple5
                                      (l', rec_ctx', k', ctx', s') ->
                                      (FStar_IO.print_string "true\n";
                                       do_dynamic_type_checking_full
                                         nparticipants () l' k' rec_ctx' ctx'
                                         s' p))
                               else FStar_IO.print_string "false\n";
                               do_dynamic_type_checking_full nparticipants ()
                                 l k rec_ctx ctx s p)))
