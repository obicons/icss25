module P

open FStar.String
open FStar.Char
open FStar.Option

private let digit_of_char (x : char) : option int =
  match string_of_char x with
  | "0" -> Some 0
  | "1" -> Some 1
  | "2" -> Some 2
  | "3" -> Some 3
  | "4" -> Some 4
  | "5" -> Some 5
  | "6" -> Some 6
  | "7" -> Some 7
  | "8" -> Some 8
  | "9" -> Some 9
  | _ -> None

let rec nat_of_string' (str : list char) (acc : nat) : option nat =
  match str with 
  | [] -> Some acc
  | d :: ds -> 
    let k = digit_of_char d in
    if Some? k then 
      nat_of_string' ds ((Some?.v k) + FStar.Mul.op_Star acc 10)
    else None

let nat_of_string (str : string) : option nat =
  nat_of_string' (list_of_string str) 0

let mult (x : char) : int =
  match x with 
  | '-' -> -1
  | otherwise -> 1

let remove_minus (x : list char) : list char =
  match x with 
  | '-' :: rst -> rst
  | _ -> x

let int_of_string (str : string) : option int = 
  let data = list_of_string str in
  match data with 
  | [] -> None
  | k :: ks ->
    match (nat_of_string' (remove_minus data) 0) with 
      | Some n -> Some (n `op_Multiply` (mult k))
      | None -> None
