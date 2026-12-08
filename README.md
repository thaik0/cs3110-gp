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

The game records the best completed move count for each level. Every gate
starts closed. This is a design decision shared by the level format, the
generator, and the rules: a gate opens only when its switch is turned on, so
level files cannot contain open gates (the loader explains why if you write
one).

## Game rules

These rules live in `src/rules.mli` and are shared by the game and the
solver, so the solver plans with exactly the rules the player plays by.

- **Walls and edges** block movement.
- **Keys** are picked up by walking onto them. A key opens every door with
  the same label and is never used up.
- **Doors** block the player unless they hold the matching key. With the key,
  walking into the door moves onto it in one move.
- **Switches** flip every gate with the same label each time the player steps
  onto one. Stepping on it again closes those gates.
- **Gates** start closed and are open only while their switch is on.
- **Winning** happens on reaching the exit. After that, no more moves count.
- **Blocked moves** do not change the game or add to the move count, and the
  game says why the move was blocked.
- **Undo** goes back one successful move and restores the position, keys,
  switches, and move count together. **Restart** returns to the level's start
  with an empty undo history.

Because keys are never used up and switches flip both ways, a player can never
get stuck. Every position reachable in a level can still be won.

### Checking the rules on generated levels

`test/test_rules_generated.ml` runs as part of `dune test`. On 45 generated
levels it replays the solver's path through the engine, plays random games
with undo and restart while checking every rule after each step, checks that
no reachable state is a soft lock, and checks that undo and restart reset keys
and switches. A larger run covers 500 generated levels:

```sh
dune exec experiments/rules_fuzz.exe            # full run, a few minutes
dune exec experiments/rules_fuzz.exe -- quick   # small run, a few seconds
```

It exits with status 1 if any check fails or any soft lock is found.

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

Generation is connected through `Gameplay.Generated.current` to the
`Generator_contract.Generator` library. It builds validated `Levels.Level.t`
values with a local random state, closed gates, and a maximum of 20 attempts.
The shared adapter and solver accept each candidate before play. A failed
request reports the generation error; it does not start a partial game.

Easy levels have 7 rows and one key/door pair; medium has 11 rows and three
barriers; hard has 17 rows and six barriers. Barriers alternate doors and gates.
Layouts are at most 29 columns wide. These are room sequences rather than
arbitrary mazes. The generator does not save an unfinished run; saves contain
completed best scores. See `lib/generator.mli` for the callback contract.

The generator returns a validated level, with gates initially closed, and uses
a local random state so the same difficulty and seed recreate the same layout.
The adapter and solver then check compatibility and solvability. Score IDs use
`generated-v1-<difficulty>-<seed>`, independent of the level's display name;
bump the version if layouts for existing seeds change.

`src/solver.ml`, its interface, and its tests/support files use the teammate’s
implementation already merged into `main`. `Level_adapter` was moved unchanged
into the shared `gameplay` library so tests and CLI use the same conversion.
The fixed-seed integration test uses an explicitly named contract fixture to
exercise generation/adaptation, hints, key/door/switch/gate gameplay, par, and
score persistence. `test/ms3.t` also completes the real medium/42 seed in 29
moves, verifies its generated score ID, and reloads its saved best. The solver
tests compare full level snapshots and follow hints across all three difficulties.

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
[`benchmarks/README.md`](benchmarks/README.md). The implemented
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
