open OUnit2
module G = Gameplay.Generated
module A = Gameplay.Level_adapter
module R = Escape.Rules
module E = Escape.Engine
module L = Levels.Level

let get = function Ok x -> x | Error e -> assert_failure e

(* Contract fixture, not a replacement for the teammate's generator. *)
let fixture ~difficulty:_ ~seed =
  let key = "key" ^ string_of_int seed in
  L.make ~name:"fixture" ~start:{ row = 1; col = 1 }
    [ List.init 8 (fun _ -> L.Wall);
      [ L.Wall; L.Floor; L.Key key; L.Door key; L.Switch "gate";
        L.Gate ("gate", false); L.Exit; L.Wall ];
      List.init 8 (fun _ -> L.Wall) ]

let request : G.request = { difficulty = G.Medium; seed = 42 }

let tests = "integration" >::: [
  "selection and identity" >:: (fun _ ->
      assert_equal (Ok G.Medium) (G.difficulty_of_string " MEDIUM ");
      assert_bool "invalid difficulty" (Result.is_error (G.difficulty_of_string "extreme"));
      assert_equal "generated-v1-medium-42" (G.score_id request);
      assert_bool "difficulty isolates scores"
        (G.score_id request <> G.score_id { request with difficulty = G.Hard });
      assert_bool "seed isolates scores"
        (G.score_id request <> G.score_id { request with seed = -42 }));
  "fixed seed contract playthrough" >:: (fun _ ->
      let adapter, id, par = get (G.prepare ~generate:fixture request) in
      let again, same_id, same_par = get (G.prepare ~generate:fixture request) in
      assert_equal id same_id;
      assert_equal par same_par;
      assert_equal 5 par;
      assert_equal (R.to_string (R.init (A.level adapter)))
        (R.to_string (R.init (A.level again)));
      let game = ref (E.start (A.level adapter)) in
      assert_bool "gate starts closed" (not (R.gate_open (E.current !game) 0));
      while not (E.is_won !game) do
        let state = E.current !game in
        let before = R.to_string state, R.moves state, R.keys_held state in
        ignore (Gameplay.Game_hint.message state);
        let direction = Option.get (Escape.Solver.hint state) in
        assert_equal before (R.to_string (E.current !game),
          R.moves (E.current !game), R.keys_held (E.current !game));
        let next, blocked = E.step !game direction in
        assert_equal None blocked;
        game := next
      done;
      assert_equal par (R.moves (E.current !game));
      let progress = Levels.Save.record Levels.Save.empty id par in
      let progress = Levels.Save.record progress id (par + 1) in
      assert_equal (Some par) (Levels.Save.best progress id);
      assert_equal (Some par)
        (Levels.Save.best (get (Result.map_error Levels.Save.error_to_string
          (Levels.Save.of_string (Levels.Save.to_string progress)))) id);
      assert_equal 0 (R.moves (E.current (E.restart !game)));
      assert_equal (par - 1) (R.moves (E.current (Option.get (E.undo !game)))));
  "generation errors" >:: (fun _ ->
      assert_bool "unavailable" (Result.is_error (G.prepare ~generate:G.unavailable request));
      assert_equal (Error "Generation failed: test failure")
        (G.prepare ~generate:(fun ~difficulty:_ ~seed:_ -> Error "test failure") request));
  "reject open gates" >:: (fun _ ->
      let source = get (L.make ~name:"open" ~start:{ row = 1; col = 1 }
        [ [L.Wall; L.Wall; L.Wall; L.Wall; L.Wall; L.Wall];
          [L.Wall; L.Floor; L.Switch "x"; L.Gate ("x", true); L.Exit; L.Wall];
          [L.Wall; L.Wall; L.Wall; L.Wall; L.Wall; L.Wall] ]) in
      assert_bool "adapter rejects" (Result.is_error (A.of_level source)));
  "unsolvable" >:: (fun _ ->
      let source = get (L.make ~name:"trapped" ~start:{ row = 1; col = 1 }
        [ [L.Wall; L.Wall; L.Wall; L.Wall; L.Wall];
          [L.Wall; L.Floor; L.Wall; L.Exit; L.Wall];
          [L.Wall; L.Wall; L.Wall; L.Wall; L.Wall] ]) in
      assert_equal (Error "Generated level is unsolvable; try another seed.")
        (G.prepare ~generate:(fun ~difficulty:_ ~seed:_ -> Ok source) request);
      let state = R.init (A.level (get (A.of_level source))) in
      assert_equal None (Escape.Solver.hint state);
      assert_equal "No solution from this state. Undo or restart to try again."
        (Gameplay.Game_hint.message state));
]

let () = run_test_tt_main tests
