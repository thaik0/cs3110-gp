module Rules = Escape.Rules
module Engine = Escape.Engine
module Save = Levels.Save
module Level_adapter = Gameplay.Level_adapter
module Generated = Gameplay.Generated

let fail message =
  prerr_endline message;
  exit 1

let grid state =
  let level = Rules.level state in
  let player = Rules.player state in
  List.init (Rules.rows level) (fun row ->
      String.init (Rules.cols level) (fun col ->
          let pos : Rules.pos = { row; col } in
          if pos = player then '@'
          else
            match Rules.current_tile state pos with
            | Rules.Door id when Rules.has_key state id -> 'd'
            | Rules.Gate id when Rules.gate_open state id -> '_'
            | tile -> Rules.char_of_tile tile))

let blocked_message adapter = function
  | Rules.Out_of_bounds | Rules.Hit_wall -> "Can't move there."
  | Rules.Locked_door id -> "Need the " ^ Level_adapter.label adapter id ^ " key."
  | Rules.Closed_gate id -> "Gate is closed: " ^ Level_adapter.label adapter id
  | Rules.Already_won -> "Level already completed."

let play adapter name description par save_path progress ~save_enabled =
  let rec loop game message =
    let state = Engine.current game in
    let inventory =
      List.map
        (fun id -> Level_adapter.label adapter id ^ " key")
        (Rules.keys_held state)
    in
    Terminal.draw ~grid:(grid state) ~inventory ~moves:(Rules.moves state);
    print_endline description;
    Printf.printf "Par: %s | Saved best: %s\n"
      (match par with Some n -> string_of_int n | None -> "unavailable (unsolvable)")
      (match Save.best progress name with Some n -> string_of_int n | None -> "none");
    Option.iter print_endline message;
    if Engine.is_won game then (
      Printf.printf "You escaped in %d moves!\n" (Rules.moves state);
      let progress = Save.record progress name (Rules.moves state) in
      (match Save.best progress name with
      | Some best -> Printf.printf "Best: %d moves\n" best
      | None -> ());
      flush stdout;
      if save_enabled then
        match Save.save save_path progress with
        | Ok () -> ()
        | Error error ->
            prerr_endline ("Could not save best score: " ^ Save.error_to_string error)
      else prerr_endline "Best score was not saved because the save file could not be loaded.")
    else (
      flush stdout;
      let move direction =
        let next, blocked = Engine.step game direction in
        loop next (Option.map (blocked_message adapter) blocked)
      in
      match Terminal.read_command () with
      | Terminal.Up -> move Rules.Up
      | Terminal.Down -> move Rules.Down
      | Terminal.Left -> move Rules.Left
      | Terminal.Right -> move Rules.Right
      | Terminal.Undo -> (
          match Engine.undo game with
          | Some previous -> loop previous None
          | None -> loop game (Some "Nothing to undo."))
      | Terminal.Restart -> loop (Engine.restart game) None
      | Terminal.Hint -> loop game (Some (Gameplay.Game_hint.message state))
      | Terminal.Quit -> print_endline "Goodbye!")
  in
  Terminal.with_input (fun () ->
      loop (Engine.start (Level_adapter.level adapter)) None)

let usage =
  "Usage: main.exe [level-file] [save-file]\n       main.exe --generate <easy|medium|hard> <seed> [save-file]\n       main.exe --generate  (interactive selection)"

let prompt message =
  print_string message;
  flush stdout;
  match read_line () with
  | value -> value
  | exception End_of_file -> fail "Selection cancelled: end of input."

let rec choose_difficulty () =
  match Generated.difficulty_of_string (prompt "Difficulty (easy/medium/hard): ") with
  | Ok difficulty -> difficulty
  | Error message -> print_endline message; choose_difficulty ()

let rec choose_seed () =
  match int_of_string_opt (String.trim (prompt "Seed (integer): ")) with
  | Some seed -> seed
  | None -> print_endline "Enter an integer seed."; choose_seed ()

let generated difficulty seed save_path =
  let request : Generated.request = { difficulty; seed } in
  let description =
    Printf.sprintf "Difficulty: %s | Seed: %d"
      (Generated.difficulty_name difficulty) seed
  in
  print_endline description;
  match Generated.prepare ~generate:Generated.unavailable request with
  | Error message -> fail message
  | Ok (adapter, id, par) -> (adapter, id, description, Some par, save_path)

let handwritten path save_path =
  let source =
    match Levels.Level_file.load path with
    | Ok level -> level
    | Error error -> fail (Levels.Level_file.error_to_string error)
  in
  let adapter =
    match Level_adapter.of_level source with
    | Ok adapter -> adapter
    | Error message -> fail message
  in
  let par = Escape.Solver.par (Level_adapter.level adapter) in
  if par = None then
    prerr_endline "This level is unsolvable. Hints and par are unavailable.";
  (adapter, Levels.Level.name source, "Level: " ^ Levels.Level.name source,
   par, save_path)

let interactive () =
  let rec choose () =
    match String.lowercase_ascii (String.trim
        (prompt "Play generated or handwritten? (g/f): ")) with
    | "g" ->
        let difficulty = choose_difficulty () in
        let seed = choose_seed () in
        generated difficulty seed "escape-room.save"
    | "f" -> handwritten (prompt "Level file: ") "escape-room.save"
    | "q" -> print_endline "Goodbye!"; exit 0
    | _ -> print_endline "Enter g, f, or q to quit."; choose ()
  in
  choose ()

let () =
  Sys.catch_break true;
  try
    let adapter, id, description, par, save_path =
      match Array.to_list Sys.argv with
      | [ _ ] -> interactive ()
      | [ _; "--generate" ] ->
          let difficulty = choose_difficulty () in
          let seed = choose_seed () in
          generated difficulty seed "escape-room.save"
      | [ _; "--generate"; difficulty; seed ]
      | [ _; "--generate"; difficulty; seed; _ ] as args ->
          let difficulty =
            match Generated.difficulty_of_string difficulty with
            | Ok value -> value | Error message -> fail message
          in
          let seed = match int_of_string_opt seed with
            | Some value -> value | None -> fail "Seed must be an integer."
          in
          let save_path = match args with
            | [ _; _; _; _; path ] -> path | _ -> "escape-room.save"
          in
          generated difficulty seed save_path
      | [ _; path ] when not (String.starts_with ~prefix:"--" path) ->
          handwritten path "escape-room.save"
      | [ _; path; save ] when not (String.starts_with ~prefix:"--" path) ->
          handwritten path save
      | _ -> fail usage
    in
    let progress, save_enabled =
      match Save.load save_path with
      | Ok progress -> (progress, true)
      | Error error ->
          prerr_endline ("Could not load scores: " ^ Save.error_to_string error);
          prerr_endline "You can still play; scores will not be saved to this file.";
          (Save.empty, false)
    in
    play adapter id description par save_path progress ~save_enabled
  with Sys.Break -> print_endline "Goodbye!"
