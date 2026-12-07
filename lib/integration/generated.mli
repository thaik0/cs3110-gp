(** Integration boundary for the generator owner. *)
type difficulty = Easy | Medium | Hard
type request = { difficulty : difficulty; seed : int }
type generator =
  difficulty:difficulty -> seed:int -> (Levels.Level.t, string) result
(** Return a validated level deterministically for this difficulty and seed.
    All generated gates must start closed. Use a local random state. *)

val difficulty_name : difficulty -> string
(** The canonical lowercase CLI and score-ID name. *)

val difficulty_of_string : string -> (difficulty, string) result
(** Parse easy, medium, or hard, ignoring case and surrounding whitespace. *)

val score_id : request -> string
(** Versioned identity independent of the generated level's display name.
    Bump the version if the generator's layouts change for existing seeds. *)

val unavailable : generator
(** Placeholder until the teammate's generator is available. *)

val current : generator
(** The generator the game uses. Connect the real generator here: the CLI,
    the solver tests, and the generated-level timing experiment all use it.
    It is [unavailable] until then. *)

val prepare :
  generate:generator -> request ->
  (Level_adapter.t * string * int, string) result
(** Generate, adapt, and check solvability; return adapter, score ID, and par. *)
