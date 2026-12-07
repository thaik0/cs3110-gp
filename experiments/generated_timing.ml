(* The MS3 timing experiment: is the solver fast enough on generated levels?

   For each difficulty, generate levels from a range of seeds, adapt them the
   same way the game does, and time [Solver.search], which computes par and
   every hint. Reports par, states, and time per difficulty, with the slowest
   level. MS2's result (docs/solver.md) was that 6 keys plus switches in a
   30 x 30 room solve in about 0.2 s.

   Run with:  dune exec experiments/generated_timing.exe [seeds]
   where [seeds] (default 50) is how many seeds to try per difficulty. *)

module G = Gameplay.Generated

(* The generator the game uses, connected at [Generated.current]. *)
let generate = G.current

(* [time f] is [(f (), seconds)], repeating [f] until at least 0.05 s have
   passed so that fast solves are measured accurately. *)
let time f =
  let start = Sys.time () in
  let result = f () in
  let runs = ref 1 in
  while Sys.time () -. start < 0.05 do
    ignore (f ());
    incr runs
  done;
  (result, (Sys.time () -. start) /. float_of_int !runs)

type sample = { seed : int; par : int; states : int; ms : float }

(* [measure difficulty seed] is the solver's result on that generated level,
   or an error saying why there is none. *)
let measure difficulty seed =
  match generate ~difficulty ~seed with
  | Error message -> Error ("generation failed: " ^ message)
  | Ok source -> (
      match Gameplay.Level_adapter.of_level source with
      | Error message -> Error ("adapter rejected: " ^ message)
      | Ok adapter -> (
          let lvl = Gameplay.Level_adapter.level adapter in
          let start = Escape.Rules.init lvl in
          let result, secs = time (fun () -> Escape.Solver.search start) in
          match result.path with
          | None -> Error "unsolvable"
          | Some path ->
              Ok
                {
                  seed;
                  par = List.length path;
                  states = result.explored;
                  ms = secs *. 1000.;
                }))

let mean f samples =
  List.fold_left (fun acc s -> acc +. f s) 0. samples
  /. float_of_int (List.length samples)

let report difficulty count =
  let results =
    List.init count (fun i -> (i + 1, measure difficulty (i + 1)))
  in
  let samples = List.filter_map (fun (_, r) -> Result.to_option r) results in
  List.iter
    (fun (seed, r) ->
      match r with
      | Error message ->
          Printf.printf "  %s seed %d: %s\n"
            (G.difficulty_name difficulty)
            seed message
      | Ok _ -> ())
    results;
  match samples with
  | [] ->
      Printf.printf "%-8s no levels solved\n%!"
        (G.difficulty_name difficulty)
  | _ ->
      let slowest =
        List.fold_left
          (fun a b -> if b.ms > a.ms then b else a)
          (List.hd samples) samples
      in
      let max f = List.fold_left (fun acc s -> Int.max acc (f s)) 0 samples in
      Printf.printf "%-8s %6d %6d %8.1f %6d %10.0f %8d %9.2f %9.2f %6d\n%!"
        (G.difficulty_name difficulty) count (List.length samples)
        (mean (fun s -> float_of_int s.par) samples)
        (max (fun s -> s.par))
        (mean (fun s -> float_of_int s.states) samples)
        (max (fun s -> s.states))
        (mean (fun s -> s.ms) samples)
        slowest.ms slowest.seed

let () =
  let count =
    if Array.length Sys.argv > 1 then int_of_string Sys.argv.(1) else 50
  in
  if generate == G.unavailable then
    print_endline
      "The generator is not connected yet: set [Generated.current] in \
       lib/integration/generated.ml."
  else begin
    Printf.printf "%-8s %6s %6s %8s %6s %10s %8s %9s %9s %6s\n" "level" "seeds"
      "solved" "par" "max" "states" "max" "ms" "max ms" "seed";
    List.iter (fun d -> report d count) [ G.Easy; G.Medium; G.Hard ]
  end
