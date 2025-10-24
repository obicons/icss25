module Foo

module L = FStar.List.Tot.Base
module S = FStar.String
module H = Hidden
open FStar.Parse

let _ = FStar.String.split [' '] "foo bar"

let rec sublist (l : list 'a) (s : nat{s <= L.length l}) (len : nat{s + len <= L.length l}) : Tot (r : list 'a{L.length r = len}) (decreases L.length l) = 
  match l with
  | [] -> []
  | x :: xs -> 
    if s = 0 then
      if len > 0 then
       x :: sublist xs 0 (len - 1)
      else 
        []
    else
      sublist xs (s - 1) len

type t = {age: nat; foo: int}

let rec map' (l : list 'a) (f : 'a -> option 'b) : option (list 'b) = 
  match l with 
  | [] -> Some []
  | x :: xs -> 
    let y' = f x in 
    let xs' = map' xs f in
    if Some? y' && Some? xs' then
      Some ((Some?.v y') :: (Some?.v xs'))
    else None

let g = H.return 42

let f (x : int) : int = x + 1

let y = H.lift f g
let _ = assert (y == H.return 43)

[@@expect_failure]
let _ = g + 1

let f' (b : bool) : nat = 
  match b with 
  | true -> 42
  | _ -> 0

let x = H.return true

let f'x = H.lift f' x

let _ = assert (f'x == H.return 42)

let _ = let open Hidden in (H.return 42) < (H.return 44)

let _ = 4 < 5
