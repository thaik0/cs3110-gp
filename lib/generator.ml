module Level = Levels.Level

type difficulty = Easy | Medium | Hard

let settings = function
  | Easy -> ("easy", 7, 1)
  | Medium -> ("medium", 11, 3)
  | Hard -> ("hard", 17, 6)

let retry_limit = 20

let candidate rng ~name ~height ~barriers =
  let room_widths =
    Array.init (barriers + 1) (fun _ -> 2 + Random.State.int rng 2)
  in
  let width = Array.fold_left ( + ) (barriers + 2) room_widths in
  let grid = Array.make_matrix height width Level.Wall in
  let interior_row () = 1 + Random.State.int rng (height - 2) in
  let first_col = ref 1 in
  let start : Level.pos = { row = interior_row (); col = !first_col } in
  Array.iteri
    (fun room room_width ->
      let divider = !first_col + room_width in
      for row = 1 to height - 2 do
        for col = !first_col to divider - 1 do
          grid.(row).(col) <- Level.Floor
        done
      done;
      (if room = barriers then
         grid.(interior_row ()).(divider - 1) <- Level.Exit
       else
         (* Each barrier's control is reachable in the room immediately before it.
           The first column stays clear so a switch only needs to be crossed once. *)
         let label = string_of_int (room + 1) in
         let control, barrier =
           if room mod 2 = 0 then (Level.Key label, Level.Door label)
           else (Level.Switch label, Level.Gate (label, false))
         in
         grid.(interior_row ()).(!first_col + 1) <- control;
         grid.(interior_row ()).(divider) <- barrier);
      first_col := divider + 1)
    room_widths;
  let rows = Array.to_list (Array.map Array.to_list grid) in
  Level.make ~name ~start rows

let generate ~seed ~difficulty ~is_solvable =
  let difficulty_name, height, barriers = settings difficulty in
  let name = Printf.sprintf "generated-%s-%d" difficulty_name seed in
  let rng = Random.State.make [| seed |] in
  let rec attempt remaining =
    if remaining = 0 then
      Error
        (Printf.sprintf "Could not generate a solvable level after %d attempts"
           retry_limit)
    else
      match candidate rng ~name ~height ~barriers with
      | Ok level when is_solvable level -> Ok level
      | Ok _ | Error _ -> attempt (remaining - 1)
  in
  attempt retry_limit
