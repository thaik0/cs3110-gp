# CS 3110 Team Project: Escape Room Puzzle Generator

## Project Description

Our project is an **Escape Room Puzzle Generator**, a terminal-based puzzle game built in OCaml. The game will generate random puzzle levels containing walls, keys, locked doors, switches, and gates.

Each generated level will be checked by a breadth-first search (BFS) solver to ensure it is solvable before the player attempts it.

Players will navigate through puzzles, collect keys, unlock doors, activate switches, and attempt to reach the exit in as few moves as possible.

## Team Members

- Naman Soni — ns2227
- Gamunu Withana — gw362
- Kevin Dang — kd548
- Thai Koehnle — tak86
- Matthew Wang — mw2326

## Planned Features

1. **Random Level Generation:** Generate puzzles with different layouts and difficulty levels.
2. **Puzzle Solver:** Use BFS to verify solvability and calculate the shortest path.
3. **Game Engine:** Handle movement, key collection, doors, switches, and winning conditions.
4. **Terminal Interface:** Display a text-based map and process player input.
5. **Save and Load:** Store game progress, best scores, and level seeds.
6. **Hint System:** Suggest the next move along a shortest path to the exit.

## Game Controls

The planned terminal interface will use the following symbols:

| Symbol | Meaning     |
| ------ | ----------- |
| `#`    | Wall        |
| `@`    | Player      |
| `k`    | Key         |
| `D`    | Locked door |
| `s`    | Switch      |
| `G`    | Gate        |
| `E`    | Exit        |

Players use W, A, S, and D to move through the level. U undoes the last
successful move, R restarts, H shows the next move on a shortest solution
from the current state, and Q quits. H does not move the player or add a move.
A lowercase `d` represents an unlocked door, and `_` represents an open gate.

To build, test, and open the level-selection menu from the project root:

```sh
dune build
dune test
dune exec bin/main.exe
```

To load another handwritten level, optionally specifying a score file:

```sh
dune exec bin/main.exe -- levels/demo.txt escape-room.save
```

The prototype records the best completed move count for each level. Levels
with initially open gates are not yet supported by the rules engine; the
loader reports this limitation before play begins.

## MS3 terminal integration

The menu offers generated or handwritten levels. The handwritten command above
still works. During play, the display shows par and the previously saved best;
completion reports the move count and updated best. Unsolvable handwritten
levels remain playable with a warning. If scores cannot be loaded, play continues
without saving over that file. Write failures are reported after completion.

Generated selection accepts easy, medium, or hard and an integer seed, displaying
both for replay. These commands also select them directly or prompt for them:

```sh
dune exec bin/main.exe -- --generate medium 42 [save-file]
dune exec bin/main.exe -- --generate
```

Generation is **pending the generator owner's implementation**. These commands
currently report that dependency rather than substituting a different generator.
Connect the implementation at `Generated.prepare ~generate` in `bin/main.ml`
(`Generated.current` in `lib/integration/generated.ml`, currently
`Generated.unavailable`; the solver tests and timing experiment use it too), and add its library to the Dune dependencies.
`Gameplay.Generated.generator` specifies the needed interface:

```ocaml
difficulty:Gameplay.Generated.difficulty -> seed:int ->
  (Levels.Level.t, string) result
```

The existing proposed `lib/generator.mli` also accepts an `is_solvable` callback.
When its implementation arrives, a wrapper can map the difficulty constructors
and supply a callback using `Gameplay.Level_adapter.of_level` and
`Escape.Solver.par`. The CLI boundary checks the returned level again. That
proposal remains untouched and excluded from the terminal library's modules
until its implementation and library wiring are available.

The owner must return a validated level, with gates initially closed, and use a
local random state so the same difficulty and seed recreate the same layout.
The adapter and solver then check compatibility and solvability. Score IDs use
`generated-v1-<difficulty>-<seed>`, independent of the level's display name;
bump the version if layouts for existing seeds change.

`src/solver.ml`, its interface, and its tests/support files use the teammate’s
implementation already merged into `main`. `Level_adapter` was moved unchanged
into the shared `gameplay` library so tests and CLI use the same conversion.
The fixed-seed integration test uses an explicitly named contract fixture to
exercise generation/adaptation, hints, key/door/switch/gate gameplay, par, and
score persistence. A fixed-seed playthrough against the real generator still
needs to be added when that dependency arrives.

## MS2 Development Plan

For MS2, we plan to create a playable prototype that can:

- Load a handwritten puzzle from a text file.
- Display the puzzle in the terminal.
- Allow players to move, collect keys, and unlock doors.
- Detect when the player reaches the exit.
- Use the solver to determine the shortest possible solution.

We will also benchmark solver performance using five levels with increasing numbers of locks and switches before implementing the full generator.

## Development Workflow

Matthew's draft MS2 levels and timing handoff are in
[`benchmarks/README.md`](benchmarks/README.md). The proposed, unimplemented
generator interface is [`lib/generator.mli`](lib/generator.mli). Run
`dune test` to check the five fixtures and their witness routes. The fixtures now load with the real loader and are replayed through the
game rules and solver. Playable terminal integration is a separate team PR.

- Each team member works on their own Git branch.
- Changes are submitted through pull requests.
- Every pull request requires at least one approval before merging.
- Code merged into `main` must build successfully and pass `dune test`.
- Implementation modules will have documented `.mli` interfaces.
- AI-assisted contributions will follow the course's academic integrity guidelines and be disclosed during code review.

## Team Contract

Our team contract describes our communication expectations, responsibilities, decision-making process, and code review policies.

**Team Contract:** [https://drive.google.com/file/d/1EOhBCNVB0GToKkbAFdkWd2Hv0MakktaF/view?usp=sharing](https://drive.google.com/file/d/1EOhBCNVB0GToKkbAFdkWd2Hv0MakktaF/view?usp=sharing)
