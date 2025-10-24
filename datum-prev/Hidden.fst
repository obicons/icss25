module Hidden

open FStar.Ghost
module FA = FStar.All

private type k = | Key

noeq private type hidden_repr 'a = | MkHiddenRepr : (v : 'a) -> hidden_repr 'a

type hidden 'a = hidden_repr 'a

let mkhidden (x : 'a) : hidden 'a = MkHiddenRepr x

private let unhide (x : hidden 'a) : 'a = (MkHiddenRepr?.v x)

let (>>=) (x : hidden 'a) (f : (x' : 'a{mkhidden x' == x}) -> hidden 'b) : hidden 'b = f (unhide x)

let bind = (>>=)

let return (x : 'a) : hidden 'a = mkhidden x

let (>>) (x : hidden 'a) (y : hidden 'b) : hidden 'b = 
  x >>= (fun _ -> y)

let (<*>) (f : hidden ('a -> 'b)) (x : hidden 'a) : (hidden 'b) = 
  f >>= (fun f' -> x >>= (fun x' -> return (f' x')))

let lift (f : 'a -> 'b) (x : hidden 'a) : hidden 'b = 
  x >>= (fun x' -> return (f x'))

let lift2 (f : 'a -> 'b -> 'c) (x1 : hidden 'a) (x2 : hidden 'b) : hidden 'c = 
  (lift f x1) <*> x2

let erased_of_hidden (x : hidden 'a) : erased 'a = hide (unhide x)

let ml_of_hidden (x : hidden 'a) : FA.ML 'a = MkHiddenRepr?.v x

// Begin arithmetic and boolean operations.
let ( && ) : hidden bool -> hidden bool -> hidden bool = lift2 ( && )

let ( || ) : hidden bool -> hidden bool -> hidden bool = lift2 ( || )

let ( <= ) : hidden int -> hidden int -> hidden bool = lift2 ( <= )

let ( < ) : hidden int -> hidden int -> hidden bool = lift2 ( < )

let ( + ) : hidden int -> hidden int -> hidden int = lift2 ( + )

let eq (#a : eqtype) (x1 : hidden a) (x2 : hidden a) : hidden bool = 
  x1 >>= (fun x1' -> x2 >>= (fun x2' -> return (x1' = x2')))
