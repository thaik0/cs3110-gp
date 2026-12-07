(* The solver on real levels: the handwritten demo, Matthew's MS2 benchmarks,
   and generated levels. Each level goes through the same path as in the game
   (level file or generator, then Level_adapter, then the solver), and every
   hint is judged with the real rules by [Solver_check]. *)

open OUnit2
module G = Gameplay.Generated
module A = Gameplay.Level_adapter

(* The generator the game uses. Until the real one is connected at
   [Generated.current], the generated-level tests are skipped, not passed. *)
let generate = G.current

(* Seeds checked for each difficulty. Following hints costs one solve per
   move, so the wide sweep is in experiments/generated_timing.ml instead. *)
let seeds = [ 1; 2; 3; 42; 3110 ]

let get = function Ok x -> x | Error message -> assert_failure message

let adapt source = A.level (get (A.of_level source))

let load path =
  adapt
    (get
       (Result.map_error Levels.Level_file.error_to_string
          (Levels.Level_file.load path)))

let check_file ?par path =
  path >:: fun _ ->
  let actual = Solver_check.follow_hints (load path) in
  match par with
  | None -> ()
  | Some expected -> assert_equal expected actual ~printer:string_of_int

let file_tests =
  "handwritten and benchmark levels"
  >::: [
         (* par 20 was worked out by hand in docs/level_format.md *)
         check_file ~par:20 "../levels/demo.txt";
       ]
       @ List.init 5 (fun i ->
             (* Matthew's witness paths show par = n * (2 * (height - 3) + 6)
                for locks-n; test_benchmarks.ml checks that value *)
             check_file (Printf.sprintf "../benchmarks/locks-%d.txt" (i + 1)))

let generated_tests =
  "generated levels"
  >::: List.concat_map
         (fun difficulty ->
           List.map
             (fun seed ->
               Printf.sprintf "%s seed %d" (G.difficulty_name difficulty) seed
               >:: fun _ ->
               skip_if (generate == G.unavailable)
                 "generator not connected yet";
               let level () = adapt (get (generate ~difficulty ~seed)) in
               let par = Solver_check.follow_hints (level ()) in
               (* the same difficulty and seed must get the same par, or the
                  saved best scores would compare different levels *)
               assert_equal (Some par)
                 (Escape.Solver.par (level ()))
                 ~printer:(function None -> "None" | Some n -> string_of_int n))
             seeds)
         [ G.Easy; G.Medium; G.Hard ]

let () =
  run_test_tt_main
    ("solver on real levels" >::: [ file_tests; generated_tests ])
