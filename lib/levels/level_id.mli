(** Stable ids for levels, used as keys for best scores in the save file.

    - A handwritten level's id is its name, for example ["demo"]. This is
      what MS2 save files already use, so old scores still match.
    - A generated level's id comes from its difficulty and seed, for example
      ["generated-v1-medium-42"]. It does not depend on the generated level's
      display name, so replaying a seed finds the same best score.

    Handwritten level files may not use names that start with
    {!generated_prefix} ({!Level_file} rejects them), so the two kinds of id
    can never collide.

    The ["v1"] part is the generator version. If the generator changes so
    that an existing seed builds a different layout, bump it to ["v2"] so old
    best scores are not shown for a level they were not earned on. *)

val generated_prefix : string
(** ["generated-"], the start of every generated level's id. *)

val handwritten : Level.t -> string
(** [handwritten lvl] is the id of a level loaded from a file: its name. *)

val generated : difficulty:string -> seed:int -> string
(** [generated ~difficulty ~seed] is the id of the level generated from
    [difficulty] and [seed]. Different pairs always give different ids.
    [difficulty] is the lowercase name, such as ["easy"], ["medium"], or
    ["hard"]. Raises [Invalid_argument] if [difficulty] is empty or contains
    anything other than the letters [a] to [z]. *)
