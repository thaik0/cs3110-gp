(** Seeded escape-room level generation. *)

type difficulty =
  | Easy  (** 7 rows and one key/door pair. *)
  | Medium  (** 11 rows and three barriers, alternating doors and gates. *)
  | Hard  (** 17 rows and six barriers, alternating doors and gates. *)

val generate :
  seed:int ->
  difficulty:difficulty ->
  is_solvable:(Levels.Level.t -> bool) ->
  (Levels.Level.t, string) result
(** [generate ~seed ~difficulty ~is_solvable] builds a level through
    [Levels.Level.make] and returns it only if [is_solvable] accepts it. Gates
    start closed. The widest level is 29 columns.

    With a deterministic callback, the same difficulty and seed produce the same
    result regardless of global random state. The level name follows
    [generated-<difficulty>-<seed>] using lowercase difficulty names.

    Returns [Error] after 20 rejected or invalid candidates. Exceptions from the
    callback propagate. *)
