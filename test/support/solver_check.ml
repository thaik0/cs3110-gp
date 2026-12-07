open OUnit2
open Escape

let distance s = Option.map List.length (Solver.solve s)

let string_of_distance = function
  | None -> "unsolvable"
  | Some d -> string_of_int d

(* [step s d] is the state after move [d], failing the test if the rules
   block it: a hint must always be a legal move. *)
let step s d =
  match Rules.move s d with
  | Rules.Moved s' -> s'
  | Rules.Blocked _ -> assert_failure "the hint is a blocked move"

let check_hint s =
  match (distance s, Solver.hint s) with
  | None, None | Some 0, None -> ()
  | None, Some _ -> assert_failure "hint given on an unsolvable state"
  | Some 0, Some _ -> assert_failure "hint given after escaping"
  | Some _, None -> assert_failure "no hint on a solvable state"
  | Some d, Some h ->
      assert_equal
        (Some (d - 1))
        (distance (step s h))
        ~printer:string_of_distance
        ~msg:"the hint does not move one step closer"

let follow_hints lvl =
  match Solver.par lvl with
  | None -> assert_failure "level has no par (unsolvable)"
  | Some par ->
      (* [n] moves taken so far; stopping past [par] keeps a wrong hint that
         goes in circles from looping forever *)
      let rec go s n =
        if Rules.is_won s then n
        else if n >= par then assert_failure "hints did not escape within par"
        else
          match Solver.hint s with
          | None -> assert_failure "no hint before escaping"
          | Some d -> go (step s d) (n + 1)
      in
      assert_equal par
        (go (Rules.init lvl) 0)
        ~printer:string_of_int
        ~msg:"following hints did not take exactly par moves";
      par
