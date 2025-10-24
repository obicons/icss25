open Prims
type label = Prims.string
type global_session_kind =
  | KindChoice 
  | KindMu 
  | KindRecur 
  | KindEnd 
let (uu___is_KindChoice : global_session_kind -> Prims.bool) =
  fun projectee -> match projectee with | KindChoice -> true | uu___ -> false
let (uu___is_KindMu : global_session_kind -> Prims.bool) =
  fun projectee -> match projectee with | KindMu -> true | uu___ -> false
let (uu___is_KindRecur : global_session_kind -> Prims.bool) =
  fun projectee -> match projectee with | KindRecur -> true | uu___ -> false
let (uu___is_KindEnd : global_session_kind -> Prims.bool) =
  fun projectee -> match projectee with | KindEnd -> true | uu___ -> false
let rec (no_duplicate_labels' :
  label Prims.list -> label Prims.list -> Prims.bool) =
  fun ls ->
    fun seen ->
      match ls with
      | [] -> true
      | l::xs ->
          (Prims.op_Negation (FStar_List_Tot_Base.mem l seen)) &&
            (no_duplicate_labels' xs (l :: seen))
let no_duplicate_labels :
  'a 'b 'c .
    (label * (label Prims.list, 'a, 'b, 'c) FStar_Pervasives.dtuple4)
      Prims.list -> Prims.bool
  =
  fun l ->
    let labels =
      FStar_List_Tot_Base.map
        (fun x -> FStar_Pervasives_Native.__proj__Mktuple2__item___1 x) l in
    let other_lists =
      FStar_List_Tot_Base.map
        (fun x ->
           FStar_Pervasives.__proj__Mkdtuple4__item___1
             (FStar_Pervasives_Native.__proj__Mktuple2__item___2 x)) l in
    let ls' =
      FStar_List_Tot_Base.fold_left
        (fun x -> fun y -> FStar_List_Tot_Base.op_At x y) labels other_lists in
    no_duplicate_labels' ls' []
let join_labels :
  'a 'b 'c .
    (label * (label Prims.list, 'a, 'b, 'c) FStar_Pervasives.dtuple4)
      Prims.list -> label Prims.list
  =
  fun l ->
    FStar_List_Tot_Base.fold_left
      (fun acc ->
         fun x ->
           FStar_List_Tot_Base.op_At acc
             ((FStar_Pervasives_Native.__proj__Mktuple2__item___1 x) ::
             (FStar_Pervasives.__proj__Mkdtuple4__item___1
                (FStar_Pervasives_Native.__proj__Mktuple2__item___2 x)))) []
      l
type env = Prims.nat -> unit FStar_Pervasives_Native.option
let (extend : env -> unit -> env) =
  fun e ->
    fun t ->
      fun x ->
        if x = Prims.int_zero
        then FStar_Pervasives_Native.Some ()
        else e (x - Prims.int_one)
let (default_env : Prims.nat -> unit FStar_Pervasives_Native.option) =
  fun x -> FStar_Pervasives_Native.None
type ('a, 'candidate, 'l) suffix_of = Obj.t
type stamp =
  | StampInt 
  | StampString 
  | StampUnit 
  | StampUserType 
let (uu___is_StampInt : stamp -> Prims.bool) =
  fun projectee -> match projectee with | StampInt -> true | uu___ -> false
let (uu___is_StampString : stamp -> Prims.bool) =
  fun projectee ->
    match projectee with | StampString -> true | uu___ -> false
let (uu___is_StampUnit : stamp -> Prims.bool) =
  fun projectee -> match projectee with | StampUnit -> true | uu___ -> false
let (uu___is_StampUserType : stamp -> Prims.bool) =
  fun projectee ->
    match projectee with | StampUserType -> true | uu___ -> false
type ('u, 'dummyV0) prim_val =
  | Int of Prims.int 
  | String of Prims.string 
  | Unit of unit 
  | UserType of 'u 
let uu___is_Int : 'u . stamp -> ('u, Obj.t) prim_val -> Prims.bool =
  fun uu___ ->
    fun projectee -> match projectee with | Int v -> true | uu___1 -> false
let __proj__Int__item__v : 'u . stamp -> ('u, Obj.t) prim_val -> Prims.int =
  fun uu___ -> fun projectee -> match projectee with | Int v -> v
let uu___is_String : 'u . stamp -> ('u, Obj.t) prim_val -> Prims.bool =
  fun uu___ ->
    fun projectee ->
      match projectee with | String v -> true | uu___1 -> false
let __proj__String__item__v :
  'u . stamp -> ('u, Obj.t) prim_val -> Prims.string =
  fun uu___ -> fun projectee -> match projectee with | String v -> v
let uu___is_Unit : 'u . stamp -> ('u, Obj.t) prim_val -> Prims.bool =
  fun uu___ ->
    fun projectee -> match projectee with | Unit v -> true | uu___1 -> false
let uu___is_UserType : 'u . stamp -> ('u, Obj.t) prim_val -> Prims.bool =
  fun uu___ ->
    fun projectee ->
      match projectee with | UserType v -> true | uu___1 -> false
let __proj__UserType__item__v : 'u . stamp -> ('u, Obj.t) prim_val -> 'u =
  fun uu___ -> fun projectee -> match projectee with | UserType v -> v
type 'u session_type =
  | PrimType of stamp 
  | RefType of stamp * (('u, Obj.t) prim_val -> Prims.bool Hidden.hidden) 
let uu___is_PrimType : 'u . 'u session_type -> Prims.bool =
  fun projectee -> match projectee with | PrimType s -> true | uu___ -> false
let __proj__PrimType__item__s : 'u . 'u session_type -> stamp =
  fun projectee -> match projectee with | PrimType s -> s
let uu___is_RefType : 'u . 'u session_type -> Prims.bool =
  fun projectee ->
    match projectee with | RefType (s, _1) -> true | uu___ -> false
let __proj__RefType__item__s : 'u . 'u session_type -> stamp =
  fun projectee -> match projectee with | RefType (s, _1) -> s
let __proj__RefType__item___1 :
  'u . 'u session_type -> ('u, Obj.t) prim_val -> Prims.bool Hidden.hidden =
  fun projectee -> match projectee with | RefType (s, _1) -> _1
let get_stamp : 'u . 'u session_type -> stamp =
  fun st -> match st with | PrimType s -> s | RefType (s, uu___) -> s
let (has_type' :
  stamp ->
    unit ->
      (Obj.t, Obj.t) prim_val ->
        Obj.t session_type -> Prims.bool Hidden.hidden)
  =
  fun s ->
    fun u ->
      fun x ->
        fun ty ->
          match ty with
          | PrimType s' -> Hidden.return (s = s')
          | RefType (uu___, f) ->
              if s <> (__proj__RefType__item__s ty)
              then Hidden.return false
              else f x
type ('u, 'ty) stamped_val =
  | Val of stamp * ('u, Obj.t) prim_val 
let uu___is_Val :
  'u . 'u session_type -> ('u, Obj.t) stamped_val -> Prims.bool =
  fun ty -> fun projectee -> true
let __proj__Val__item__s :
  'u . 'u session_type -> ('u, Obj.t) stamped_val -> stamp =
  fun ty -> fun projectee -> match projectee with | Val (s, v) -> s
let __proj__Val__item__v :
  'u . 'u session_type -> ('u, Obj.t) stamped_val -> ('u, Obj.t) prim_val =
  fun ty -> fun projectee -> match projectee with | Val (s, v) -> v
let uu___0 : 'uuuuu . unit -> ('uuuuu, Obj.t) stamped_val =
  fun uu___ -> Val (StampInt, (Int (Prims.of_int (42))))
let (uu___1 : (unit, Obj.t) stamped_val) =
  Val (StampInt, (Int (Prims.of_int (42))))
type ('u, 'ty) proto_val = ('u, 'ty) stamped_val Hidden.hidden
type ('u, 'dummyV0, 'dummyV1, 'dummyV2, 'dummyV3) global_session =
  | Choice of Prims.nat * 'u session_type Prims.list * Prims.nat * Prims.nat
  * (label * (label Prims.list, global_session_kind, 'u session_type,
  ('u, Obj.t) stamped_val Hidden.hidden ->
    ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
  FStar_Pervasives.dtuple4) Prims.list 
  | Mu of Prims.nat * label Prims.list * global_session_kind * 'u
  session_type Prims.list * 'u session_type * ('u, Obj.t) stamped_val
  Hidden.hidden *
  (('u, Obj.t) stamped_val Hidden.hidden ->
     ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
  
  | Recur of Prims.nat * 'u session_type Prims.list * Prims.nat * ('u, 
  Obj.t) stamped_val Hidden.hidden 
  | End of Prims.nat * 'u session_type Prims.list 
let uu___is_Choice :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.bool
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) -> true
            | uu___ -> false
let __proj__Choice__item__nparticipants :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) ->
                nparticipants1
let __proj__Choice__item__rec_contexts :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              'u session_type Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) ->
                rec_contexts1
let __proj__Choice__item__from :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) -> from
let __proj__Choice__item__to :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) -> to1
let __proj__Choice__item__l :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              (label * (label Prims.list, global_session_kind,
                'u session_type,
                ('u, Obj.t) stamped_val Hidden.hidden ->
                  ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                FStar_Pervasives.dtuple4) Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Choice (nparticipants1, rec_contexts1, from, to1, l1) -> l1
let uu___is_Mu :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.bool
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> true
            | uu___ -> false
let __proj__Mu__item__nparticipants :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> nparticipants1
let __proj__Mu__item__l' :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              label Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> l'
let __proj__Mu__item__k' :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              global_session_kind
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> k'
let __proj__Mu__item__rec_contexts :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              'u session_type Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> rec_contexts1
let __proj__Mu__item__st :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              'u session_type
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> st
let __proj__Mu__item__initial_val :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              ('u, Obj.t) stamped_val Hidden.hidden
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> initial_val
let __proj__Mu__item___6 :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              ('u, Obj.t) stamped_val Hidden.hidden ->
                ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Mu (nparticipants1, l', k', rec_contexts1, st, initial_val, _6)
                -> _6
let uu___is_Recur :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.bool
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Recur (nparticipants1, rec_contexts1, level, x) -> true
            | uu___ -> false
let __proj__Recur__item__nparticipants :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Recur (nparticipants1, rec_contexts1, level, x) ->
                nparticipants1
let __proj__Recur__item__rec_contexts :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              'u session_type Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Recur (nparticipants1, rec_contexts1, level, x) ->
                rec_contexts1
let __proj__Recur__item__level :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Recur (nparticipants1, rec_contexts1, level, x) -> level
let __proj__Recur__item__x :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              ('u, Obj.t) stamped_val Hidden.hidden
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | Recur (nparticipants1, rec_contexts1, level, x) -> x
let uu___is_End :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.bool
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | End (nparticipants1, rec_contexts1) -> true
            | uu___ -> false
let __proj__End__item__nparticipants :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | End (nparticipants1, rec_contexts1) -> nparticipants1
let __proj__End__item__rec_contexts :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          global_session_kind ->
            ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
              'u session_type Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun k ->
          fun projectee ->
            match projectee with
            | End (nparticipants1, rec_contexts1) -> rec_contexts1
let (mkoption :
  Prims.nat ->
    unit ->
      Obj.t session_type Prims.list ->
        label Prims.list ->
          global_session_kind ->
            Obj.t session_type ->
              label ->
                ((Obj.t, Obj.t) stamped_val Hidden.hidden ->
                   (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                  ->
                  (label * (label Prims.list, global_session_kind,
                    Obj.t session_type,
                    (Obj.t, Obj.t) stamped_val Hidden.hidden ->
                      (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                    FStar_Pervasives.dtuple4))
  =
  fun nparticipants ->
    fun u ->
      fun rec_contexts ->
        fun l ->
          fun k ->
            fun ty ->
              fun option_name ->
                fun body ->
                  (option_name,
                    (FStar_Pervasives.Mkdtuple4 (l, k, ty, body)))
let valid_choices :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> label Prims.list
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun s ->
          match s with
          | Choice (uu___, uu___2, uu___3, uu___4, l1) ->
              FStar_List_Tot_Base.map
                (fun x ->
                   FStar_Pervasives_Native.__proj__Mktuple2__item___1 x) l1
let from_choice :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun s ->
          match s with | Choice (uu___, uu___2, from, uu___3, uu___4) -> from
let to_choice :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> Prims.nat
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun s ->
          match s with | Choice (uu___, uu___2, uu___3, to1, uu___4) -> to1
let recursive_var_of_session :
  'u .
    Prims.nat ->
      label Prims.list ->
        'u session_type Prims.list ->
          ('u, Obj.t, Obj.t, Obj.t, Obj.t) global_session -> 'u session_type
  =
  fun nparticipants ->
    fun l ->
      fun rec_contexts ->
        fun s ->
          match s with
          | Mu (uu___, uu___2, uu___3, uu___4, ty, uu___5, uu___6) -> ty
let (uu___2 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindEnd, (PrimType StampInt),
              ((fun uu___ -> End ((Prims.of_int (2)), []))))))])
let (uu___3 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindEnd, (PrimType StampInt),
              ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("bar",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))))])
let (uu___4 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindEnd, (PrimType StampInt),
              ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("bar",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("buzz",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("dog",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))))])
let (uu___5 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindEnd, (PrimType StampInt),
              ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("bar",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("buzz",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("dog",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("foo'",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("bar'",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("buzz'",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))));
      ("dog'",
        (FStar_Pervasives.Mkdtuple4
           ([], KindEnd, (PrimType StampInt),
             ((fun uu___ -> End ((Prims.of_int (2)), []))))))])
let (even : Prims.int -> Prims.bool) =
  fun x -> (x mod (Prims.of_int (2))) = Prims.int_zero
let (odd : Prims.int -> Prims.bool) =
  fun x -> (x mod (Prims.of_int (2))) <> Prims.int_zero
let (m : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindMu, (PrimType StampInt),
              ((fun x ->
                  Mu
                    ((Prims.of_int (2)), [], KindEnd, [],
                      (PrimType StampInt), x,
                      (fun uu___ ->
                         End ((Prims.of_int (2)), [PrimType StampInt]))))))))])
let remove_refinement_from_type : 'u . 'u session_type -> 'u session_type =
  fun ty -> PrimType (__proj__RefType__item__s ty)
let (remove_refinement :
  stamp ->
    unit ->
      Obj.t session_type ->
        (Obj.t, Obj.t) stamped_val -> (Obj.t, Obj.t) stamped_val)
  =
  fun st ->
    fun u ->
      fun ty -> fun x -> match x with | Val (uu___, v) -> Val (uu___, v)
let (m2 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindMu,
              (RefType
                 (StampInt,
                   ((fun x ->
                       Hidden.return (even (__proj__Int__item__v StampInt x)))))),
              ((fun x ->
                  Mu
                    ((Prims.of_int (2)), [], KindEnd, [],
                      (PrimType StampInt),
                      (Hidden.lift
                         (fun uu___ ->
                            (Obj.magic
                               (remove_refinement StampInt ()
                                  (Obj.magic
                                     (RefType
                                        (StampInt,
                                          (fun x1 ->
                                             Hidden.return
                                               (even
                                                  (__proj__Int__item__v
                                                     StampInt x1))))))))
                              uu___) x),
                      (fun uu___ ->
                         End ((Prims.of_int (2)), [PrimType StampInt]))))))))])
let (m2' : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindMu,
              (RefType
                 (StampInt,
                   ((fun x ->
                       Hidden.return (even (__proj__Int__item__v StampInt x)))))),
              ((fun x ->
                  Mu
                    ((Prims.of_int (2)), [], KindEnd, [],
                      (RefType
                         (StampInt,
                           (fun x1 ->
                              Hidden.return
                                (odd (__proj__Int__item__v StampInt x1))))),
                      (Hidden.lift
                         (fun x' ->
                            Val
                              (StampInt,
                                (Int
                                   ((__proj__Int__item__v
                                       (__proj__Val__item__s
                                          (RefType
                                             (StampInt,
                                               (fun x1 ->
                                                  Hidden.return
                                                    (even
                                                       (__proj__Int__item__v
                                                          StampInt x1))))) x')
                                       (__proj__Val__item__v
                                          (RefType
                                             (StampInt,
                                               (fun x1 ->
                                                  Hidden.return
                                                    (even
                                                       (__proj__Int__item__v
                                                          StampInt x1))))) x'))
                                      + Prims.int_one)))) x),
                      (fun uu___ ->
                         End
                           ((Prims.of_int (2)),
                             [RefType
                                (StampInt,
                                  ((fun x1 ->
                                      Hidden.return
                                        (odd
                                           (__proj__Int__item__v StampInt x1)))))]))))))))])
let (m3 : (unit, Obj.t, Obj.t, Obj.t, Obj.t) global_session) =
  Choice
    ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
      [("foo",
         (FStar_Pervasives.Mkdtuple4
            ([], KindMu,
              (RefType
                 (StampInt,
                   ((fun x ->
                       Hidden.return (even (__proj__Int__item__v StampInt x)))))),
              ((fun x ->
                  Mu
                    ((Prims.of_int (2)), [], KindMu, [],
                      (RefType
                         (StampInt,
                           (fun x1 ->
                              Hidden.return
                                (odd (__proj__Int__item__v StampInt x1))))),
                      (Hidden.lift
                         (fun x' ->
                            Val
                              (StampInt,
                                (Int
                                   ((__proj__Int__item__v
                                       (__proj__Val__item__s
                                          (RefType
                                             (StampInt,
                                               (fun x1 ->
                                                  Hidden.return
                                                    (even
                                                       (__proj__Int__item__v
                                                          StampInt x1))))) x')
                                       (__proj__Val__item__v
                                          (RefType
                                             (StampInt,
                                               (fun x1 ->
                                                  Hidden.return
                                                    (even
                                                       (__proj__Int__item__v
                                                          StampInt x1))))) x'))
                                      + Prims.int_one)))) x),
                      (fun x' ->
                         Mu
                           ((Prims.of_int (2)), [], KindEnd,
                             [RefType
                                (StampInt,
                                  ((fun x1 ->
                                      Hidden.return
                                        (odd
                                           (__proj__Int__item__v StampInt x1)))))],
                             (RefType
                                (StampInt,
                                  (fun x1 ->
                                     Hidden.return
                                       (even
                                          (__proj__Int__item__v StampInt x1))))),
                             (Hidden.lift
                                (fun x'' ->
                                   Val
                                     (StampInt,
                                       (Int
                                          ((__proj__Int__item__v
                                              (__proj__Val__item__s
                                                 (RefType
                                                    (StampInt,
                                                      (fun x1 ->
                                                         Hidden.return
                                                           (odd
                                                              (__proj__Int__item__v
                                                                 StampInt x1)))))
                                                 x'')
                                              (__proj__Val__item__v
                                                 (RefType
                                                    (StampInt,
                                                      (fun x1 ->
                                                         Hidden.return
                                                           (odd
                                                              (__proj__Int__item__v
                                                                 StampInt x1)))))
                                                 x''))
                                             + Prims.int_one)))) x'),
                             (fun uu___ ->
                                End
                                  ((Prims.of_int (2)),
                                    [RefType
                                       (StampInt,
                                         ((fun x1 ->
                                             Hidden.return
                                               (even
                                                  (__proj__Int__item__v
                                                     StampInt x1)))));
                                    RefType
                                      (StampInt,
                                        ((fun x1 ->
                                            Hidden.return
                                              (odd
                                                 (__proj__Int__item__v
                                                    StampInt x1)))))]))))))))))])
type 'u communication =
  (Prims.nat * Prims.nat * label * (stamp, ('u, Obj.t) prim_val)
    Prims.dtuple2)
type 'u trace = 'u communication Prims.list
let rec (comm_is_choice :
  Prims.nat ->
    unit ->
      Obj.t session_type Prims.list ->
        Obj.t communication ->
          (label * (label Prims.list, global_session_kind,
            Obj.t session_type,
            (Obj.t, Obj.t) stamped_val Hidden.hidden ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
            FStar_Pervasives.dtuple4) Prims.list -> Prims.bool Hidden.hidden)
  =
  fun nparticipants ->
    fun u ->
      fun rec_contexts ->
        fun comm ->
          fun l ->
            match l with
            | [] -> Hidden.return false
            | (label1, FStar_Pervasives.Mkdtuple4 (k', l', ty, fn))::xs ->
                if
                  (FStar_Pervasives_Native.__proj__Mktuple4__item___3 comm) =
                    label1
                then
                  (Hidden.bind ())
                    (has_type'
                       (Prims.__proj__Mkdtuple2__item___1
                          (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                             comm)) ()
                       (Prims.__proj__Mkdtuple2__item___2
                          (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                             comm)) ty)
                    (fun b ->
                       if b
                       then Hidden.return true
                       else
                         comm_is_choice nparticipants () rec_contexts comm xs)
                else comm_is_choice nparticipants () rec_contexts comm xs
let rec (matching_choice :
  Prims.nat ->
    unit ->
      Obj.t session_type Prims.list ->
        label ->
          (label * (label Prims.list, global_session_kind,
            Obj.t session_type,
            (Obj.t, Obj.t) stamped_val Hidden.hidden ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
            FStar_Pervasives.dtuple4) Prims.list ->
            (label * (label Prims.list, global_session_kind,
              Obj.t session_type,
              (Obj.t, Obj.t) stamped_val Hidden.hidden ->
                (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
              FStar_Pervasives.dtuple4) FStar_Pervasives_Native.option)
  =
  fun nparticipants ->
    fun u ->
      fun rec_contexts ->
        fun comm_label ->
          fun l ->
            match l with
            | [] -> FStar_Pervasives_Native.None
            | (label1, FStar_Pervasives.Mkdtuple4 (l1, k, t, fn))::xs ->
                if label1 = comm_label
                then
                  FStar_Pervasives_Native.Some
                    (label1, (FStar_Pervasives.Mkdtuple4 (l1, k, t, fn)))
                else
                  matching_choice nparticipants () rec_contexts comm_label xs
let rec drop : 't . 't Prims.list -> Prims.nat -> 't Prims.list =
  fun l ->
    fun n ->
      match n with
      | uu___ when uu___ = Prims.int_zero -> l
      | uu___ -> drop (FStar_List_Tot_Base.tl l) (n - Prims.int_one)
type ('nparticipants, 'u, 'l, 'k, 'recuctx, 's) init_type = Obj.t
let rec (next_sess_no_recur :
  Prims.nat ->
    unit ->
      label Prims.list ->
        global_session_kind ->
          Obj.t session_type Prims.list ->
            (label Prims.list, Obj.t session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
                Obj.t FStar_Pervasives_Native.option ->
                  (global_session_kind, label Prims.list,
                    Obj.t session_type Prims.list,
                    (label Prims.list, Obj.t session_type Prims.list,
                      (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                      FStar_Pervasives.dtuple3 Prims.list,
                    (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                    FStar_Pervasives.dtuple5)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun s ->
                fun rec_init ->
                  match s with
                  | Choice (uu___, uu___6, uu___7, uu___8, uu___9) ->
                      FStar_Pervasives.Mkdtuple5
                        (KindChoice, l, rec_ctx, ctx, s)
                  | End (uu___, uu___6) ->
                      FStar_Pervasives.Mkdtuple5
                        (KindEnd, [], rec_ctx, ctx, s)
                  | Mu (uu___, uu___6, uu___7, uu___8, ty, init, and_then) ->
                      let new_ctx =
                        (FStar_Pervasives.Mkdtuple3 (l, rec_ctx, s)) :: ctx in
                      next_sess_no_recur nparticipants () uu___6 uu___7 (ty
                        :: rec_ctx) new_ctx
                        (and_then
                           (if FStar_Pervasives_Native.uu___is_Some rec_init
                            then
                              Obj.magic
                                (Obj.repr
                                   (FStar_Pervasives_Native.__proj__Some__item__v
                                      rec_init))
                            else Obj.magic (Obj.repr init)))
                        FStar_Pervasives_Native.None
let rec (next_sess :
  Prims.nat ->
    unit ->
      label Prims.list ->
        global_session_kind ->
          Obj.t session_type Prims.list ->
            (label Prims.list, Obj.t session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
                Obj.t FStar_Pervasives_Native.option ->
                  (global_session_kind, label Prims.list,
                    Obj.t session_type Prims.list,
                    (label Prims.list, Obj.t session_type Prims.list,
                      (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                      FStar_Pervasives.dtuple3 Prims.list,
                    (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                    FStar_Pervasives.dtuple5)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun s ->
                fun init ->
                  match s with
                  | Choice (uu___, uu___6, uu___7, uu___8, uu___9) ->
                      next_sess_no_recur nparticipants () l k rec_ctx ctx s
                        init
                  | Mu
                      (uu___, uu___6, uu___7, uu___8, uu___9, uu___10,
                       uu___11)
                      ->
                      next_sess_no_recur nparticipants () l k rec_ctx ctx s
                        init
                  | End (uu___, uu___6) ->
                      next_sess_no_recur nparticipants () l k rec_ctx ctx s
                        init
                  | Recur (uu___, uu___6, level, x) ->
                      let ref_sess = FStar_List_Tot_Base.index ctx level in
                      let new_ctx = drop ctx (Prims.int_one + level) in
                      let rec_ctx' =
                        FStar_Pervasives.__proj__Mkdtuple3__item___2 ref_sess in
                      next_sess nparticipants ()
                        (FStar_Pervasives.__proj__Mkdtuple3__item___1
                           ref_sess) KindMu
                        (FStar_Pervasives.__proj__Mkdtuple3__item___2
                           ref_sess) new_ctx
                        (FStar_Pervasives.__proj__Mkdtuple3__item___3
                           ref_sess)
                        (Obj.magic (FStar_Pervasives_Native.Some x))
let (apply_to_val :
  stamp ->
    unit ->
      Obj.t session_type ->
        Prims.nat ->
          label Prims.list ->
            global_session_kind ->
              Obj.t session_type Prims.list ->
                ((Obj.t, Obj.t) stamped_val Hidden.hidden ->
                   (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                  ->
                  (Obj.t, Obj.t) prim_val ->
                    (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
  =
  fun s ->
    fun u ->
      fun ty ->
        fun nparticipants ->
          fun l ->
            fun k ->
              fun rec_ctx ->
                fun fn ->
                  fun x ->
                    match ty with
                    | PrimType uu___ -> fn (Hidden.return (Val (s, x)))
                    | RefType (uu___, uu___6) ->
                        fn (Hidden.return (Val (s, x)))
let (comm_conforms :
  Prims.nat ->
    unit ->
      label Prims.list ->
        global_session_kind ->
          Obj.t session_type Prims.list ->
            (label Prims.list, Obj.t session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              Obj.t communication ->
                (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
                  Obj.t FStar_Pervasives_Native.option ->
                    (Prims.bool * (label Prims.list,
                      Obj.t session_type Prims.list, global_session_kind,
                      (label Prims.list, Obj.t session_type Prims.list,
                        (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                        FStar_Pervasives.dtuple3 Prims.list,
                      (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
                      FStar_Pervasives.dtuple5
                      FStar_Pervasives_Native.option) Hidden.hidden)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun comm ->
                fun s ->
                  fun init ->
                    let uu___ =
                      next_sess nparticipants () l k rec_ctx ctx s init in
                    match uu___ with
                    | FStar_Pervasives.Mkdtuple5
                        (uu___6, uu___7, rec_ctx', ctx', s') ->
                        (match s' with
                         | Choice (uu___8, uu___9, from, to1, labels) ->
                             if
                               (from <>
                                  (FStar_Pervasives_Native.__proj__Mktuple4__item___1
                                     comm))
                                 ||
                                 (to1 <>
                                    (FStar_Pervasives_Native.__proj__Mktuple4__item___2
                                       comm))
                             then
                               let ctxs =
                                 __proj__Choice__item__rec_contexts
                                   nparticipants uu___7 rec_ctx' uu___6 s' in
                               let c =
                                 matching_choice
                                   (__proj__Choice__item__nparticipants
                                      nparticipants uu___7 rec_ctx' uu___6 s')
                                   ()
                                   (__proj__Choice__item__rec_contexts
                                      nparticipants uu___7 rec_ctx' uu___6 s')
                                   (FStar_Pervasives_Native.__proj__Mktuple4__item___3
                                      comm)
                                   (__proj__Choice__item__l nparticipants
                                      uu___7 rec_ctx' uu___6 s') in
                               (if FStar_Pervasives_Native.uu___is_Some c
                                then
                                  (Hidden.bind ())
                                    (has_type'
                                       (Prims.__proj__Mkdtuple2__item___1
                                          (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                             comm)) ()
                                       (Prims.__proj__Mkdtuple2__item___2
                                          (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                             comm))
                                       (FStar_Pervasives.__proj__Mkdtuple4__item___3
                                          (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                             (FStar_Pervasives_Native.__proj__Some__item__v
                                                c))))
                                    (fun b ->
                                       if b
                                       then
                                         Hidden.return
                                           (true,
                                             (FStar_Pervasives_Native.Some
                                                (FStar_Pervasives.Mkdtuple5
                                                   ((FStar_Pervasives.__proj__Mkdtuple4__item___1
                                                       (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                          (FStar_Pervasives_Native.__proj__Some__item__v
                                                             c))), rec_ctx',
                                                     (FStar_Pervasives.__proj__Mkdtuple4__item___2
                                                        (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                           (FStar_Pervasives_Native.__proj__Some__item__v
                                                              c))), ctx',
                                                     (apply_to_val
                                                        (Prims.__proj__Mkdtuple2__item___1
                                                           (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                                              comm)) ()
                                                        (FStar_Pervasives.__proj__Mkdtuple4__item___3
                                                           (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                              (FStar_Pervasives_Native.__proj__Some__item__v
                                                                 c)))
                                                        nparticipants
                                                        (FStar_Pervasives.__proj__Mkdtuple4__item___1
                                                           (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                              (FStar_Pervasives_Native.__proj__Some__item__v
                                                                 c)))
                                                        (FStar_Pervasives.__proj__Mkdtuple4__item___2
                                                           (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                              (FStar_Pervasives_Native.__proj__Some__item__v
                                                                 c)))
                                                        rec_ctx'
                                                        (FStar_Pervasives.__proj__Mkdtuple4__item___4
                                                           (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                              (FStar_Pervasives_Native.__proj__Some__item__v
                                                                 c)))
                                                        (Prims.__proj__Mkdtuple2__item___2
                                                           (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                                              comm)))))))
                                       else
                                         Hidden.return
                                           (false,
                                             FStar_Pervasives_Native.None))
                                else
                                  Hidden.return
                                    (false, FStar_Pervasives_Native.None))
                             else
                               Hidden.return
                                 (false, FStar_Pervasives_Native.None)
                         | End (uu___8, uu___9) ->
                             Hidden.return
                               (false, FStar_Pervasives_Native.None)
                         | otherwise ->
                             Hidden.return
                               (false, FStar_Pervasives_Native.None))
let rec (trace_conforms :
  Prims.nat ->
    unit ->
      label Prims.list ->
        global_session_kind ->
          Obj.t session_type Prims.list ->
            (label Prims.list, Obj.t session_type Prims.list,
              (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session)
              FStar_Pervasives.dtuple3 Prims.list ->
              Obj.t trace ->
                (Obj.t, Obj.t, Obj.t, Obj.t, Obj.t) global_session ->
                  Obj.t FStar_Pervasives_Native.option ->
                    Prims.bool Hidden.hidden)
  =
  fun nparticipants ->
    fun u ->
      fun l ->
        fun k ->
          fun rec_ctx ->
            fun ctx ->
              fun tr ->
                fun s ->
                  fun init ->
                    match tr with
                    | [] -> Hidden.return true
                    | comm::coms ->
                        let uu___ =
                          next_sess nparticipants () l k rec_ctx ctx s init in
                        (match uu___ with
                         | FStar_Pervasives.Mkdtuple5
                             (uu___6, uu___7, rec_ctx', ctx', s') ->
                             (match s' with
                              | Choice
                                  (uu___8, uu___9, uu___10, uu___11, labels)
                                  ->
                                  let ctxs =
                                    __proj__Choice__item__rec_contexts
                                      nparticipants uu___7 rec_ctx' uu___6 s' in
                                  let c =
                                    matching_choice
                                      (__proj__Choice__item__nparticipants
                                         nparticipants uu___7 rec_ctx' uu___6
                                         s') ()
                                      (__proj__Choice__item__rec_contexts
                                         nparticipants uu___7 rec_ctx' uu___6
                                         s')
                                      (FStar_Pervasives_Native.__proj__Mktuple4__item___3
                                         comm)
                                      (__proj__Choice__item__l nparticipants
                                         uu___7 rec_ctx' uu___6 s') in
                                  if FStar_Pervasives_Native.uu___is_Some c
                                  then
                                    (Hidden.bind ())
                                      (has_type'
                                         (Prims.__proj__Mkdtuple2__item___1
                                            (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                               comm)) ()
                                         (Prims.__proj__Mkdtuple2__item___2
                                            (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                               comm))
                                         (FStar_Pervasives.__proj__Mkdtuple4__item___3
                                            (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                               (FStar_Pervasives_Native.__proj__Some__item__v
                                                  c))))
                                      (fun b ->
                                         if b
                                         then
                                           trace_conforms nparticipants ()
                                             (FStar_Pervasives.__proj__Mkdtuple4__item___1
                                                (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                   (FStar_Pervasives_Native.__proj__Some__item__v
                                                      c)))
                                             (FStar_Pervasives.__proj__Mkdtuple4__item___2
                                                (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                   (FStar_Pervasives_Native.__proj__Some__item__v
                                                      c))) ctxs ctx' coms
                                             (apply_to_val
                                                (Prims.__proj__Mkdtuple2__item___1
                                                   (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                                      comm)) ()
                                                (FStar_Pervasives.__proj__Mkdtuple4__item___3
                                                   (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                      (FStar_Pervasives_Native.__proj__Some__item__v
                                                         c))) nparticipants
                                                (FStar_Pervasives.__proj__Mkdtuple4__item___1
                                                   (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                      (FStar_Pervasives_Native.__proj__Some__item__v
                                                         c)))
                                                (FStar_Pervasives.__proj__Mkdtuple4__item___2
                                                   (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                      (FStar_Pervasives_Native.__proj__Some__item__v
                                                         c))) rec_ctx'
                                                (FStar_Pervasives.__proj__Mkdtuple4__item___4
                                                   (FStar_Pervasives_Native.__proj__Mktuple2__item___2
                                                      (FStar_Pervasives_Native.__proj__Some__item__v
                                                         c)))
                                                (Prims.__proj__Mkdtuple2__item___2
                                                   (FStar_Pervasives_Native.__proj__Mktuple4__item___4
                                                      comm)))
                                             FStar_Pervasives_Native.None
                                         else Hidden.return false)
                                  else Hidden.return false
                              | End (uu___8, uu___9) -> Hidden.return false
                              | otherwise -> Hidden.return false))
let (r' : Prims.bool Hidden.hidden) =
  trace_conforms (Prims.of_int (2)) () ["hello"] KindChoice (Obj.magic [])
    (Obj.magic [])
    (Obj.magic
       [(Prims.int_zero, Prims.int_one, "hello",
          (Prims.Mkdtuple2 (StampString, (String "world"))))])
    (Obj.magic
       (Choice
          ((Prims.of_int (2)), [], Prims.int_zero, Prims.int_one,
            [("hello",
               (FStar_Pervasives.Mkdtuple4
                  ([], KindEnd, (PrimType StampString),
                    ((fun uu___ -> End ((Prims.of_int (2)), []))))))])))
    (Obj.magic FStar_Pervasives_Native.None)
