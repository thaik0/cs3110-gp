let generated_prefix = "generated-"
let version = "v1"
let handwritten lvl = Level.name lvl

(* The difficulty has no '-' and %d writes each integer one way, so the first
   '-' after the version separates the two parts and no two (difficulty,
   seed) pairs share an id. *)
let generated ~difficulty ~seed =
  let lowercase c = c >= 'a' && c <= 'z' in
  if difficulty = "" || not (String.for_all lowercase difficulty) then
    invalid_arg
      (Printf.sprintf "Level_id.generated: invalid difficulty %S" difficulty);
  Printf.sprintf "%s%s-%s-%d" generated_prefix version difficulty seed
