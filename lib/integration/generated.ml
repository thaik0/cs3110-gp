type difficulty = Easy | Medium | Hard

type request = { difficulty : difficulty; seed : int }

type generator =
  difficulty:difficulty -> seed:int -> (Levels.Level.t, string) result

let difficulty_name = function
  | Easy -> "easy"
  | Medium -> "medium"
  | Hard -> "hard"

let difficulty_of_string s =
  match String.lowercase_ascii (String.trim s) with
  | "easy" -> Ok Easy
  | "medium" -> Ok Medium
  | "hard" -> Ok Hard
  | _ -> Error "Choose easy, medium, or hard."

let score_id { difficulty; seed } =
  Printf.sprintf "generated-v1-%s-%d" (difficulty_name difficulty) seed

let unavailable ~difficulty:_ ~seed:_ =
  Error "The level generator is not connected yet. Use a handwritten level, e.g. levels/demo.txt."

let current ~difficulty ~seed =
  let module Generator = Generator_contract.Generator in
  let difficulty : Generator.difficulty =
    match difficulty with Easy -> Easy | Medium -> Medium | Hard -> Hard
  in
  let is_solvable source =
    match Level_adapter.of_level source with
    | Error _ -> false
    | Ok adapter ->
        Option.is_some (Escape.Solver.par (Level_adapter.level adapter))
  in
  Generator.generate ~difficulty ~seed ~is_solvable

let prepare ~generate request =
  match generate ~difficulty:request.difficulty ~seed:request.seed with
  | Error message -> Error ("Generation failed: " ^ message)
  | Ok source -> (
      match Level_adapter.of_level source with
      | Error message -> Error ("Generated level rejected: " ^ message)
      | Ok adapter -> (
          match Escape.Solver.par (Level_adapter.level adapter) with
          | None -> Error "Generated level is unsolvable; try another seed."
          | Some par -> Ok (adapter, score_id request, par)))
