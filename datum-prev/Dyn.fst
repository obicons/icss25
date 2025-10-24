module Dyn

module L = FStar.List.Tot.Base
module Ty = Test2
module H = Hidden

open FStar.IO


let rec do_dynamic_type_checking (#nparticipants : nat)
                                 (#u : Type)
                                 (#l : list Ty.label)
                                 (#k : Ty.global_session_kind)
                                 (#rec_ctx : list (Ty.session_type u))
                                 (ctx : list (dtuple3 (list Ty.label)
                                        (fun _ -> list (Ty.session_type u))
                                        (fun l rec_ctx -> Ty.global_session u #nparticipants #l rec_ctx Ty.KindMu))
                                      { L.length ctx = L.length rec_ctx /\
                                      (forall (x : nat { x < L.length ctx}) . (L.index ctx x)._2 == Ty.drop rec_ctx (1 + x)) /\ 
                                      (forall (x : nat { x < L.length ctx }) . 
                                         (Ty.recursive_var_of_session #u #nparticipants #(L.index ctx x)._1 (L.index ctx x)._3) == (L.index rec_ctx x))})
                                 (s : Ty.global_session u #nparticipants #l rec_ctx k)
                                 (p : string -> option (u * string))
                                 : FStar.All.ML unit
    =
    let next_line = FStar.IO.read_line FStar.IO.stdin in 
    let ty' = p next_line in 
    if None? ty' then begin
      FStar.IO.print_string "false\n";
      do_dynamic_type_checking ctx s p
    end 
    else begin
      // TODO: Fix label.
      let (ty, label) = Some?.v ty' in
      let comm = (0, 0, label, (Mkdtuple2 Ty.StampUserType (Ty.UserType ty))) in
      let (ok, maybe_next_sess) = H.ml_of_hidden (Ty.comm_conforms #nparticipants #u #l #k #rec_ctx
                                                                   ctx comm s None) in
      if ok then begin
        let (| l', rec_ctx', k', ctx', s' |) = Some?.v maybe_next_sess in 
        FStar.IO.print_string "true\n";
        do_dynamic_type_checking ctx' s' p
      end 
      else 
        FStar.IO.print_string "false\n";
        do_dynamic_type_checking ctx s p
    end

let rec do_dynamic_type_checking_full (#nparticipants : nat)
                                      (#u : Type)
                                      (#l : list Ty.label)
                                      (#k : Ty.global_session_kind)
                                      (#rec_ctx : list (Ty.session_type u))
                                      (ctx : list (dtuple3 (list Ty.label)
                                           (fun _ -> list (Ty.session_type u))
                                           (fun l rec_ctx -> Ty.global_session u #nparticipants #l rec_ctx Ty.KindMu))
                                           { L.length ctx = L.length rec_ctx /\
                                           (forall (x : nat { x < L.length ctx}) . (L.index ctx x)._2 == Ty.drop rec_ctx (1 + x)) /\ 
                                           (forall (x : nat { x < L.length ctx }) . 
                                           (Ty.recursive_var_of_session #u #nparticipants #(L.index ctx x)._1 (L.index ctx x)._3) == (L.index rec_ctx x))})
                                      (s : Ty.global_session u #nparticipants #l rec_ctx k)
                                      (p : string -> option (u * string * nat * nat))
                                      : FStar.All.ML unit
    =
    let next_line = FStar.IO.read_line FStar.IO.stdin in 
    let ty' = p next_line in 
    if None? ty' then begin
      FStar.IO.print_string "false\n";
      do_dynamic_type_checking_full ctx s p
    end 
    else begin
      // TODO: Fix label.
      let (ty, label, from, to) = Some?.v ty' in
      let comm = (from, to, label, (Mkdtuple2 Ty.StampUserType (Ty.UserType ty))) in
      let (ok, maybe_next_sess) = H.ml_of_hidden (Ty.comm_conforms #nparticipants #u #l #k #rec_ctx
                                                                   ctx comm s None) in
      if ok then begin
        let (| l', rec_ctx', k', ctx', s' |) = Some?.v maybe_next_sess in 
        FStar.IO.print_string "true\n";
        do_dynamic_type_checking_full ctx' s' p
      end 
      else 
        FStar.IO.print_string "false\n";
        do_dynamic_type_checking_full ctx s p
    end

