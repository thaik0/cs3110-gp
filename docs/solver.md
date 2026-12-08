# Solver

Owner: Gamunu Withana (backup: Naman Soni). Code is in `src/solver.ml`, tests
are in `test/test_solver.ml`, and the timing experiment is
`experiments/timing.ml`.

## Interface (implemented: `src/solver.mli`)

```ocaml
type result = {
  path : Rules.direction list option;  (* a shortest winning sequence *)
  explored : int;                      (* distinct states discovered *)
}

val search : Rules.state -> result
val solve : Rules.state -> Rules.direction list option
val par : Rules.level -> int option    (* fewest moves from the start *)
val hint : Rules.state -> Rules.direction option   (* for the Hint key *)
```

- The game shows `par lvl` next to the player's move count when they win.
- The terminal's `Hint` command calls `hint (Engine.current g)`.
- The generator will call `par` on each candidate level and throw away any
  level where it is `None`.

## Design

- **Same rules as the player.** The solver expands a state with
  `Rules.next_states` and checks `Rules.is_won`. It has no movement logic of
  its own, so the rules the solver plans with are exactly the rules the
  player plays by.
- **A state is more than a position.** Two states are treated as the same
  when they have the same `Rules.key`: the player's square, the keys held,
  and the switches that are on. A square can be a dead end without a key and
  the way forward with it, so remembering positions alone would make the
  solver wrongly call some levels unsolvable (the "key needed" and "switch
  needed" tests catch exactly this).
- **Breadth-first, so shortest.** States come off a FIFO queue in order of
  how many moves it took to reach them, so the first won state found is
  reached in the fewest moves. Each queued state carries its path as a
  reversed list; consing shares the tail, so this costs O(1) per state.
- **Hints from any state.** `hint` runs the same search from the player's
  current state, so it accounts for the keys they already hold.

## Validation (completed)

`dune test` runs 24 solver tests (`test/test_solver.ml`); all pass.

- **Hand-worked levels.** Each expected par was worked out by hand before
  running the tests: a corridor (3), an open room (4), a key behind the
  player (4), a switch behind the player (4), two keys in a chain (6), and
  three unsolvable levels (door without key, gate without reachable switch,
  walled-off exit).
- **Kevin's demo level** (`levels/demo.txt` on `kevin-ms2`): par 20, the
  value worked out independently in `docs/level_format.md` (8 moves to the
  key, 12 to the exit).
- **Paths are replayed, not trusted.** Every returned path is applied with
  `Rules.move`; the test fails if any move is blocked, if the path does not
  win, or if its length is not the par.
- **Hints.** First move in simple cases, the mid-game case (after picking up
  the key, the hint turns around), no hint once won or when unsolvable, and
  following hints from the start of the demo wins in exactly 20 moves.
- **Brute-force cross-check.** On 300 random 2-by-4 levels (seeded, so
  reproducible), the solver's par agrees with an exhaustive depth-limited
  search that tries every move sequence up to 12 moves and keeps no visited
  set, so it cannot share a mistake in the solver's notion of "same state".
- **Do the tests catch bugs?** Three deliberate bugs, one at a time:
  ignoring keys and switches in the visited set (10 tests fail), depth-first
  instead of breadth-first (4 fail), and dropping moves from the path
  (rejected by the compiler as an unused variable). The depth-first bug
  first made the hint-following test loop forever instead of failing; that
  test now stops after 100 moves.

## Timing experiment (completed)

MS1 question: every key or switch can double the number of states, so is
breadth-first search fast enough? The plan was to time five levels with 1 to
5 locks or switches, and cap locks or shrink grids if a hard-sized level took
more than about one second.

Run it with `dune exec experiments/timing.exe`. Part A is the planned
experiment (a chain of rooms; each lock's key or switch is in the far corner
of the room before it). Part B is a worst case for the generator: an open
room where every key and switch can be reached in any order, so the search
really meets every combination.

| Level | Size | Locks | Par | States | Time |
| --- | --- | --- | --- | --- | --- |
| chain-1 | 5 x 13 | 1 | 13 | 45 | 0.04 ms |
| chain-2 | 6 x 25 | 2 | 28 | 169 | 0.17 ms |
| chain-3 | 7 x 41 | 3 | 52 | 486 | 0.62 ms |
| chain-4 | 8 x 61 | 4 | 77 | 1,045 | 1.49 ms |
| chain-5 | 9 x 85 | 5 | 115 | 2,145 | 3.64 ms |
| vault-10-3 | 12 x 16 | 3 | 24 | 785 | 1.08 ms |
| vault-10-6 | 12 x 19 | 6 | 31 | 6,360 | 17 ms |
| vault-20-6 | 22 x 29 | 6 | 63 | 25,557 | 95 ms |
| vault-30-6 | 32 x 39 | 6 | 87 | 56,032 | 219 ms |
| vault-40-6 | 42 x 49 | 6 | 127 | 101,710 | 480 ms |

(CPU time on one machine, averaged over repeated runs for the fast levels.)

**Result:** every level, including the worst case, solves well under one
second. The state counts grow as (open squares) x 2^(keys + switches), as
predicted: vault-10-6 discovered 6,360 states against a maximum of
100 x 2^6 = 6,400. **Decision:** keep breadth-first search. Since the
generator may try several levels per difficulty, we propose limits of 6
keys and switches and about 30 x 30 squares for hard levels, which keeps
each solve near 0.2 s. We will re-run the experiment on the generator's real
output in MS3.

## MS3: hints and par on real and generated levels

The game now uses the solver for the H key (`Gameplay.Game_hint`) and for par
(`Gameplay.Generated.prepare` and `bin/main.ml`). MS3 adds checks that the
hints and par are right on every kind of level the game can load.

### The hint check (`test/support/solver_check.ml`)

A hint is correct exactly when it is a legal move after which the shortest
distance to the exit is one smaller. `Solver_check.check_hint` tests that
directly, using `Rules.move` and an independent call to `solve`.
`Solver_check.follow_hints` starts a level, takes hints until the player
escapes, and checks that this takes exactly par moves. That one fact implies
every hint was correct: the distance starts at par, can drop by at most one
per move, and reaches zero after par moves.

### New tests (`dune test`)

- `test/test_solver.ml`, "every hint moves one step closer":
  - `check_hint` from 2,100 states that a player could actually reach. For
    each of 300 random levels, it checks the states after 0 to 6 random
    legal moves, not only states on a shortest path.
  - `follow_hints` on the pictured test levels and the demo.
- `test/test_solver_levels.ml` runs the same path as the game: level file or
  generator, then `Level_adapter`, then the solver.
  - The handwritten `levels/demo.txt` escapes in exactly 20 moves, matching
    the par worked out by hand in `docs/level_format.md`.
  - Matthew's five benchmark levels `benchmarks/locks-1..5.txt` escape in
    exactly their par (18, 44, 78, 120, 170).
  - Generated levels: easy, medium, and hard, with seeds 1, 2, 3, 42, and
    3110. Each must have a par, escape by following hints, and get the same
    par when the same difficulty and seed is generated again (otherwise saved
    best scores would compare different levels). They use
    `Generated.current` (`lib/integration/generated.ml`), the same generator
    as the game, and all 15 pass on the submitted version.

**Do the tests catch bugs?** Two deliberate bugs, one at a time:

| Injected bug | What fails |
| --- | --- |
| hint is the *last* move of the shortest path instead of the first | 4 of 26 solver tests, and all 6 real levels |
| hint is any legal move from a solvable state (legal but not shortest) | 3 of 26 solver tests, and all 6 real levels |

Before the real generator was merged, the generated-level tests and the
timing experiment were also tried with a throwaway stand-in generator (not
committed), to check the harness itself.

### Timing on generated levels

Run it with `dune exec experiments/generated_timing.exe [seeds]`, where
`seeds` (default 50) is how many seeds to try per difficulty. For each
difficulty it reports how many levels were solved, par (mean and max), states
discovered (mean and max), and solve time (mean and max, with the slowest
seed). Any seed that fails to generate, is rejected by the adapter, or is
unsolvable is listed with the reason. It uses `Generated.current`, the same
generator as the game.

Results on the submitted generator, 50 seeds per difficulty:

| Difficulty | Solved | Par (mean / max) | States (mean / max) | Time (mean / max) |
| --- | --- | --- | --- | --- |
| easy | 50 / 50 | 9.7 / 16 | 36 / 45 | 0.02 / 0.03 ms |
| medium | 50 / 50 | 34.1 / 47 | 207 / 295 | 0.19 / 0.32 ms |
| hard | 50 / 50 | 91.9 / 139 | 1,071 / 1,625 | 1.5 / 2.6 ms |

(CPU time on one machine, averaged over repeated runs.) Every generated level
was solvable, and the slowest hard level solved in under 3 ms, far below the
one-second budget from MS2. Generated levels stay well inside the MS2 limits.

The MS2 limits still apply: at most 6 keys plus switches and about 30 x 30
squares keep each solve near 0.2 s, even in the worst case.

### Coverage

`src/dune` enables `bisect_ppx` instrumentation. This has no effect on a
normal build. To measure which lines of the rules and solver the tests run:

```sh
opam install bisect_ppx
dune test --instrument-with bisect_ppx --force
bisect-ppx-report html
# then open _coverage/index.html
```

## Still open

- Once the level loader and rules agree on initially open gates, add a
  handwritten level that uses them to `test/test_solver_levels.ml`.
