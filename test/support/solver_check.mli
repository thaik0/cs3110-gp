(** Checks that the solver's hints and par are correct on a level, using only
    the real rules to judge the answers. Shared by the solver tests for
    pictured, handwritten, benchmark, and generated levels. Each check fails
    the current OUnit test with a message on a wrong answer. *)

val distance : Escape.Rules.state -> int option
(** [distance s] is the fewest moves from [s] to a won state, or [None] if no
    won state can be reached. *)

val check_hint : Escape.Rules.state -> unit
(** [check_hint s] checks the hint at [s] against [distance]: no hint when [s]
    is won or unsolvable, and otherwise a legal move after which the distance
    is exactly one smaller. *)

val follow_hints : Escape.Rules.level -> int
(** [follow_hints lvl] starts [lvl], takes hints until the player escapes, and
    returns [lvl]'s par. It checks that the level is solvable, that every hint
    is a legal move, and that escaping takes exactly par moves. Taking exactly
    par moves means every hint moved one step closer to the exit, so this
    needs one solve per move instead of the two that [check_hint] uses. *)
