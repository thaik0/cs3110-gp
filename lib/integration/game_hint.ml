let message state =
  match Escape.Solver.hint state with
  | None ->
      if Escape.Rules.is_won state then "Already escaped!"
      else "No solution from this state. Undo or restart to try again."
  | Some direction ->
      let key, name =
        match direction with
        | Escape.Rules.Up -> ("W", "up")
        | Escape.Rules.Down -> ("S", "down")
        | Escape.Rules.Left -> ("A", "left")
        | Escape.Rules.Right -> ("D", "right")
      in
      Printf.sprintf "Hint: %s (%s)." key name
