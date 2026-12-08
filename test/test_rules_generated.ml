(* MS3 rules checks on generated levels (owner: Naman Soni).

   test_rules.ml checks each rule on tiny hand drawn grids. This file checks
   that the same rules hold up on levels the generator actually produces,
   after they pass through the level adapter:

   1. the solver's path replays through Engine and wins in exactly par moves;
   2. long random games with undo and restart never break a rule;
   3. no reachable state is a soft lock (the player can always still win);
   4. undo and restart fully reset keys and switches on generated layouts;
   5. the adapter keeps keys and switches with the same label separate. *)

open OUnit2
open Escape
module G = Gameplay.Generated
module A = Gameplay.Level_adapter
module L = Levels.Level

let get = function
  | Ok x -> x
  | Error e -> assert_failure e

(* [generated difficulty seed] is the rules level the real generator makes
   for that seed, plus its par. *)
let generated difficulty seed =
  let adapter, _, par =
    get (G.prepare ~generate:G.current { G.difficulty; seed })
  in
  (A.level adapter, par)

let tag difficulty seed =
  Printf.sprintf "%s seed %d" (G.difficulty_name difficulty) seed

(* [assert_legal msg s] fails unless the player stands somewhere the rules
   allow: in bounds, not on a wall, not on a door without its key, and not
   on a closed gate. *)
let assert_legal msg s =
  let lvl = Rules.level s in
  let p = Rules.player s in
  assert_bool (msg ^ ": player out of bounds") (Rules.in_bounds lvl p);
  match Rules.tile_at lvl p with
  | Rules.Wall -> assert_failure (msg ^ ": player on a wall")
  | Rules.Door n when not (Rules.has_key s n) ->
      assert_failure (msg ^ ": player on a locked door")
  | Rules.Gate n when not (Rules.gate_open s n) ->
      assert_failure (msg ^ ": player on a closed gate")
  | _ -> ()

let same_situation a b =
  Rules.compare_key (Rules.key a) (Rules.key b) = 0
  && Rules.moves a = Rules.moves b

let seeds n = List.init n Fun.id

(* Every combination of difficulty and seed a test runs on. *)
let cases =
  List.map (fun s -> (G.Easy, s)) (seeds 25)
  @ List.map (fun s -> (G.Medium, s)) (seeds 15)
  @ List.map (fun s -> (G.Hard, s)) (seeds 5)

(* 1. The solver's path is legal in the real engine and wins in par. *)
let replay_solver_path (difficulty, seed) =
  let msg = tag difficulty seed in
  let lvl, par = generated difficulty seed in
  let path =
    match Solver.solve (Rules.init lvl) with
    | Some p -> p
    | None -> assert_failure (msg ^ ": generated level has no solution")
  in
  let game =
    List.fold_left
      (fun g d ->
        match Engine.step g d with
        | g', None ->
            assert_legal msg (Engine.current g');
            g'
        | _, Some _ -> assert_failure (msg ^ ": solver move was blocked"))
      (Engine.start lvl) path
  in
  assert_bool (msg ^ ": solver path did not win") (Engine.is_won game);
  assert_equal ~printer:string_of_int ~msg par (Rules.moves (Engine.current game))

(* 2. Random games with undo and restart. [history] mirrors what the engine
   should remember, so every undo can be checked against it. *)
let random_game (difficulty, seed) =
  let msg = tag difficulty seed in
  let lvl, _ = generated difficulty seed in
  let rng = Random.State.make [| seed; 3110 |] in
  let game = ref (Engine.start lvl) in
  let history = ref [ Engine.current !game ] in
  for _ = 1 to 300 do
    let roll = Random.State.int rng 20 in
    if roll = 0 then begin
      game := Engine.restart !game;
      history := [ Engine.current !game ];
      assert_bool (msg ^ ": restart is not the start")
        (same_situation (Engine.current !game) (Rules.init lvl));
      assert_bool (msg ^ ": undo possible after restart") (not (Engine.can_undo !game))
    end
    else if roll <= 3 then begin
      match (Engine.undo !game, !history) with
      | None, [ _ ] -> ()
      | None, _ -> assert_failure (msg ^ ": undo refused with moves to undo")
      | Some _, [ _ ] -> assert_failure (msg ^ ": undo past the start")
      | Some g, _ :: (prev :: _ as rest) ->
          assert_bool (msg ^ ": undo did not restore the earlier state")
            (same_situation prev (Engine.current g));
          game := g;
          history := rest
      | Some _, [] -> assert_failure "history is never empty"
    end
    else begin
      let d = List.nth Rules.all_directions (Random.State.int rng 4) in
      match Engine.step !game d with
      | g, None ->
          game := g;
          history := Engine.current g :: !history
      | g, Some _ ->
          assert_bool (msg ^ ": a blocked move changed the game") (g == !game)
    end;
    let s = Engine.current !game in
    assert_legal msg s;
    assert_equal ~printer:string_of_int ~msg:(msg ^ ": move count")
      (List.length !history - 1) (Rules.moves s)
  done

(* 3. Explore every reachable state; each one must still be winnable. *)
let no_soft_locks (difficulty, seed) =
  let msg = tag difficulty seed in
  let lvl, _ = generated difficulty seed in
  let module Seen = Set.Make (struct
    type t = Rules.key

    let compare = Rules.compare_key
  end) in
  let seen = ref (Seen.singleton (Rules.key (Rules.init lvl))) in
  let queue = Queue.create () in
  Queue.add (Rules.init lvl) queue;
  while not (Queue.is_empty queue) do
    let s = Queue.pop queue in
    if (not (Rules.is_won s)) && Solver.hint s = None then
      assert_failure
        (Printf.sprintf "%s: soft lock at row %d col %d" msg (Rules.player s).row
           (Rules.player s).col);
    List.iter
      (fun (_, s') ->
        let k = Rules.key s' in
        if not (Seen.mem k !seen) then begin
          seen := Seen.add k !seen;
          Queue.add s' queue
        end)
      (Rules.next_states s)
  done

(* 4. Walk the whole solver path. Every time a move picks up a key or flips a
   switch, check that undoing that move and restarting both put it back,
   then keep walking forward from the real game. Medium and hard levels have
   gates, so they must reach at least one switch. *)
let undo_resets_items (difficulty, seed) =
  let msg = tag difficulty seed in
  let lvl, _ = generated difficulty seed in
  let path = Option.get (Solver.solve (Rules.init lvl)) in
  let key_checks = ref 0 and switch_checks = ref 0 in
  let check_undo_and_restart before g' =
    let undone = Engine.current (Option.get (Engine.undo g')) in
    assert_bool (msg ^ ": undo did not restore keys and switches")
      (same_situation before undone);
    assert_bool (msg ^ ": restart kept items")
      (same_situation (Engine.current (Engine.restart g')) (Rules.init lvl))
  in
  let rec walk g = function
    | [] -> ()
    | d :: rest ->
        let before = Engine.current g in
        let g', _ = Engine.step g d in
        let after = Engine.current g' in
        if Rules.keys_held before <> Rules.keys_held after then begin
          incr key_checks;
          check_undo_and_restart before g'
        end;
        (match Rules.tile_at lvl (Rules.player after) with
        | Rules.Switch n ->
            incr switch_checks;
            assert_bool (msg ^ ": stepping on a switch did not flip its gates")
              (Rules.gate_open before n <> Rules.gate_open after n);
            check_undo_and_restart before g';
            let undone = Engine.current (Option.get (Engine.undo g')) in
            assert_equal ~msg:(msg ^ ": undo did not restore the gate")
              (Rules.gate_open before n) (Rules.gate_open undone n)
        | _ -> ());
        walk g' rest
  in
  walk (Engine.start lvl) path;
  assert_bool (msg ^ ": no key pickup was checked") (!key_checks > 0);
  if difficulty <> G.Easy then
    assert_bool (msg ^ ": no switch was checked") (!switch_checks > 0)

(* 5. A key and a switch can share a label in a level file. The adapter maps
   them to the same number, so the rules must keep keys and switches
   separate: the key must not open the gate and the switch must not open
   the door. *)
let shared_labels _ =
  let w = L.Wall in
  let source =
    get
      (L.make ~name:"shared" ~start:{ row = 1; col = 1 }
         [
           [ w; w; w; w; w; w; w ];
           [ w; L.Floor; L.Key "red"; L.Gate ("red", false); L.Door "red"; L.Exit; w ];
           [ w; L.Switch "red"; L.Floor; L.Floor; L.Floor; L.Floor; w ];
           [ w; w; w; w; w; w; w ];
         ])
  in
  let lvl = A.level (get (A.of_level source)) in
  let s = Rules.init lvl in
  let step s d =
    match Rules.move s d with
    | Rules.Moved s' -> s'
    | Rules.Blocked _ -> assert_failure "move was blocked"
  in
  let with_key = step s Rules.Right in
  (match Rules.move with_key Rules.Right with
  | Rules.Blocked (Rules.Closed_gate _) -> ()
  | _ -> assert_failure "the key opened the gate");
  let with_switch = step (step with_key Rules.Left) Rules.Down in
  assert_bool "switch did not open the gate" (Rules.gate_open with_switch 0);
  let no_key = step s Rules.Down in
  assert_bool "switch gave a key" (not (Rules.has_key no_key 0));
  let won =
    List.fold_left step with_switch [ Rules.Up; Rules.Right; Rules.Right; Rules.Right; Rules.Right ]
  in
  assert_bool "could not win with both key and switch" (Rules.is_won won)

let per_case name f subset =
  name
  >::: List.map
         (fun ((d, s) as c) -> tag d s >:: fun _ -> f c)
         subset

let () =
  run_test_tt_main
    ("rules on generated levels"
    >::: [
           per_case "solver path replays in par" replay_solver_path cases;
           per_case "random games keep every rule" random_game cases;
           per_case "no soft locks"
             no_soft_locks
             (List.filter (fun (d, _) -> d <> G.Hard) cases);
           per_case "undo and restart reset items" undo_resets_items cases;
           "key and switch with the same label" >:: shared_labels;
         ])
