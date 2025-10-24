open Prims
let (digit_of_char :
  FStar_Char.char -> Prims.int FStar_Pervasives_Native.option) =
  fun x ->
    match FStar_String.string_of_char x with
    | "0" -> FStar_Pervasives_Native.Some Prims.int_zero
    | "1" -> FStar_Pervasives_Native.Some Prims.int_one
    | "2" -> FStar_Pervasives_Native.Some (Prims.of_int (2))
    | "3" -> FStar_Pervasives_Native.Some (Prims.of_int (3))
    | "4" -> FStar_Pervasives_Native.Some (Prims.of_int (4))
    | "5" -> FStar_Pervasives_Native.Some (Prims.of_int (5))
    | "6" -> FStar_Pervasives_Native.Some (Prims.of_int (6))
    | "7" -> FStar_Pervasives_Native.Some (Prims.of_int (7))
    | "8" -> FStar_Pervasives_Native.Some (Prims.of_int (8))
    | "9" -> FStar_Pervasives_Native.Some (Prims.of_int (9))
    | uu___ -> FStar_Pervasives_Native.None
let rec (nat_of_string' :
  FStar_Char.char Prims.list ->
    Prims.nat -> Prims.nat FStar_Pervasives_Native.option)
  =
  fun str ->
    fun acc ->
      match str with
      | [] -> FStar_Pervasives_Native.Some acc
      | d::ds ->
          let k = digit_of_char d in
          if FStar_Pervasives_Native.uu___is_Some k
          then
            nat_of_string' ds
              ((FStar_Pervasives_Native.__proj__Some__item__v k) +
                 (acc * (Prims.of_int (10))))
          else FStar_Pervasives_Native.None
let (nat_of_string :
  Prims.string -> Prims.nat FStar_Pervasives_Native.option) =
  fun str -> nat_of_string' (FStar_String.list_of_string str) Prims.int_zero
let (mult : FStar_Char.char -> Prims.int) =
  fun x ->
    match x with | 45 -> (Prims.of_int (-1)) | otherwise -> Prims.int_one
let (remove_minus : FStar_Char.char Prims.list -> FStar_Char.char Prims.list)
  = fun x -> match x with | 45::rst -> rst | uu___ -> x
let (int_of_string :
  Prims.string -> Prims.int FStar_Pervasives_Native.option) =
  fun str ->
    let data = FStar_String.list_of_string str in
    match data with
    | [] -> FStar_Pervasives_Native.None
    | k::ks ->
        (match nat_of_string' (remove_minus data) Prims.int_zero with
         | FStar_Pervasives_Native.Some n ->
             FStar_Pervasives_Native.Some (n * (mult k))
         | FStar_Pervasives_Native.None -> FStar_Pervasives_Native.None)
