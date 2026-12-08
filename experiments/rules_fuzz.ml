(* Stress the rules and engine on generated levels.
   For each difficulty and seed: replay the solver path through Engine,
   then do long random walks with undo and restart, checking invariants
   after every step, and count soft locks (reachable states with no win). *)
open Escape
module G = Gameplay.Generated
module A = Gameplay.Level_adapter

let fails = ref 0
let fail fmt = Printf.ksprintf (fun s -> incr fails; print_endline ("FAIL " ^ s)) fmt

let check_state tag s =
  let lvl = Rules.level s in
  let p = Rules.player s in
  if not (Rules.in_bounds lvl p) then fail "%s: player out of bounds" tag
  else
    match Rules.tile_at lvl p with
    | Rules.Wall -> fail "%s: player on wall" tag
    | Rules.Door n when not (Rules.has_key s n) -> fail "%s: on locked door" tag
    | Rules.Gate n when not (Rules.gate_open s n) -> fail "%s: on closed gate" tag
    | _ -> ()

let random_dir st = List.nth Rules.all_directions (Random.State.int st 4)

(* All states reachable from the start (by key); how many cannot win? *)
let soft_locks lvl =
  let module KM = Map.Make (struct
    type t = Rules.key
    let compare = Rules.compare_key
  end) in
  let seen = ref KM.empty in
  let q = Queue.create () in
  let s0 = Rules.init lvl in
  seen := KM.add (Rules.key s0) s0 !seen;
  Queue.add s0 q;
  while not (Queue.is_empty q) do
    let s = Queue.pop q in
    List.iter
      (fun (_, s') ->
        let k = Rules.key s' in
        if not (KM.mem k !seen) then (
          seen := KM.add k s' !seen;
          Queue.add s' q))
      (Rules.next_states s)
  done;
  let total = KM.cardinal !seen in
  let stuck =
    KM.fold (fun _ s acc -> if Solver.hint s = None && not (Rules.is_won s) then acc + 1 else acc) !seen 0
  in
  (total, stuck)

let run difficulty seeds walks steps =
  let name = G.difficulty_name difficulty in
  let gen_ok = ref 0 and locked_levels = ref 0 and total_states = ref 0 and stuck_states = ref 0 in
  for seed = 0 to seeds - 1 do
    match G.prepare ~generate:G.current { G.difficulty; seed } with
    | Error e -> fail "%s seed %d: %s" name seed e
    | Ok (adapter, _, par) ->
        incr gen_ok;
        let lvl = A.level adapter in
        let tag = Printf.sprintf "%s/%d" name seed in
        (* 1. solver path replays through the engine and wins in par *)
        (match Solver.solve (Rules.init lvl) with
        | None -> fail "%s: no path but par %d" tag par
        | Some path ->
            let g =
              List.fold_left
                (fun g d ->
                  match Engine.step g d with
                  | g', None -> check_state tag (Engine.current g'); g'
                  | g', Some _ -> fail "%s: solver move blocked" tag; g')
                (Engine.start lvl) path
            in
            if not (Engine.is_won g) then fail "%s: solver path did not win" tag;
            if Rules.moves (Engine.current g) <> par then fail "%s: moves <> par" tag);
        (* 2. random walks with undo/restart *)
        let st = Random.State.make [| seed; 7 |] in
        for _ = 1 to walks do
          let g = ref (Engine.start lvl) in
          let hist = ref [ Engine.current !g ] in
          for _ = 1 to steps do
            let r = Random.State.int st 20 in
            if r = 0 then (
              g := Engine.restart !g;
              hist := [ Engine.current !g ];
              if Rules.compare_key (Rules.key (Engine.current !g)) (Rules.key (Rules.init lvl)) <> 0
              then fail "%s: restart differs from init" tag;
              if Engine.can_undo !g then fail "%s: undo after restart" tag)
            else if r <= 3 then (
              match Engine.undo !g with
              | None -> if List.length !hist <> 1 then fail "%s: undo None with history" tag
              | Some g' ->
                  g := g';
                  hist := List.tl !hist;
                  let expected = List.hd !hist in
                  if Rules.compare_key (Rules.key expected) (Rules.key (Engine.current g')) <> 0
                     || Rules.moves expected <> Rules.moves (Engine.current g')
                  then fail "%s: undo did not restore state" tag)
            else (
              let before = Engine.current !g in
              match Engine.step !g (random_dir st) with
              | g', None ->
                  g := g';
                  hist := Engine.current g' :: !hist;
                  if Rules.moves (Engine.current g') <> Rules.moves before + 1 then fail "%s: move count" tag
              | g', Some _ ->
                  if g' != !g then fail "%s: blocked move changed game" tag);
            let s = Engine.current !g in
            check_state tag s;
            if Rules.moves s <> List.length !hist - 1 then fail "%s: moves <> history" tag
          done
        done;
        (* 3. soft locks *)
        let total, stuck = soft_locks lvl in
        total_states := !total_states + total;
        stuck_states := !stuck_states + stuck;
        if stuck > 0 then begin
          incr locked_levels;
          fail "%s: %d reachable states are soft locks" tag stuck
        end
  done;
  Printf.printf "%-6s %d/%d generated, %d levels with soft locks, %d of %d reachable states stuck\n%!"
    name !gen_ok seeds !locked_levels !stuck_states !total_states

(* Exits with status 1 if any check failed or any soft lock was found, so
   scripts and CI can tell a bad run from a good one. Pass "quick" for a
   smaller run: dune exec experiments/rules_fuzz.exe -- quick *)
let () =
  let quick = Array.length Sys.argv > 1 && Sys.argv.(1) = "quick" in
  if quick then begin
    run G.Easy 20 5 200;
    run G.Medium 10 3 300;
    run G.Hard 3 2 400
  end
  else begin
    run G.Easy 200 20 200;
    run G.Medium 200 10 300;
    run G.Hard 100 5 400
  end;
  Printf.printf "%d failures\n" !fails;
  if !fails > 0 then exit 1
