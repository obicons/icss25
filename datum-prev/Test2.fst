module Test2

open FStar.Ghost
open FStar.List.Tot.Base
open FStar.Tactics.V2

module O = FStar.Option
module H = Hidden

type label = string

type global_session_kind =
  | KindChoice
  | KindMu
  | KindRecur
  | KindEnd

let rec no_duplicate_labels' (ls : list label) (seen : list label) : bool =
  match ls with 
  | [] -> true
  | l :: xs -> 
    (not (FStar.List.Tot.Base.mem l seen)) && no_duplicate_labels' xs (l :: seen)

let no_duplicate_labels #a #b #c (l : list (label * (dtuple4 (list label) a b c))) : bool = 
  let labels = FStar.List.Tot.Base.map (fun (x : label * (dtuple4 (list label) a b c)) -> x._1) l in
  let other_lists = FStar.List.Tot.Base.map (fun (x : label * (dtuple4 (list label) a b c)) -> x._2._1) l in
  let ls' = FStar.List.Tot.Base.fold_left (fun x y -> x @ y) labels other_lists in
  no_duplicate_labels' ls' []

let join_labels #a #b #c (l : list (label * (dtuple4 (list label) a b c))) : list label = 
  FStar.List.Tot.Base.fold_left 
    (fun (acc : list label) (x : label * (dtuple4 (list label) a b c)) -> 
      acc @ (x._1 :: x._2._1))
    []
    l

type env = (n : nat) -> option Type 

let extend (e : env) (t : Type) : env =
  fun (x : nat) -> 
    if x = 0 then Some t
    else e (x - 1)

let default_env (x : nat) : option Type = None

// Returns if candidate is a suffix of l
let rec suffix_of (candidate : list 'a) (l : list 'a) : prop = 
  match l with 
  | [] -> length candidate = 0
  | x :: xs -> 
    begin
      match candidate with 
      | [] -> true
      | x' :: xs' -> (x == x' /\ xs == xs') \/ suffix_of xs' xs
    end

type stamp = | StampInt | StampString | StampUnit | StampUserType

type prim_val (u : Type) : stamp -> Type = 
  | Int : (v : int) -> prim_val u StampInt
  | String : (v : string) -> prim_val u StampString
  | Unit : (v : unit) -> prim_val u StampUnit
  | UserType : (v : u) -> prim_val u StampUserType

noeq type session_type (u : Type) = 
  | PrimType : (s : stamp) -> session_type u
  | RefType : (#s : stamp) -> (f : prim_val u s -> H.hidden bool) -> session_type u

let get_stamp (#u : Type) (st : session_type u) : stamp = 
  match st with 
  | PrimType s -> s
  | RefType #_ #s _ -> s

let has_type' (#s : stamp) (#u : Type) (x : prim_val u s) (ty : session_type u) : H.hidden bool = 
  match ty with 
  | PrimType s' -> H.return (s = s')
  | RefType f -> if (s <> RefType?.s ty) then H.return false else f x 

type stamped_val (#u : Type) (ty : session_type u) =
  | Val : (#s : stamp) -> (v : prim_val u s {reveal (H.erased_of_hidden (has_type' v ty))}) -> stamped_val #u ty

let _ : stamped_val (PrimType StampInt) = Val (Int 42)

let _ : stamped_val (RefType (fun (x : prim_val unit StampInt) -> H.return (Int?.v x = 42))) = Val (Int 42)

unfold type proto_val (#u : Type) (ty : session_type u) = H.hidden (stamped_val ty)

noeq type global_session (u : Type) : (#nparticipants : nat) -> (#l : list label) -> (rec_contexts : list (session_type u)) -> (k : global_session_kind) -> Type = 
  | Choice :  (#nparticipants : nat) ->
              (#rec_contexts : list (session_type u)) ->
              (from : nat { from < nparticipants }) ->
              (to : nat { to < nparticipants }) ->
              (l : (list (label * (dtuple4 (list label)
                                           (fun _ -> global_session_kind)
                                           (fun _ _ -> (session_type u))
                                           (fun l k st -> proto_val st -> global_session u #nparticipants #l rec_contexts k)))) {no_duplicate_labels l}) ->  
              global_session u  #nparticipants #(normalize_term (join_labels l)) rec_contexts KindChoice
  | Mu : (#nparticipants : nat) ->
         (#l' : list label) -> 
         (#k' : global_session_kind{k' <> KindRecur}) ->
         (#rec_contexts : list (session_type u)) ->
         (st : (session_type u)) -> 
         (initial_val : (proto_val st)) -> 
         (body : proto_val st -> global_session u #nparticipants #l' (st :: rec_contexts) k') -> 
         global_session u  #nparticipants #l' rec_contexts KindMu
  | Recur : (#nparticipants : nat) -> 
            (#rec_contexts : list (session_type u)) -> 
            (level : nat{level < length rec_contexts}) -> 
            (x : proto_val (index rec_contexts level)) ->
            global_session u #nparticipants #[] rec_contexts KindRecur
  | End :  (#nparticipants : nat) -> (#rec_contexts : list (session_type u)) -> global_session u #nparticipants #[] rec_contexts KindEnd

unfold let mkoption (#nparticipants : nat)
             (#u : Type)
             (#rec_contexts : list (session_type u))
             (#l : list label)
             (#k : global_session_kind)
             (#ty : session_type u)
             (option_name : label)
             (body : (proto_val #u ty) -> global_session u #nparticipants #l rec_contexts k)
             : (label * 
                      (dtuple4 (list label) (fun _ -> global_session_kind) (fun _ _ -> (session_type u))
                               (fun l k st -> (proto_val #u st) -> global_session u #nparticipants #l rec_contexts k)))
    =
    option_name, Mkdtuple4 l k ty body

let valid_choices (#u : Type)
                  (#nparticipants : nat)
                  (#l : list label)
                  (#rec_contexts : list (session_type u))
                  (s : global_session u #nparticipants #l rec_contexts KindChoice)
                  : list label
    =
    match s with 
    | Choice _ _ l -> 
      List.Tot.Base.map
        (fun (x : (label * (dtuple4 (list label)
                                  (fun _ -> global_session_kind)
                                  (fun _ _ -> (session_type u))
                                  (fun l k st -> proto_val st -> global_session u #nparticipants #l rec_contexts k)))) -> 
           x._1) l

let from_choice   (#u : Type)
                  (#nparticipants : nat)
                  (#l : list label)
                  (#rec_contexts : list (session_type u))
                  (s : global_session u #nparticipants #l rec_contexts KindChoice)
                  : nat
    =
    match s with 
    | Choice from _ _ -> from

let to_choice   (#u : Type)
                  (#nparticipants : nat)
                  (#l : list label)
                  (#rec_contexts : list (session_type u))
                  (s : global_session u #nparticipants #l rec_contexts KindChoice)
                  : nat
    =
    match s with 
    | Choice _ to _ -> to


unfold let recursive_var_of_session 
  (#u : Type)
  (#nparticipants : nat)
  (#l : list label)
  (#rec_contexts : list (session_type u)) 
  (s : global_session u #nparticipants #l rec_contexts KindMu) : session_type u = 
  match s with 
  | Mu ty _ _ -> ty

let _ = Choice #unit #2 #[] 0 1 [
    mkoption "foo" (fun (_ : (proto_val (PrimType StampInt))) -> End);
]

[@@expect_failure]
let _ = Choice #unit #2 #[] 0 1 [
    mkoption "foo" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "foo" (fun (_ : proto_val (PrimType StampInt)) -> End);
]

let _ = Choice #unit #2 #[] 0 1 [
    mkoption "foo" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "bar" (fun (_ : proto_val (PrimType StampInt)) -> End);
]

let _ = Choice #unit #2 #[] 0 1 [
    mkoption "foo" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "bar" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "buzz" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "dog" (fun (_ : proto_val (PrimType StampInt)) -> End);
]

#push-options "--fuel 10"
let _ = Choice #unit #2 #[] 0 1 [
    mkoption "foo" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "bar" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "buzz" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "dog" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "foo'" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "bar'" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "buzz'" (fun (_ : proto_val (PrimType StampInt)) -> End);
    mkoption "dog'" (fun (_ : proto_val (PrimType StampInt)) -> End);
]
#pop-options

let even (x : int) : bool = x % 2 = 0
let odd (x : int) : bool = x % 2 <> 0

let m = Choice #unit #2 #[] 0 1 [
  mkoption "foo" (fun (x : proto_val (PrimType StampInt)) -> (Mu (PrimType StampInt) x (fun _ -> End)));
]

[@@expect_failure]
let m' = Choice #unit #2 #[] 0 1 [
  mkoption "foo" (fun (x : proto_val (PrimType StampInt)) -> (Mu (PrimType StampString) x (fun _ -> End)));
]

let remove_refinement_from_type (#u : Type) (ty : session_type u{RefType? ty}) : session_type u =
  PrimType (RefType?.s ty)

let remove_refinement (#st : stamp)
                      (#u : Type)
                      (#ty : session_type u{RefType? ty && RefType?.s ty = st})
                      (x : stamped_val ty)
                      : stamped_val (remove_refinement_from_type ty) =
    match x with
    | Val v -> Val v


let m2 = Choice #unit #2 #[] 0 1 [
  mkoption "foo" 
           (fun (x : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> H.return (even (Int?.v x))))) -> 
             (Mu (PrimType StampInt) (H.lift (remove_refinement #StampInt #unit) x)
             (fun _ -> End)));
]

let m2' = Choice #unit #2 #[] 0 1 [
  mkoption "foo"
           (fun (x : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> H.return (even (Int?.v x))))) -> 
             (Mu (RefType (fun (x : (prim_val unit StampInt)) -> (H.return (odd (Int?.v x)))))
                 (H.lift (fun x' -> (Val (Int ((Int?.v (Val?.v x')) + 1)))) x)
                 (fun _ -> End)));
]

let m3 = Choice #unit #2 #[] 0 1 [
  mkoption "foo"
           (fun (x : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> H.return (even (Int?.v x))))) ->
             (Mu (RefType (fun (x : (prim_val unit StampInt)) -> H.return (odd (Int?.v x))))
                 (H.lift (fun x' -> (Val (Int ((Int?.v (Val?.v x')) + 1)))) x)
                 (fun (x' : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> H.return (odd (Int?.v x))))) -> 
                   (Mu (RefType (fun (x : (prim_val unit StampInt)) -> H.return (even (Int?.v x))))
                   (H.lift (fun x'' -> (Val (Int ((Int?.v (Val?.v x'')) + 1)))) x')
                   (fun _ -> End)))));
]

[@@expect_failure]
let m3' = Choice #unit #2 #[] 0 1 [
  (
    "foo",
    Mkdtuple4 
      []
      KindMu 
      (RefType (fun (x : (prim_val unit StampInt)) -> H.return (even (Int?.v x))))
      (fun (x : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> (H.return (even (Int?.v x)))))) ->
        if even (Int?.v (Val?.v x)) then
          (Mu (RefType (fun (x : (prim_val unit StampInt)) -> odd (Int?.v x)))
              (Val (Int ((Int?.v (Val?.v x)) + 1)))
              (fun (x' : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> odd (Int?.v x)))) -> 
                (Mu (RefType (fun (x : (prim_val unit StampInt)) -> even (Int?.v x)))
                    (H.lift (fun x'' -> (Val (Int ((Int?.v (Val?.v x'')) + 1)))) x')
                    (fun _ -> End))))
        else
          (Mu (RefType (fun (x : (prim_val unit StampInt)) -> odd (Int?.v x)))
              (Val (Int ((Int?.v (Val?.v x)) + 1)))
              (fun (x' : proto_val (RefType (fun (x : (prim_val unit StampInt)) -> odd (Int?.v x)))) -> 
                (Mu (RefType (fun (x : (prim_val unit StampInt)) -> even (Int?.v x)))
                    (H.lift (fun x'' -> (Val (Int ((Int?.v (Val?.v x'')) + 1)))) x')
                    (fun _ -> End)))))
  );
]

type communication (u : Type) = (nat * nat * label * (dtuple2 stamp (fun st -> prim_val u st)))
type trace (u : Type) = list (communication u)

let lemma_no_duplicate_labels_tail #a #b #c 
                              (x : (label * (dtuple4 (list label) a b c)))
                              (xs : (list (label * (dtuple4 (list label) a b c))){ no_duplicate_labels (x :: xs) })
  : Lemma (ensures (no_duplicate_labels xs))
  = 
  admit ()

let rec comm_is_choice (#nparticipants : nat)
                       (#u : Type)
                       (rec_contexts : list (session_type u))
                       (comm : communication u)
                       (l : (list (label * (dtuple4 (list label)
                                                (fun _ -> global_session_kind)
                                                (fun _ _ -> session_type u) 
                                                (fun l k ty -> (proto_val ty) -> global_session u #nparticipants #l rec_contexts k)))) {no_duplicate_labels l})
    : H.hidden bool  =
    match l with 
    | [] -> H.return false
    | (label, Mkdtuple4 k' l' ty fn) :: xs -> 
      if comm._3 = label then 
        H.bind (has_type' comm._4._2 ty) (fun b -> if b then H.return true else (lemma_no_duplicate_labels_tail (label, Mkdtuple4 k' l' ty fn) xs; comm_is_choice rec_contexts comm xs))
      else 
        (lemma_no_duplicate_labels_tail (label, Mkdtuple4 k' l' ty fn) xs; comm_is_choice rec_contexts comm xs)

let cc1 = assert_norm ((comm_is_choice #2 [] (0, 1, "foo", Mkdtuple2 StampInt (Int #unit 42)) []) == H.return false)
let cc2 = assert_norm ((comm_is_choice #2 [] (0, 1, "foo", Mkdtuple2 StampInt (Int #unit 42)) 
                                       [("foo", Mkdtuple4 [] KindEnd (PrimType StampInt) (fun _ -> End))]) == H.return true)

let cc3 = assert_norm ((comm_is_choice #2 [] (0, 1, "foo", Mkdtuple2 StampInt (Int #unit 42))
                                        [("foo", Mkdtuple4 [] KindEnd (PrimType StampUnit) (fun _ -> End))]) == H.return false)

let cc4 = assert_norm ((comm_is_choice #2 [] (0, 1, "foo", Mkdtuple2 StampInt (Int #unit 42))
                                     [("foo", Mkdtuple4 [] KindEnd (RefType (fun (x : prim_val unit StampInt) -> H.return (Int?.v x <> 42))) (fun _ -> End))]) == H.return false)

let cc5 = assert_norm ((comm_is_choice #2 [] (0, 1, "foo", Mkdtuple2 StampInt (Int #unit 42))
                      [("foo", Mkdtuple4 [] KindEnd (RefType (fun (x : prim_val unit StampInt) -> H.return (Int?.v x = 42))) (fun _ -> End))]) == H.return true) 

let rec matching_choice
    (#nparticipants : nat)
    (#u : Type)
    (rec_contexts : list (session_type u))
    (comm_label : label)
    (l : (list (label * (dtuple4 (list label)
                                 (fun _ -> global_session_kind)
                                 (fun _ _ -> session_type u)
                                 (fun l k ty  -> proto_val ty -> global_session u #nparticipants #l rec_contexts k)))){no_duplicate_labels l})
    : option (label * (dtuple4 (list label) 
                               (fun _ -> global_session_kind)
                               (fun _ _ -> session_type u)
                               (fun l k ty -> proto_val ty -> global_session u #nparticipants #l rec_contexts k)))
    =
    match l with 
    | [] -> None
    | (label, (Mkdtuple4 l k t fn)) :: xs ->
      if label = comm_label then Some (label, Mkdtuple4 l k t fn)
      else (
        lemma_no_duplicate_labels_tail (label, (Mkdtuple4 l k t fn)) xs;
        matching_choice #nparticipants rec_contexts comm_label xs
      )

let rec drop #t (l : list t) (n : nat { n <= length l }) : (r : list t {  length r = length l - n }) =
  match n with
  | 0 -> l
  | _ -> drop (tl l) (n - 1)

// let rec next_sess
//   (#nparticipants : nat) 
//   (#u : Type)
//   (#l : list label)
//   (#k : global_session_kind)
//   (#rec_ctx : list (session_type u))
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type u))
//                        (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) { length ctx = length rec_ctx })
//   (s : global_session u #nparticipants #l rec_ctx k)
//   :
//   Tot (dtuple5 (k : global_session_kind {k <> KindMu && k <> KindRecur})
//                (fun _ -> list label)
//                (fun _ _  -> list (session_type u))
//                (fun _ _ rec_ctx -> 
//                  (ctx : list (dtuple3 (list label)
//                                       (fun _ -> list (session_type u))
//                                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) { length ctx = length rec_ctx }))
//                (fun k l rec_ctx _ -> global_session u #nparticipants #l rec_ctx k))
//       (decreases s)
//   =
//   match s with 
//   | Choice _ _ _ -> (Mkdtuple5 k l rec_ctx ctx s)
//   | Mu ty init and_then -> (next_sess ((Mkdtuple3 l rec_ctx s) :: ctx) (and_then init))
//   | End ->  (Mkdtuple5 KindEnd [] rec_ctx ctx s)
//   | Recur level x -> 
//     let ref_sess = index ctx level in
//     let l1 = length (drop ctx (1 + level)) in 
//     let l2 = length ref_sess._2 in 
//     // The contexsts have the same length.
//     // We maintain this invariant.
//     // Not quite sure how to prove this. 
//     assert (l1 = l2) by (tadmit ()); // TODO: Fix.
//     // Okay. This function terminates because every recursive protocol has to do something before recursing.
//     // So, eventually, we will reach something other than a Recur. 
//     // Not sure how to prove this.
//     assert (ref_sess._3 << s) by (tadmit ());
//     next_sess (drop ctx (1 + level)) ref_sess._3

(* 
   This is a nice trick.
   `next_sess_no_recur` terminates because we constantly make the protocol smaller. 
   Eventually, we'll get to a non-Mu type-constructor.
   When that happens, we know it's not a Recur, because Mu cannot have a Recur as a child.

   Meanwhile, `next_sess` terminates because the only recursion decreases the size of the 
   recursive context.
*)

unfold let init_type
  (#nparticipants : nat) 
  (#u : Type)
  (#l : list label)
  (#k : global_session_kind)
  (#rec_ctx : list (session_type u))
  (s : global_session u #nparticipants #l rec_ctx k) : Type =
    if k = KindMu then proto_val (recursive_var_of_session #u #nparticipants #l #rec_ctx s)
    else unit

// TODO: Make this more robust.
#push-options "--split_queries always --fuel 100  --z3smtopt '(set-option :smt.random_seed 0)'"
let rec next_sess_no_recur (#nparticipants : nat)
                           (#u : Type)
                           (#l : list label)
                           (#k : global_session_kind{k <> KindRecur})
                           (#rec_ctx : list (session_type u))
                           (ctx : list (dtuple3 (list label)
                                                (fun _ -> list (session_type u))
                                                (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                                       { length ctx = length rec_ctx /\ 
                                         (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                         (forall (x : nat { x < length ctx }) . 
                                           (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
                           (s : global_session u #nparticipants #l rec_ctx k)
                           (rec_init : option (init_type s))
                           : Tot (dtuple5 (k : global_session_kind {k <> KindMu && k <> KindRecur})
                                          (fun _ -> list label)
                                          (fun _ _  -> list (session_type u))
                                          (fun _ _ rec_ctx -> 
                                            (ctx : list (dtuple3 (list label)
                                                                 (fun _ -> list (session_type u))
                                                                 (fun l rec_ctx -> 
                                                                   global_session u #nparticipants #l rec_ctx KindMu)) 
                                                   { length ctx = length rec_ctx /\  
                                                     (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
                                                     (forall (x : nat { x < length ctx }) . 
                                                     (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) ) }))
                                          (fun k l rec_ctx _ -> 
                                            global_session u #nparticipants #l rec_ctx k)) (decreases s) =
    match s with 
    | Choice _ _ _ -> Mkdtuple5 KindChoice l rec_ctx ctx s
    | End -> Mkdtuple5 KindEnd [] rec_ctx ctx s
    | Mu ty init and_then -> 
      let new_ctx = (Mkdtuple3 l rec_ctx s) :: ctx in
      assert (length (ty :: rec_ctx) == length ((Mkdtuple3 l rec_ctx s) :: ctx));
      assert_norm (forall (x : nat { x < length new_ctx }) . length (index new_ctx x)._2 = length new_ctx - x - 1);
      assert_norm (forall (x: nat{x < length new_ctx}). Mkdtuple3?._2 (index new_ctx x) == drop (ty :: rec_ctx) (1 + x));
      assert_norm ((forall (x : nat { x < length new_ctx }) . 
                 (recursive_var_of_session #u #nparticipants #(index new_ctx x)._1 (index new_ctx x)._3) == (index (ty :: rec_ctx) x) ));
      next_sess_no_recur #_ #_ #_ #_ #(ty :: rec_ctx) new_ctx (and_then (if Some? rec_init then (Some?.v rec_init) else init)) None
#pop-options

let rec lemma_drop_preserves_trace_soundness 
  (#nparticipants : nat) 
  (#u : Type)
  (#rec_ctx : list (session_type u))
  (ctx : list (dtuple3 (list label)
                       (fun _ -> list (session_type u))
                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
              { length ctx = length rec_ctx /\ 
                (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
                (forall (x : nat { x < length ctx }) . 
                  (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x)) })
  (n : nat { n <= length rec_ctx })
  : Lemma (ensures (forall (x : nat { x < length (drop ctx n)}) . (index (drop ctx n) x)._2 == drop (drop rec_ctx n) (1 + x)) /\ 
                   (forall (x : nat { x < length (drop ctx n) }) . 
                   (recursive_var_of_session #u #nparticipants #(index (drop ctx n) x)._1 (index (drop ctx n) x)._3) == (index (drop rec_ctx n) x) ))
  = admit ()

let rec next_sess
  (#nparticipants : nat) 
  (#u : Type)
  (#l : list label)
  (#k : global_session_kind)
  (#rec_ctx : list (session_type u))
  (ctx : list (dtuple3 (list label)
                       (fun _ -> list (session_type u))
                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
              { length ctx = length rec_ctx /\ 
                (forall (x : nat { x < length ctx }) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
                (forall (x : nat { x < length ctx }) . 
                  (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
  (s : global_session u #nparticipants #l rec_ctx k)
  (init : option (init_type s))
  :
  Tot (dtuple5 (k : global_session_kind {k <> KindMu && k <> KindRecur})
               (fun _ -> list label)
               (fun _ _  -> list (session_type u))
               (fun _ _ rec_ctx -> 
                 (ctx : list (dtuple3 (list label)
                                      (fun _ -> list (session_type u))
                                      (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) 
                             { length ctx = length rec_ctx /\
                               (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
                               (forall (x : nat { x < length ctx }) . 
                                 (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )}))
               (fun k l rec_ctx _ -> global_session u #nparticipants #l rec_ctx k))
      (decreases (length ctx))
  =
  match s with 
  | Choice _ _ _ | Mu _ _ _ | End -> next_sess_no_recur ctx s init
  | Recur level x -> 
    let ref_sess = index ctx level in
    let new_ctx = drop ctx (1 + level) in
    let rec_ctx' = ref_sess._2 in 
    lemma_drop_preserves_trace_soundness #_ #_ #rec_ctx ctx (1 + level);
    next_sess new_ctx ref_sess._3 (Some x)

let apply_to_val (s : stamp)
                 (u : Type)
                 (ty : session_type u) 
                 (nparticipants : nat) 
                 (l : list label)
                 (k : global_session_kind)
                 (rec_ctx : list (session_type u))
                 (fn : proto_val ty -> global_session u  #nparticipants #l rec_ctx k) 
                 (x : prim_val u s{has_type' x ty == H.return true}) : global_session u #nparticipants #l rec_ctx k
    =
    match ty with
    | PrimType _ -> fn (H.return (Val x))
    | RefType _ -> fn (H.return (Val x))

#push-options "--split_queries always"
let comm_conforms (#nparticipants : nat) 
                  (#u : Type)
                  (#l : list label)
                  (#k : global_session_kind)
                  (#rec_ctx : list (session_type u))
                  (ctx : list (dtuple3 (list label)
                                       (fun _ -> list (session_type u))
                                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                                  { length ctx = length rec_ctx /\
                                    (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                    (forall (x : nat { x < length ctx }) . 
                                      (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
                  (comm : communication u)
                  (s : global_session u #nparticipants #l rec_ctx k)
                  (init : option (init_type s))
                  :
                  H.hidden (r : (bool * option (dtuple5 (list label) 
                                                        (fun _ -> list (session_type u))
                                                        (fun _ _ -> global_session_kind)
                                                        (fun _ rec_ctx _ -> (ctx : list (dtuple3 (list label)
                                                                                       (fun _ -> list (session_type u))
                                                                                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                                                                         { length ctx = length rec_ctx /\
                                                                           (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                                                           (forall (x : nat { x < length ctx }) . 
                                                                           (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) ==
                                                                             (index rec_ctx x) )}))
                                                        (fun l' rec_ctx' k' _ -> global_session u #nparticipants #l' rec_ctx' k')))
                                               {r._1 ==> Some? r._2})
                  =
      let (Mkdtuple5 _ _ rec_ctx' ctx' s') = next_sess #nparticipants #u #l #k #rec_ctx ctx s init in
      match s' with
      | Choice from to labels -> 
        if from <> comm._1 || to <> comm._2 then
          let ctxs = Choice?.rec_contexts s' in
          let c = matching_choice #(Choice?.nparticipants s') #u (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
          if Some? c then
            H.bind (has_type' (comm._4._2) ((Some?.v c)._2._3))
                   (fun b -> if b then  (
                             H.return ((true, (Some ((Mkdtuple5 (Some?.v c)._2._1
                                                                rec_ctx' 
                                                                (Some?.v c)._2._2 
                                                                ctx'
                                                                (apply_to_val comm._4._1
                                                                              u
                                                                              (Some?.v c)._2._3
                                                                              nparticipants 
                                                                              (Some?.v c)._2._1
                                                                              (Some?.v c)._2._2
                                                                              rec_ctx'
                                                                              (Some?.v c)._2._4 comm._4._2)) <: 
                                                                              (dtuple5 (list label) 
                                                                                (fun _ -> list (session_type u))
                                                                                (fun _ _ -> global_session_kind)
                                                                                (fun _ rec_ctx _ -> (ctx : list (dtuple3 (list label)
                                                                                                                      (fun _ -> list (session_type u))
                                                                                                                      (fun l rec_ctx -> global_session
                                                                                                                                     u
                                                                                                                                     #nparticipants
                                                                                                                                     #l
                                                                                                                                     rec_ctx
                                                                                                                                     KindMu))
                                                                              { length ctx = length rec_ctx /\
                                                                              (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                                                              (forall (x : nat { x < length ctx }) . 
                                                                              (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) ==
                                                                              (index rec_ctx x) )}))
                                                                                (fun l' rec_ctx' k' _ -> global_session u #nparticipants #l' rec_ctx' k')))))
                                              <:
                                              (r : (bool * option (dtuple5 (list label) 
                                                                           (fun _ -> list (session_type u))
                                                                           (fun _ _ -> global_session_kind)
                                                                           (fun _ rec_ctx _ -> (ctx : list (dtuple3 (list label)
                                                                                            (fun _ -> list (session_type u))
                                                                                            (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                                                                           { length ctx = length rec_ctx /\
                                                                             (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                                                             (forall (x : nat { x < length ctx }) . 
                                                                             (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) ==
                                                                               (index rec_ctx x) )}))
                                                                  (fun l' rec_ctx' k' _ -> global_session u #nparticipants #l' rec_ctx' k')))
                                                         {r._1 ==> Some? r._2})))
                        
                          else  H.return ((false, None) <: (r : (bool * option (dtuple5 (list label)
                                                                                        (fun _ -> list (session_type u))
                                                                                        (fun _ _ -> global_session_kind)
                                                                                        (fun _ rec_ctx _ -> (ctx : list (dtuple3 (list label)
                                                                                                                     (fun _ -> list (session_type u))
                                                                                                                     (fun l rec_ctx -> global_session
                                                                                                                                    u
                                                                                                                                    #nparticipants
                                                                                                                                    #l
                                                                                                                                    rec_ctx
                                                                                                                                    KindMu))
                                                                               { length ctx = length rec_ctx /\
                                                                               (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                                                               (forall (x : nat { x < length ctx }) . 
                                                                               (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) ==
                                                                               (index rec_ctx x) )}))
                                                                                              (fun l' rec_ctx' k' _ -> global_session u #nparticipants #l' rec_ctx' k')))
                                                  {r._1 ==> Some? r._2})))
          else
            H.return (false, None)
        else
          H.return (false, None)
      | End -> H.return (false, None)
      | otherwise -> H.return (false, None)
#pop-options

let rec trace_conforms (#nparticipants : nat) 
                       (#u : Type)
                       (#l : list label)
                       (#k : global_session_kind)
                       (#rec_ctx : list (session_type u))
                       (ctx : list (dtuple3 (list label)
                                            (fun _ -> list (session_type u))
                                            (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) 
                                   { length ctx = length rec_ctx /\
                                     (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                                     (forall (x : nat { x < length ctx }) . 
                                       (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
                   (tr : trace u)
                   (s : global_session u #nparticipants #l rec_ctx k)
                   (init : option (init_type s))
                   :
                   Tot (H.hidden bool) (decreases (List.Tot.Base.length tr))
                   =
    match tr with 
    | [] -> H.return true
    | comm :: coms -> 
      let (Mkdtuple5 _ _ rec_ctx' ctx' s')  = next_sess #nparticipants #u #l #k #rec_ctx ctx s init in
      match s' with
      | Choice _ _ labels -> 
        let ctxs = Choice?.rec_contexts s' in
        let c = matching_choice #(Choice?.nparticipants s') #u (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
        if Some? c then
          H.bind (has_type' (comm._4._2) ((Some?.v c)._2._3))
                 (fun b -> if b then  (
                           trace_conforms #nparticipants 
                                          #u 
                                          #_ 
                                          #_ 
                                          #ctxs
                                          ctx' 
                                          coms
                                          (apply_to_val comm._4._1 u (Some?.v c)._2._3 nparticipants (Some?.v c)._2._1 (Some?.v c)._2._2
                                                        rec_ctx'
                                                        (Some?.v c)._2._4 comm._4._2) None)
                        else H.return false)
        else
          H.return false
      | End -> H.return false
      | otherwise -> H.return false

let lemma_trace_conformance_implies_valid_choice 
        (#nparticipants : nat) 
        (#u : Type)
        (#l : list label)
        (#rec_ctx : list (session_type u))
        (ctx : list (dtuple3 (list label)
                             (fun _ -> list (session_type u))
                             (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                    { length ctx = length rec_ctx /\
                      (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
                      (forall (x : nat { x < length ctx }) . 
                                 (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x)) })
        (tr : trace u { FStar.List.Tot.Base.length tr > 0 })
        (s : global_session u #nparticipants #l rec_ctx KindChoice)
        (init : option (init_type s))
        (pf : squash (trace_conforms ctx tr s init == H.return true))
        : Lemma (ensures FStar.List.Tot.Base.mem (hd tr)._3 (valid_choices s) /\ 
                         (hd tr)._1 = (from_choice s) /\
                         (hd tr)._2 = (to_choice s)) = 
    admit ()

let lemma_trace_conformance_mu_implies_next_sess_conformance 
    (#nparticipants : nat) 
    (#u : Type)
    (#l : list label)
    (#rec_ctx : list (session_type u))
    (ctx : list (dtuple3 (list label)
                         (fun _ -> list (session_type u))
                         (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
                { length ctx = length rec_ctx /\
                  (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
                  (forall (x : nat { x < length ctx }) . 
                                 (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x)) })
    (tr : trace u { FStar.List.Tot.Base.length tr > 0 })
    (s : global_session u #nparticipants #l rec_ctx KindMu)
    (init : option (init_type s))
    (pf : squash (trace_conforms ctx tr s init == H.return true))
    : Lemma (ensures (let Mkdtuple5 k' l' rec_ctx' ctx' s' = next_sess ctx s init in 
                          trace_conforms ctx' tr s' None == H.return true)) = ()

#push-options "--fuel 100"
let r' =   trace_conforms
    []
    [(0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
    (Choice #unit #2 #[] 0 1 [
      mkoption "hello" (fun (_ : proto_val (PrimType StampString)) -> End);
     ])
     None
#pop-options

let tc1 = assert_norm (
  trace_conforms
    []
    [(0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
    (Choice #unit #2 #[] 0 1 [
      mkoption "hello" (fun (_ : proto_val (PrimType StampString)) -> End);
     ])
     None
  == 
  H.return true
)

let tc2 = assert_norm (
  (trace_conforms
    []
    [(0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
    (Choice #unit #2 #[] 0 1 [mkoption "hello" (fun (_ : proto_val (PrimType StampInt)) -> End)])    
    None
    )
    ==
    H.return false
)

let tc3 = assert_norm (
  trace_conforms
    []
    [(0, 1, "hello", (Mkdtuple2 StampInt (Int 42)))]
    (Choice #unit #2 #[] 0 1 [
      mkoption "hello" (fun (_ : proto_val (RefType (fun (x : prim_val unit StampInt) -> H.return ((Int?.v x) = 42)))) -> End);
    ])
    None
    ==
    H.return true
)

let tc4 = assert_norm (
  (trace_conforms
    []
    [(0, 1, "hello", (Mkdtuple2 StampInt (Int 43)))]
    (Choice #unit #2 #[] 0 1 [
      mkoption "hello" (fun (_ : proto_val (RefType (fun (x : prim_val unit StampInt) -> H.return (even (Int?.v x))))) -> End);
    ])
    None
    )
    ==
    H.return false
)

let tc5 = assert_norm (
  trace_conforms 
  []
  []
  (Mu #unit #2 #[] #KindEnd #[] (PrimType StampInt) (H.return (Val (Int 42)))
    (fun _ -> End))
  None
  ==
  H.return true
)

let tc6 = assert_norm (
  trace_conforms 
  []
  [(0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
  (Mu #unit #2 #_ #_ #[] (PrimType StampInt) (H.return (Val (Int 42 )))
    (fun _ -> 
      (Choice #_ #2 #[(PrimType StampInt)] 0 1 [
        mkoption "hello" (fun (_ : proto_val (PrimType StampString)) -> End)
      ])))
  None
  ==
  H.return true
)

let tc7 = assert_norm (
  trace_conforms 
  []
  [(0, 1, "hello", (Mkdtuple2 StampString (String "world"))); (0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
  (Mu #unit #2 #_ #_ #[] (PrimType StampInt) (H.return (Val (Int 42)))
    (fun _ -> 
      (Choice #_ #2 #[(PrimType StampInt)] 0 1 [
        mkoption "hello" (fun (_ : proto_val (PrimType StampString)) -> (Recur 0 (H.return (Val (Int 42)))))
      ])))
  None
  == 
  H.return true
)

let tc7' = assert_norm (
  trace_conforms 
  []
  [(0, 1, "hello", (Mkdtuple2 StampString (String "world"))); (0, 1, "hello", (Mkdtuple2 StampString (String "world")))]
  (Mu #unit #2 #_ #_ #[] (PrimType StampInt) (H.return (Val (Int 0)))
    (fun x -> 
      (Choice #_ #2 #[(PrimType StampInt)] 0 1 [
        mkoption "hello" (fun (_ : proto_val (PrimType StampString)) ->
          (Recur 0 (H.bind x (fun x' -> (H.return (Val (Int (((Int?.v (Val?.v x')) + 1)))))))))
      ])))
  None
  == 
  H.return true
)

// type warehouse_piece = | Red | White | Blue

// type warehouse_state (cap : nat) = 
//   | State : (red : nat {red <= cap}) -> (white : nat { red + white <= cap }) -> (blue : nat { red + white + blue <= cap }) -> warehouse_state cap

// let bays : nat = 9

// let warehouse_full (#cap : nat) (w : warehouse_state cap) : bool = 
//   w.red + w.white + w.blue <= cap

// let store (#cap : nat) (w : warehouse_state cap { ~ (warehouse_full w) }) (piece : warehouse_piece) : Tot (warehouse_state cap) =
//   match piece with 
//   | Red -> { w with red = w.red + 1 }
//   | White -> { w with white = w.white + 1 }
//   | Blue -> { w with blue = w.blue + 1 }

// let has_piece (#cap : nat) (w : warehouse_state cap) (piece : warehouse_piece) : bool = 
//   match piece with
//   | Red -> w.red > 0
//   | Blue -> w.blue > 0
//   | White -> w.white > 0

// let retrieve (#cap : nat) (piece : warehouse_piece) (w : warehouse_state cap { has_piece w piece }) : warehouse_state cap = 
//   match piece with 
//   | Red -> { w with red = w.red - 1 }
//   | White -> { w with white = w.white - 1 }
//   | Blue -> { w with blue = w.blue - 1 }

// type warehouse_types = 
//   | Piece : (v : warehouse_piece) -> warehouse_types
//   | WSt : (v : warehouse_state bays) -> warehouse_types

// let msg_set = ["StoreRequest"; "FullResponse"; "WillStore"; "DoStore"; "DidStore"; "RetrieveRequest"; "NoPieceResponse"; "WillRetrieve"; "DoRetrieve"; "DidRetrieve"]

// let is_wst (x : prim_val warehouse_types StampUserType) : bool = UserType? x && (WSt? (UserType?.v x))
// let is_warehouse_piece (x : prim_val warehouse_types StampUserType) : bool = UserType? x && (Piece? (UserType?.v x))

// let get_state (#ty : session_type warehouse_types)
//               (x : stamped_val #warehouse_types ty)
//               (#pf : squash ((UserType? (Val?.v x)) && (WSt? (UserType?.v (Val?.v x)))))
//               : warehouse_state bays = 
//     (WSt?.v (UserType?.v (Val?.v x)))
// let get_piece (#ty : session_type warehouse_types)
//               (x : stamped_val #warehouse_types ty)
//               (#pf : squash ((UserType? (Val?.v x)) && (Piece? (UserType?.v (Val?.v x)))))
//               : warehouse_piece = 
//     (Piece?.v (UserType?.v (Val?.v x)))

// #push-options "--fuel 20 --split_queries always"
// let hbw_spec = 
//   Mu #warehouse_types #3 (RefType is_wst) (Val (UserType (WSt (State 0 0 0))))
//     (fun (warehouse : proto_val (RefType is_wst)) -> 
//       Choice 0 1 [
//         (mkoption
//           "StoreRequest"
//           (fun (piece : proto_val (RefType is_warehouse_piece)) -> 
//             Choice #_ #_ #[RefType is_wst] 1 0 [
//               (mkoption "FullResponse"
//                         (fun (_ : (proto_val (RefType (fun (x : (prim_val _ StampUnit)) -> warehouse_full #bays (get_state warehouse))))) -> 
//                           (Recur 0 warehouse)));
//               (mkoption "WillStore"
//                         (fun (pf : proto_val (RefType (fun (x : (prim_val _ StampUnit)) -> not (warehouse_full #bays (get_state warehouse))))) -> 
//                             Choice 1 2 [
//                               mkoption "DoStore" 
//                                         (fun (_ : proto_val (RefType is_warehouse_piece)) -> Choice 1 0 [
//                                                mkoption "DidStore" 
//                                                 (fun (_ : proto_val (PrimType StampUnit)) ->
//                                                   (Unit?.v (Val?.v pf));
//                                                   (Recur 0 (Val (UserType (WSt (store (get_state warehouse) (get_piece piece #())))))))])]))]));
//         //TODO: This half of the protocol is completely specified, but needs verified.
//         (mkoption "RetrieveRequest"
//             (fun (piece : proto_val (RefType is_warehouse_piece)) -> 
//               Choice #_ #_ #[RefType is_wst] 1 0 [
//                 (mkoption "NoPieceResponse"
//                           (fun (_ : proto_val (RefType (fun (x : (prim_val _ StampUnit)) -> 
//                             not (has_piece #bays (get_state warehouse) (get_piece piece #()))))) -> (Recur 0 warehouse)));
//                 (mkoption "WillRetrieve"
//                           (fun (pf : erased (stamped_val (RefType (fun (x : (prim_val warehouse_types StampUnit)) -> 
//                                                                    (has_piece (get_state warehouse) (get_piece piece #())))))) -> 
//                               (Choice 1 2 [
//                                 mkoption "DoRetrieve"
//                                          (fun (_ : proto_val (RefType (fun (x : prim_val warehouse_types StampUserType) -> 
//                                                                             is_warehouse_piece x &&
//                                                                             (Piece?.v (UserType?.v x)) = (get_piece piece)))) -> 
//                                           Choice 1 0 [
//                                             mkoption "DidRetrieve"
//                                                      (fun (_ : proto_val (PrimType StampUnit)) -> 
//                                                        (Unit?.v (Val?.v pf));
//                                                        Recur 0 (Val (UserType (WSt (retrieve (get_piece piece) (get_state warehouse))))))])])))]))
//   ])
// #pop-options

// let lemma_conformance_implies_label_membership (#l : list label)
//                                                (#k : global_session_kind)
//                                                (tr : trace)
//                                                (comm : (nat * nat * label * (dtuple2 Type (fun t -> t))))
//                                                (s : global_session #nparticipants #l rec_ctx k)
//                                                : Lemma (ensures FStar.List.Tot.Base.mem comm tr ==> FStar.List.Tot.Base.mem comm._3 l)
//     = ()

// type real_hbw_state (cap : nat) = {
//     bay_states : (x : list (option warehouse_piece){length x = 9});
//     prev_msg : label;
// }

// type result (a : Type) = 
//   | Ok : (v : a) -> result a
//   | Wrong

// let (>>=) (#a #b : Type) (conf : result a) (f : a -> result b) : result b = 
//   match conf with 
//   | Wrong -> Wrong
//   | Ok a' -> f a'

// let return (#a : Type) (x : a) : result a = Ok x

// let (>>) (#a #b : Type) (c1 : result a) (c2 : result b) : result b = 
//   c1 >>= (fun _ -> c2)

// let (let!) (#a #b : Type) (conf : result a) (f : a -> result b) : result b = conf >>= f

// let (<$>) (#a #b : Type) (f : a -> b) (x : result a) : result b = (x >>= (fun y -> return (f y)))

// let rec find_index' (ol : list 'a) (offset : nat{offset <= length ol}) (p : 'a -> bool) (l : list 'a{length l + offset <= length ol}) : 
//   Tot (result (n : nat{n < length ol})) (decreases length l) = 
//     match l with 
//     | [] -> Wrong
//     | x :: xs -> 
//       if p x then Ok offset
//       else find_index' ol (1 + offset) p xs

// let find_index (p : 'a -> bool) (l : list 'a) : result (n : nat{n < length l}) = 
//   find_index' l 0 p l

// let next_free_bay (r : real_hbw_state bays) : result (n : nat {n < bays}) =
//   (find_index ((<>) None) r.bay_states <: result (n : nat{n < bays}))

// let rec update_list (lst : list 'a) (idx : nat{idx < length lst}) (x : 'a) : (r : list 'a{length r = length lst}) =
//   match idx with 
//   | 0 -> x :: tl lst
//   | n -> (hd lst) :: update_list (tl lst) (idx - 1) x

// let store_piece (p : warehouse_piece) (r : real_hbw_state bays) : result (real_hbw_state bays) = 
//   let! idx = next_free_bay r in 
//   Ok {r with bay_states = (update_list r.bay_states idx (Some p))}

// let interpret_comm (comm : communication warehouse_types) (st : real_hbw_state bays) : result (real_hbw_state bays) = 
//   match comm with 
//     | 0, 1, "StoreRequest", Mkdtuple2 StampUserType v  -> Ok {st with prev_msg = "StoreRequest"}
//     | 1, 0, "FullResponse", Mkdtuple2 StampUnit _ -> 
//       if Ok? (next_free_bay st) || st.prev_msg <> "StoreRequest" then 
//         Wrong
//       else
//         Ok {st with prev_msg = "FullResponse"}
//     | 1, 0, "WillStore", Mkdtuple2 StampUnit _ -> 
//       if Ok? (next_free_bay st) && st.prev_msg = "StoreRequest" then
//         Ok {st with prev_msg = "WillStore"}
//       else
//         Wrong
//     | 1, 2, "DoStore", Mkdtuple2 StampUserType protocol_piece ->
//       if not (Piece? (UserType?.v protocol_piece)) || st.prev_msg <> "WillStore" then Wrong
//       else 
//         let piece = (Piece?.v (UserType?.v protocol_piece)) in
//         store_piece piece st 
//     | 1, 0, "DidStore", Mkdtuple2 StampUnit _ -> 
//       if st.prev_msg <> "DoStore" then Wrong
//       else Ok st
//     | otherwise -> Wrong

// let rec interpret (tr : trace warehouse_types) (st : real_hbw_state bays)
//   : Tot (result (real_hbw_state bays)) (decreases (length tr)) =
//   match tr with 
//   | [] -> Ok st
//   | comm :: comms -> interpret_comm comm st >>= interpret comms 

// #push-options "--fuel 10"
// let init_state : real_hbw_state bays = {
//   bay_states = [None; None; None; None; None; None; None; None; None]; 
//   prev_msg = "";
// }
// #pop-options

// let get_labels (#u : Type) (#n : nat) (#l : list label) (#rec_contexts : list (session_type u)) (#k : global_session_kind)
//                (s : global_session u #n #l rec_contexts k) : list label
//     = l

// let get_kind (#u : Type) (#n : nat) (#l : list label) (#rec_contexts : list (session_type u)) (#k : global_session_kind)
//              (s : global_session u #n #l rec_contexts k) : global_session_kind
//     = k

// let get_participants (#u : Type) (#n : nat) (#l : list label) (#rec_contexts : list (session_type u)) (#k : global_session_kind)
//                      (s : global_session u #n #l rec_contexts k) : nat
//     = n

// let count_pieces (#bays : nat) (r : real_hbw_state bays) (p : warehouse_piece) : nat = 
//     FStar.List.Tot.length (FStar.List.Tot.Base.filter (fun (piece : option warehouse_piece) -> Some? piece && Some?.v piece = p) r.bay_states)

// let protocol_state_refines_state (#bays : nat) (st1 : warehouse_types{WSt? st1}) (st2 : (real_hbw_state bays)) : bool = 
//   count_pieces st2 Red = (State?.red (WSt?.v st1)) &&
//   count_pieces st2 White = (State?.white (WSt?.v st1)) &&
//   count_pieces st2 Blue = (State?.blue (WSt?.v st1))

// let lemma_matching_choice_gives_same_result
//     (#nparticipants : nat)
//     (#u : Type)
//     (rec_contexts : list (session_type u))
//     (l : (list (label * (dtuple4 (list label)
//                                  (fun _ -> global_session_kind)
//                                  (fun _ _ -> session_type u)
//                                  (fun l k ty  -> proto_val ty -> global_session u #nparticipants #l rec_contexts k)))){no_duplicate_labels l})
//     (l1 : label)
//     (l2 : label)
//     (r1 : (label * (dtuple4 (list label) 
//                                (fun _ -> global_session_kind)
//                                (fun _ _ -> session_type u)
//                                (fun l k ty -> proto_val ty -> global_session u #nparticipants #l rec_contexts k))) 
//           { Some r1 == matching_choice rec_contexts l1 l })
//     (r2 : (label * (dtuple4 (list label) 
//                                (fun _ -> global_session_kind)
//                                (fun _ _ -> session_type u)
//                                (fun l k ty -> proto_val ty -> global_session u #nparticipants #l rec_contexts k))) 
//           { Some r2 == matching_choice rec_contexts l2 l })
//     (pf : r2._1 = r1._1)
//     : Lemma (r2 == r1)
//     = 
//     admit ()


// #push-options "--fuel 100"
// let rec lemma_proto_safe 
//   (tr : trace warehouse_types)
//   (st1 : (real_hbw_state bays))
//   (init : warehouse_types{WSt? init /\ protocol_state_refines_state init st1})
//   (pf : squash (trace_conforms [] tr hbw_spec (Some (hide (Val (UserType init))))))
//   : Lemma (ensures interpret tr init_state <> Wrong)
//   =
//   let l = get_labels hbw_spec in
//   let nparticipants = get_participants hbw_spec in
//   match tr with 
//   | [] -> ()
//   | (from, to, l, Mkdtuple2 stamp v) :: coms ->
//     let comm = (from, to, l, Mkdtuple2 stamp v) in
//     assert (comm = hd tr);
//     let Mkdtuple5 k' labels' rec_ctx' ctx' s' = (next_sess [] hbw_spec (Some (hide (Val (UserType init))))) in
//     assert_norm (let Mkdtuple5 k' labels' rec_ctx' ctx' s' = (next_sess [] hbw_spec (Some (hide (Val (UserType init))))) in 
//                  k' = KindChoice /\ (Choice?.from s' = 0) /\ (Choice?.to s' = 1) /\
//                  valid_choices s' = ["StoreRequest"]
//                 );
//     match s' with
//       | Choice from to choices ->
//         lemma_trace_conformance_implies_valid_choice ctx' tr s' None
//         (lemma_trace_conformance_mu_implies_next_sess_conformance [] tr hbw_spec (Some (hide (Val (UserType init)))) pf);
//         assert (l = "StoreRequest" /\ from = 0 /\ to = 1);
//         assert (comm._1 = 0 /\ comm._2 = 1 /\ comm._3 = "StoreRequest");

//         let c = matching_choice #nparticipants #warehouse_types rec_ctx' "StoreRequest" choices in 
        

//         admit ()
// #pop-options

// let lemma_trace_conformance_lemma 
//     (#nparticipants : nat) 
//     (#u : Type)
//     (#l : list label)
//     (#k : global_session_kind)
//     (#rec_ctx : list (session_type u))
//     (ctx : list (dtuple3 (list label)
//                          (fun _ -> list (session_type u))
//                          (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
//                 { length ctx = length rec_ctx /\
//                   (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
//                   (forall (x : nat { x < length ctx }) . 
//                     (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
//     (tr : trace u)
//     (s : global_session u #nparticipants #l rec_ctx k)
//     (init : option (init_type s))
//     (pf : squash (trace_conforms ctx tr s init))
//     : Lemma 
//     (ensures (trace_conforms #nparticipants #u #l #k #rec_ctx ctx tr s init) = (
//       match tr with 
//       | [] -> true
//       | comm :: coms -> 
//         let (Mkdtuple5 _ _ rec_ctx' ctx' s')  = next_sess #nparticipants #u #l #k #rec_ctx ctx s init in
//         match s' with
//         | Choice _ _ labels -> 
//         let ctxs = Choice?.rec_contexts s' in
//         let c = matching_choice #_ #u (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//         Some? c && has_type' (comm._4._2) ((Some?.v c)._2._3) && 
//           trace_conforms #nparticipants #u #_ #_ #ctxs ctx' coms (apply_to_val (Some?.v c)._2._4 comm._4._2) None
//         | End -> false
//         | otherwise -> false)) = ()

// let y = next_sess #3 #warehouse_types #(get_labels hbw_spec) #KindMu #[] [] hbw_spec (Some (hide (Val (UserType (WSt (State 0 0 0))))))

// let lemma_proto_safe 
//   (tr : trace warehouse_types)
//   (st1 : (real_hbw_state bays))
//   (init : warehouse_types{WSt? init /\ protocol_state_refines_state init st1})
//   (pf : squash (trace_conforms #(get_participants hbw_spec)
//                                #warehouse_types
//                                #(get_labels hbw_spec)
//                                #KindMu
//                                #[]
//                                [] tr hbw_spec (Some (hide (Val (UserType init))))))
//   : Lemma (ensures interpret tr init_state <> Wrong)
//   =
//   let l = get_labels hbw_spec in
//   let nparticipants = get_participants hbw_spec in
//   lemma_trace_conformance_lemma #nparticipants #warehouse_types #l #KindMu #[] [] tr hbw_spec (Some (hide (Val (UserType init)))) pf;
//   match tr with 
//    | [] -> () 
//    | comm :: coms ->
//      let (Mkdtuple5 _ l' rec_ctx' ctx' s') = next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in
//      match s' with
//      | Choice from to labels -> 
//        let ctxs = Choice?.rec_contexts s' in
//        let c = matching_choice #_ #warehouse_types (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//        assert(Some? c &&
//               has_type' (comm._4._2) ((Some?.v c)._2._3) && 
//               trace_conforms #nparticipants #warehouse_types #_ #_ #ctxs ctx' coms (apply_to_val (Some?.v c)._2._4 comm._4._2) None);
//        assert_norm (
//          let (Mkdtuple5 k' _ rec_ctx' ctx' s') = next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in 
//          k' = KindChoice /\ (Choice?.from s' = 0) /\ (Choice?.to s' = 1) /\ valid_choices s' = ["StoreRequest"]
         
//        );

//        lemma_trace_conformance_implies_valid_choice 
//          #nparticipants
//          #warehouse_types
//          #l'
//          #rec_ctx'
//          ctx'
//          tr
//          s'
//          None
//          (lemma_trace_conformance_mu_implies_next_sess_conformance
//            #nparticipants #warehouse_types #l #[]
//            [] tr hbw_spec (Some (hide (Val (UserType init)))) pf);

//        assert (valid_choices s' = ["StoreRequest"]);

//        // Need: 
//        assert (comm._3 = "StoreRequest");

//        assert_norm (
//        let (Mkdtuple5 _ l' rec_ctx' ctx' s') = 
//          next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in
//        let c = matching_choice #_ #warehouse_types (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//          (RefType is_warehouse_piece) == (Some?.v c)._2._3
//        );
//        assert ((RefType is_warehouse_piece) == (Some?.v c)._2._3);

//        // Need 
//        assert (from = 0 /\ to = 1);
//        assert (comm._1 = 0 /\ comm._2 = 1);

//        assert (has_type' comm._4._2 (RefType is_warehouse_piece));

//        let st2 = interpret_comm comm st1 in
//        let choice1 = apply_to_val (Some?.v c)._2._4 comm._4._2 in
//        assert (st2 <> Wrong);
//        // Note: We've proved the first message doesn't go wrong.

//        // Interesting: This lone assert makes us have to split queries.
//        // assert(Some? c &&
//        //        has_type' (comm._4._2) ((Some?.v c)._2._3) && 
//        //        trace_conforms #nparticipants #warehouse_types #_ #_ #ctxs ctx' coms (apply_to_val (Some?.v c)._2._4 comm._4._2) None);

//        // let choice1_l = get_labels choice1 in
//        // let choice1_k = get_kind choice1 in 
//        // assert (
//        //   trace_conforms #nparticipants #warehouse_types #choice1_l #choice1_k #ctxs ctx' coms choice1 None
//        // );

//        admit ()
//      | _ -> assert (false)

// let lemma_proto_safe 
//   (tr : trace warehouse_types)
//   (st1 : (real_hbw_state bays))
//   (init : warehouse_types{WSt? init /\ protocol_state_refines_state init st1})
//   (pf : squash (trace_conforms #(get_participants hbw_spec)
//                                #warehouse_types
//                                #(get_labels hbw_spec)
//                                #KindMu
//                                #[]
//                                [] tr hbw_spec (Some (hide (Val (UserType init))))))
//   : Lemma (ensures length tr > 0 ==> interpret_comm (hd tr) init_state <> Wrong)
//   =
//   let l = get_labels hbw_spec in
//   let nparticipants = get_participants hbw_spec in
//   lemma_trace_conformance_lemma #nparticipants #warehouse_types #l #KindMu #[] [] tr hbw_spec (Some (hide (Val (UserType init)))) pf;
//   match tr with 
//    | [] -> () 
//    | comm :: coms ->
//      let (Mkdtuple5 _ l' rec_ctx' ctx' s') = next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in
//      match s' with
//      | Choice from to labels -> 
//        let ctxs = Choice?.rec_contexts s' in
//        let c = matching_choice #_ #warehouse_types (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//        assert(Some? c &&
//               has_type' (comm._4._2) ((Some?.v c)._2._3) && 
//               trace_conforms #nparticipants #warehouse_types #_ #_ #ctxs ctx' coms (apply_to_val (Some?.v c)._2._4 comm._4._2) None);
//        assert_norm (
//          let (Mkdtuple5 k' _ rec_ctx' ctx' s') = next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in 
//          k' = KindChoice /\ (Choice?.from s' = 0) /\ (Choice?.to s' = 1) /\ valid_choices s' = ["StoreRequest"]
         
//        );

//        lemma_trace_conformance_implies_valid_choice 
//          #nparticipants
//          #warehouse_types
//          #l'
//          #rec_ctx'
//          ctx'
//          tr
//          s'
//          None
//          (lemma_trace_conformance_mu_implies_next_sess_conformance
//            #nparticipants #warehouse_types #l #[]
//            [] tr hbw_spec (Some (hide (Val (UserType init)))) pf);

//        assert (valid_choices s' = ["StoreRequest"]);

//        // Need: 
//        assert (comm._3 = "StoreRequest");

//        assert_norm (
//        let (Mkdtuple5 _ l' rec_ctx' ctx' s') = 
//          next_sess #nparticipants #warehouse_types #l #KindMu #[] [] hbw_spec (Some (hide (Val (UserType init)))) in
//        let c = matching_choice #_ #warehouse_types (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//          (RefType is_warehouse_piece) == (Some?.v c)._2._3
//        );
//        assert ((RefType is_warehouse_piece) == (Some?.v c)._2._3);

//        // Need 
//        assert (from = 0 /\ to = 1);
//        assert (comm._1 = 0 /\ comm._2 = 1);

//        assert (has_type' comm._4._2 (RefType is_warehouse_piece));

//        let st2 = interpret_comm comm st1 in
//        let choice1 = apply_to_val (Some?.v c)._2._4 comm._4._2 in
//        assert (st2 <> Wrong)
//      | _ -> assert (false)

// let rec trace_has_labels (#u : Type) (tr : trace u) (labels : list label{length labels <= length tr}) : bool = 
//   match tr with 
//   | [] -> true
//   | (_, _, label, _) :: trs -> 
//       length labels = 0 || (label = hd labels && trace_has_labels (tail tr) (tail labels))

// let apply_session 
//   (#nparticipants : nat) 
//   (#u : Type)
//   (#l : list label)
//   (#k : global_session_kind)
//   (#rec_ctx : list (session_type u))
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type u))
//                        (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
//               { length ctx = length rec_ctx /\
//                 (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
//                 (forall (x : nat { x < length ctx }) . 
//                 (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
//   (tr : trace u)
//   (labels : list label{length labels <= length tr /\ trace_has_labels tr labels})
//   (sess : global_session u #nparticipants #l rec_ctx k)
//   (init : option (init_type sess))
//   (pf : squash (trace_conforms ctx tr sess init))
//   : (dtuple5 (global_session_kind)
//                (fun _ -> list label)
//                (fun _ _  -> list (session_type u))
//                (fun _ _ rec_ctx -> 
//                  (ctx : list (dtuple3 (list label)
//                                       (fun _ -> list (session_type u))
//                                       (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) 
//                              { length ctx = length rec_ctx /\
//                                (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
//                                (forall (x : nat { x < length ctx }) . 
//                                  (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )}))
//                (fun k l rec_ctx _ -> global_session u #nparticipants #l rec_ctx k))
//   =
//   match labels with 
//   | [] -> Mkdtuple5 k l rec_ctx ctx sess
//   | label :: xs -> 
//     let comm = hd tr in
//     let (Mkdtuple5 _ l' rec_ctx' ctx' s') = next_sess #nparticipants #u #l #k #rec_ctx ctx sess init in
//     match s' with
//     | Choice _ _ choices -> 
//       let ctxs = Choice?.rec_contexts s' in
//       let c = matching_choice #_ #u (Choice?.rec_contexts s') comm._3 (Choice?.l s') in
//       let next_sess = (apply_to_val (Some?.v c)._2._4 comm._4._2) in 
//       Mkdtuple5 (Some?.v c)._2._2 (Some?.v c)._2._1 ctxs ctx' next_sess

// let lemma_trace_conformance_implies_tail_conformance 
//   (#nparticipants : nat) 
//   (#u : Type)
//   (#l : list label)
//   (#k : global_session_kind)
//   (#rec_ctx : list (session_type u))
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type u))
//                        (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
//               { length ctx = length rec_ctx /\
//                 (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
//                 (forall (x : nat { x < length ctx }) . 
//                            (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x)) })
//   (tr : trace u { FStar.List.Tot.Base.length tr > 0 })
//   (labels : list label{length labels <= length tr /\ trace_has_labels tr labels})
//   (s : global_session u #nparticipants #l rec_ctx k)
//   (init : option (init_type s))
//   (pf : squash (trace_conforms ctx tr s init))
//   : Lemma 
//     (ensures
//       (let Mkdtuple5 k' l' rec_ctx' ctx' sess' = apply_session ctx tr labels s init pf in 
//         trace_conforms ctx' 
//                        (tail tr)
//                        sess'
//                        None)) = admit ()

// let lemma_trace_conformance_implies_append_conformance 
//   (#nparticipants : nat) 
//   (#u : Type)
//   (#l : list label)
//   (#k : global_session_kind)
//   (#rec_ctx : list (session_type u))
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type u))
//                        (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
//               { length ctx = length rec_ctx /\
//                 (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
//                 (forall (x : nat { x < length ctx }) . 
//                            (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x)) })
//   (tr1 : trace u { FStar.List.Tot.Base.length tr1 > 0 })
//   (tr2 : trace u { FStar.List.Tot.Base.length tr2 > 0 })
//   (s : global_session u #nparticipants #l rec_ctx k)
//   (init : option (init_type s))
//   (pf : squash (trace_conforms ctx (tr1 @ tr2) s init))
//   : Lemma (ensures (trace_conforms #nparticipants #u #l #k #rec_ctx ctx tr1 s init)) = admit ()

// let rec evaluate_session
//   (#nparticipants : nat) 
//   (#u : Type)
//   (#l : list label)
//   (#k : global_session_kind)
//   (#rec_ctx : list (session_type u))
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type u))
//                        (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu))
//               { length ctx = length rec_ctx /\
//                 (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
//                 (forall (x : nat { x < length ctx }) . 
//                 (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
//   (tr : trace u)
//   (labels : list label{length labels <= length tr /\ trace_has_labels tr labels})
//   (sess : global_session u #nparticipants #l rec_ctx k)
//   (init : option (init_type sess))
//   (pf : squash (trace_conforms #nparticipants #u #l #k #rec_ctx ctx tr sess init))
//   : Tot
//     (dtuple5 (global_session_kind)
//              (fun _ -> list label)
//              (fun _ _  -> list (session_type u))
//              (fun _ _ rec_ctx -> 
//                (ctx : list (dtuple3 (list label)
//                                     (fun _ -> list (session_type u))
//                                     (fun l rec_ctx -> global_session u #nparticipants #l rec_ctx KindMu)) 
//                            { length ctx = length rec_ctx /\
//                              (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\
//                              (forall (x : nat { x < length ctx }) . 
//                                (recursive_var_of_session #u #nparticipants #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )}))
//              (fun k l rec_ctx _ -> global_session u #nparticipants #l rec_ctx k))
//     (decreases length labels)
//   =
//   match labels with 
//   | [] -> Mkdtuple5 k l rec_ctx ctx sess
//   | label :: xs -> 
//     let Mkdtuple5 k' l' rec_ctx' ctx' sess' = apply_session ctx tr labels sess init pf in 
//     evaluate_session #nparticipants #u #l' #k' #rec_ctx' ctx' (tail tr) xs sess' None
//       (lemma_trace_conformance_implies_tail_conformance #nparticipants
//                                                         #u
//                                                         #l
//                                                         #k
//                                                         #rec_ctx
//                                                         ctx tr labels sess init pf)

// #push-options "--query_stats --log_queries"
// #restart-solver
// let lemma_proto_safe2
//   (#l : list label)
//   (#rec_ctx : list (session_type warehouse_types))
//   (#k : global_session_kind)
//   (ctx : list (dtuple3 (list label)
//                        (fun _ -> list (session_type warehouse_types))
//                        (fun l rec_ctx -> global_session warehouse_types #(get_participants hbw_spec) #l rec_ctx KindMu))
//               { length ctx = length rec_ctx /\
//                 (forall (x : nat { x < length ctx}) . (index ctx x)._2 == drop rec_ctx (1 + x)) /\ 
//                 (forall (x : nat { x < length ctx }) . 
//                 (recursive_var_of_session #warehouse_types #(get_participants hbw_spec) #(index ctx x)._1 (index ctx x)._3) == (index rec_ctx x) )})
//   (tr1 : trace warehouse_types{length tr1 = 1 && trace_has_labels tr1 ["StoreRequest"]})
//   (tr2 : trace warehouse_types{length tr2 > 0})
//   (init_state : real_hbw_state bays)
//   (init : warehouse_types{WSt? init /\ protocol_state_refines_state init init_state})
//   (pf1 : squash (trace_conforms #(get_participants hbw_spec)
//                                 #warehouse_types
//                                 #(get_labels hbw_spec)
//                                 #(get_kind hbw_spec)
//                                 #[]
//                                 [] (tr1 @ tr2) hbw_spec (Some (hide (Val (UserType init))))))
//   // (sess : global_session warehouse_types #(get_participants hbw_spec) #l rec_ctx k{
//   //   (normalize_term(evaluate_session #(get_participants hbw_spec)
//   //                     #warehouse_types
//   //                     #(get_labels hbw_spec)
//   //                     #(get_kind hbw_spec)
//   //                     #[]
//   //                     [] 
//   //                     tr1
//   //                     ["StoreRequest"] 
//   //                     hbw_spec
//   //                     (Some (hide (Val (UserType init))))
//   //                     ((lemma_trace_conformance_implies_append_conformance #(get_participants hbw_spec)
//   //                                                                         #warehouse_types
//   //                                                                         #(get_labels hbw_spec)
//   //                                                                         #(get_kind hbw_spec)
//   //                                                                         #[]
//   //                                                                         [] 
//   //                                                                         tr1
//   //                                                                         tr2
//   //                                                                         hbw_spec
//   //                                                                         (Some (hide (Val (UserType init))))
//   //                                                                         pf1)))
//   // ) == Mkdtuple5 k l rec_ctx ctx sess
//   // })
//   (st : real_hbw_state bays {Ok st = interpret tr1 init_state})
//   (pf2 : squash (
//     let Mkdtuple5 k' l' rec_ctx' ctx' sess' = evaluate_session #(get_participants hbw_spec)
//                       #warehouse_types
//                       #(get_labels hbw_spec)
//                       #(get_kind hbw_spec)
//                       #[]
//                       [] 
//                       tr1
//                       ["StoreRequest"] 
//                       hbw_spec
//                       (Some (hide (Val (UserType init))))
//                       ((lemma_trace_conformance_implies_append_conformance #(get_participants hbw_spec)
//                                                                           #warehouse_types
//                                                                           #(get_labels hbw_spec)
//                                                                           #(get_kind hbw_spec)
//                                                                           #[]
//                                                                           [] 
//                                                                           tr1
//                                                                           tr2
//                                                                           hbw_spec
//                                                                           (Some (hide (Val (UserType init))))
//                                                                           pf1)) in 
//     trace_conforms #(get_participants hbw_spec)
//                    #warehouse_types
//                    #l' #k' #rec_ctx' ctx' tr2 sess' None
                   
//   ))
//   : Lemma (true) =
//   let Mkdtuple5 k' l' rec_ctx' ctx' sess' = normalize_term (evaluate_session #(get_participants hbw_spec)
//     #warehouse_types
//     #(get_labels hbw_spec)
//     #(get_kind hbw_spec)
//     #[]
//     [] 
//     tr1
//     ["StoreRequest"] 
//     hbw_spec
//     (Some (hide (Val (UserType init))))
//     ((lemma_trace_conformance_implies_append_conformance #(get_participants hbw_spec)
//                                                          #warehouse_types
//                                                          #(get_labels hbw_spec)
//                                                          #(get_kind hbw_spec)
//                                                          #[]
//                                                          [] 
//                                                          tr1
//                                                          tr2
//                                                          hbw_spec
//                                                          (Some (hide (Val (UserType init))))
//                                                          pf1))) in
//   // assert (get_kind #warehouse_types #(get_participants hbw_spec) #l' #rec_ctx' #k' sess' = KindChoice);
//   assert (k' = KindChoice);

//   assert (valid_choices #warehouse_types #(get_participants hbw_spec) #l' #rec_ctx' sess' = ["FullResponse"; "WillStore"]) by (
//     dump "here"
//   );
//   admit ()
// #pop-options

// let full_safety_proof 
//   (tr : trace warehouse_types)
//   (st : (real_hbw_state bays))
//   (init : warehouse_types{WSt? init /\ protocol_state_refines_state init st})
//   (pf : squash (trace_conforms #(get_participants hbw_spec)
//                                #warehouse_types
//                                #(get_labels hbw_spec)
//                                #KindMu
//                                #[]
//                                [] tr hbw_spec (Some (hide (Val (UserType init))))))
//   : Lemma (ensures interpret tr init_state <> Wrong) =
//   match tr with 
//   | [] -> ()
//   | comm :: rest -> begin
//     let st1 = interpret_comm comm st in
//     lemma_proto_safe tr st init pf;
//     assert (st1 <> Wrong);                         
//     //assert (interpret [comm] st = st1 && Ok? (interpret [comm] st));

//     match rest with 
//     | [] -> ()
//     | comm2 :: rest2 -> begin
//       let Mkdtuple5 k1 l1 rec_ctx1 ctx1 sess1 
//         = evaluate_session #(get_participants hbw_spec)
//                            #warehouse_types
//                            #(get_labels hbw_spec)
//                            #(get_kind hbw_spec)
//                            #[]
//                            []
//                            [comm]
//                            ["StoreRequest"]
//                            hbw_spec
//                            (Some (hide (Val (UserType init))))
//                            (lemma_trace_conformance_implies_append_conformance 
//                              #(get_participants hbw_spec) #warehouse_types #(get_labels hbw_spec) #(get_kind hbw_spec) #[]
//                              [] [comm] rest hbw_spec (Some (hide (Val (UserType init)))) pf) in 
//       let st2 = interpret_comm comm (Ok?.v st1) in
//       lemma_proto_safe2 #l1 #rec_ctx1 
//                         ctx1
//                         [comm]
//                         rest
//                         st
//                         init
//                         pf
//                         sess1
//                         (Ok?.v st1);
                        
//       // lemma_proto_safe2 comm (comm2 :: rest2) st init () ();

//       // assert (st2 <> Wrong)
//       ()
//     end;

//     admit ()
    
//   end

 
// let options = ["foo"; "bar"]
// let g (s : string{mem s options}) : int = 
//   match s with 
//   | "foo" -> 1
//   | "bar" -> 2

//let _ = 42

  // assert_norm (
  //   (trace_conforms #nparticipants #warehouse_types #l #k #rec_ctx ctx tr s) =
  //   (match tr with 
  //   | [] -> true
  //   | comm :: coms -> 
  //     let (Mkdtuple5 _ _ rec_ctx' ctx' s')  = next_sess #nparticipants #warehouse_types #l #k #rec_ctx ctx s in
  //     match s' with
  //     | Choice _ _ labels -> 
  //       let ctxs = Choice?.rec_contexts s' in
  //       let c = matching_choice #_ #warehouse_types (Choice?.rec_contexts s') comm (Choice?.l s') in
  //       Some? c && has_type' (comm._4._2) ((Some?.v c)._2._3) && 
  //         trace_conforms #nparticipants #warehouse_types #_ #_ #ctxs ctx' coms (apply_to_val (Some?.v c)._2._4 comm._4._2)
  //     | End -> false
  //     | otherwise -> false)
  // );
  // admit ()
