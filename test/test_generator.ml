module Level_adapter = Gameplay.Level_adapter
open OUnit2
module Generator = Generator_contract.Generator
module Level = Levels.Level

let unwrap = function
  | Ok value -> value
  | Error message -> assert_failure message

let solvable level =
  let adapted = unwrap (Level_adapter.of_level level) in
  Option.is_some (Escape.Solver.par (Level_adapter.level adapted))

let generate difficulty seed =
  unwrap (Generator.generate ~difficulty ~seed ~is_solvable:solvable)

let snapshot level = (Level.name level, Level.to_rows level, Level.tiles level)

let check_difficulty difficulty height barriers =
  let levels =
    List.map (generate difficulty) [ min_int; -10; 0; 1; 42; max_int ]
  in
  List.iter
    (fun level ->
      assert_equal height (Level.height level);
      assert_bool "width cap" (Level.width level <= 30);
      let tiles = List.map snd (Level.tiles level) in
      let count f = List.length (List.filter f tiles) in
      assert_equal
        ((barriers + 1) / 2)
        (count (function Level.Key _ -> true | _ -> false));
      assert_equal (barriers / 2)
        (count (function Level.Gate (_, false) -> true | _ -> false));
      assert_equal 0
        (count (function Level.Gate (_, true) -> true | _ -> false)))
    levels;
  assert_bool "seeds vary the layout"
    (List.length (List.sort_uniq compare (List.map Level.to_rows levels)) > 1)

let () =
  run_test_tt_main
    ("generator"
    >::: [
           ("easy" >:: fun _ -> check_difficulty Generator.Easy 7 1);
           ("medium" >:: fun _ -> check_difficulty Generator.Medium 11 3);
           ("hard" >:: fun _ -> check_difficulty Generator.Hard 17 6);
           ( "same seed" >:: fun _ ->
             let first = generate Generator.Hard 42 in
             Random.init 92;
             ignore (Random.bits ());
             let second = generate Generator.Hard 42 in
             assert_equal (snapshot first) (snapshot second);
             assert_equal "generated-hard-42" (Level.name first) );
           ( "retry then succeed" >:: fun _ ->
             let calls = ref 0 in
             let is_solvable level =
               incr calls;
               !calls > 1 && solvable level
             in
             ignore
               (unwrap
                  (Generator.generate ~difficulty:Generator.Medium ~seed:42
                     ~is_solvable));
             assert_equal 2 !calls );
           ( "retry exhaustion" >:: fun _ ->
             let calls = ref 0 in
             let is_solvable _ =
               incr calls;
               false
             in
             let result =
               Generator.generate ~difficulty:Generator.Easy ~seed:42
                 ~is_solvable
             in
             assert_bool "generation fails after exhausting retries"
               (Result.is_error result);
             assert_equal 20 !calls );
         ])
