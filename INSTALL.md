# Installing and running the escape room game

These steps start from a computer with no OCaml set up. If you already have
an OPAM switch with OCaml 5.3.0, skip to step 3.

## 1. Install OPAM

Follow <https://opam.ocaml.org/doc/Install.html> for your system. On macOS
with Homebrew, run `brew install opam`. On Ubuntu or WSL, run
`sudo apt install opam`. Then run:

```sh
opam init
```

## 2. Create a switch with OCaml 5.3.0

```sh
opam update
opam switch create escape-room ocaml-base-compiler.5.3.0
eval $(opam env --switch=escape-room)
```

The course switch (`cs3110-2026fa`) also works, if you have it.

## 3. Install the packages

```sh
opam install dune ounit2 qcheck-core qcheck-ounit bisect_ppx
```

| Package                    | Used for                                    |
| -------------------------- | ------------------------------------------- |
| `dune` (3.0 or newer)      | building and running everything             |
| `ounit2`                   | unit tests                                  |
| `qcheck-core`, `qcheck-ounit` | random (property) tests               |
| `bisect_ppx`               | test coverage reports (optional)            |

The game also uses the `unix` library, which comes with OCaml.

We checked these steps with OCaml 5.3.0, dune 3.24.2, ounit2 2.2.7, qcheck
0.91, and bisect_ppx 2.8.3.

## 4. Get the code and build it

Unzip the source (or clone the repository), then open a terminal in the folder
that contains this file and run:

```sh
dune build
```

## 5. Play

```sh
dune exec bin/main.exe
```

This opens the generated/handwritten selection menu. To launch the demo directly:

```sh
dune exec bin/main.exe -- levels/demo.txt
```

Move with W, A, S, and D (no Enter needed in a normal terminal). U undoes a
move, R restarts, H gives a hint, and Q quits. Best scores are saved to
`escape-room.save` in the current folder.

For generated selection, enter `g` in the menu, or use:

```sh
dune exec bin/main.exe -- --generate medium 42 my-scores.save
dune exec bin/main.exe -- --generate
```

The second command prompts for difficulty and integer seed. The game displays
both for replay.

To play another level file or use another save file:

```sh
dune exec bin/main.exe -- levels/demo.txt my-scores.save
```

## 6. Run the tests

```sh
dune test
```

Each test program prints `OK` when all of its tests pass, and `FAILED` with
details when any fail. The benchmark test also prints one line per benchmark
level.

To check a handwritten level file before playing it:

```sh
dune exec tools/levelcheck.exe -- levels/demo.txt
```

To see test coverage:

```sh
dune test --instrument-with bisect_ppx --force
bisect-ppx-report html
```

Then open `_coverage/index.html` in a browser.

## Troubleshooting

- **`dune: command not found`**: run `eval $(opam env)` in the current
  terminal, or open a new one after `opam init`.
- **`Library "ounit2" not found`** (or `qcheck-core`, `qcheck-ounit`): run the
  `opam install` line in step 3 with the switch active.
- **Keys need Enter**: single-key input needs a real terminal. Some editor
  consoles don't support it, and then you type a letter and press Enter.

## Installation check

Tested by Gamunu Withana on December 7, 2026, following these steps exactly
from a fresh clone of commit `bfaaa04` and a fresh OPAM switch
(`escape-room`).

- OS: Ubuntu 26.04.1 LTS on WSL 2 (Windows)
- OCaml 5.3.0, opam 2.5.0, dune 3.24.2
- OPAM was already installed, so step 1 was skipped.
- Result: `dune build` succeeded, `dune test` passed, and generated level
  `medium 42` was played to the exit.
