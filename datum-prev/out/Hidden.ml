open Prims
type k =
  | Key 
let (uu___is_Key : k -> Prims.bool) = fun projectee -> true
type 'a hidden_repr =
  | MkHiddenRepr of 'a 
let uu___is_MkHiddenRepr : 'a . 'a hidden_repr -> Prims.bool =
  fun projectee -> true
let __proj__MkHiddenRepr__item__v : 'a . 'a hidden_repr -> 'a =
  fun projectee -> match projectee with | MkHiddenRepr v -> v
type 'a hidden = 'a hidden_repr
let mkhidden : 'a . 'a -> 'a hidden = fun x -> MkHiddenRepr x
let unhide : 'a . 'a hidden -> 'a = fun x -> __proj__MkHiddenRepr__item__v x
let op_Greater_Greater_Equals :
  'a 'b . 'a hidden -> ('a -> 'b hidden) -> 'b hidden =
  fun x -> fun f -> f (unhide x)
let bind :
  'uuuuu 'uuuuu1 .
    unit -> 'uuuuu hidden -> ('uuuuu -> 'uuuuu1 hidden) -> 'uuuuu1 hidden
  = fun uu___ -> op_Greater_Greater_Equals
let return : 'a . 'a -> 'a hidden = fun x -> mkhidden x
let op_Greater_Greater : 'a 'b . 'a hidden -> 'b hidden -> 'b hidden =
  fun x -> fun y -> op_Greater_Greater_Equals x (fun uu___ -> y)
let op_Less_Star_Greater :
  'a 'b . ('a -> 'b) hidden -> 'a hidden -> 'b hidden =
  fun f ->
    fun x ->
      op_Greater_Greater_Equals f
        (fun f' -> op_Greater_Greater_Equals x (fun x' -> return (f' x')))
let lift : 'a 'b . ('a -> 'b) -> 'a hidden -> 'b hidden =
  fun f -> fun x -> op_Greater_Greater_Equals x (fun x' -> return (f x'))
let lift2 :
  'a 'b 'c . ('a -> 'b -> 'c) -> 'a hidden -> 'b hidden -> 'c hidden =
  fun f -> fun x1 -> fun x2 -> op_Less_Star_Greater (lift f x1) x2
let ml_of_hidden : 'a . 'a hidden -> 'a =
  fun x -> __proj__MkHiddenRepr__item__v x
let (op_Amp_Amp :
  Prims.bool hidden -> Prims.bool hidden -> Prims.bool hidden) = lift2 (&&)
let (op_Bar_Bar :
  Prims.bool hidden -> Prims.bool hidden -> Prims.bool hidden) = lift2 (||)
let (op_Less_Equals :
  Prims.int hidden -> Prims.int hidden -> Prims.bool hidden) = lift2 (<=)
let (op_Less : Prims.int hidden -> Prims.int hidden -> Prims.bool hidden) =
  lift2 (<)
let (op_Plus : Prims.int hidden -> Prims.int hidden -> Prims.int hidden) =
  lift2 (+)
let eq : 'a . 'a hidden -> 'a hidden -> Prims.bool hidden =
  fun x1 ->
    fun x2 ->
      op_Greater_Greater_Equals x1
        (fun x1' ->
           op_Greater_Greater_Equals x2 (fun x2' -> return (x1' = x2')))
