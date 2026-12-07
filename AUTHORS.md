# Authors and sources

Add each contributing author's name here. Acknowledge any adapted examples,
code, assets, and other sources, including relevant licenses.

- Gamunu Withana (gw362): solver (`src/solver.ml`), solver tests
  (`test/test_solver.ml`), test level helper (`test/support/picture.ml`),
  and the timing experiment (`experiments/timing.ml`). Written with
  assistance from Claude (Anthropic), as permitted by the course AI policy.
  Every expected value in the solver tests was worked out by hand, and the
  solver is also checked against an independent brute-force search; see
  `docs/solver.md`.
- Gamunu Withana (gw362), MS3: the hint check (`test/support/solver_check.ml`),
  hint tests from random reachable states (`test/test_solver.ml`), solver
  checks on handwritten, benchmark, and generated levels
  (`test/test_solver_levels.ml`), the generated-level timing experiment
  (`experiments/generated_timing.ml`), and coverage setup (`src/dune`).
  Written with assistance from Claude (Anthropic). Expected values come
  from hand-worked pars (`docs/level_format.md`) and Matthew's witness paths,
  not from the solver itself. The tests were confirmed to fail on two
  deliberately wrong hint functions; see `docs/solver.md`.

## Matthew Wang (mw2326): MS2 preparation

At Matthew's request, ChatGPT/Codex read the team contract and generated five
draft benchmark levels, witness routes, a proposed generator interface, fixture
checks, and accompanying documentation. Codex then adapted the fixtures to
Kevin's labeled file format, updated the interface to use Levels.Level.t,
and ran checks through the real loader, rules, and Gamunu's solver. The
benchmark test contains a temporary test-only conversion between the level
types; it does not modify Thai's pending adapter. These
are AI-assisted draft contributions; teammate review and Matthew's independent
review are pending. No solver implementation, timing results, or contributions
by other team members are claimed here.

MS3 PR #9 follow-up: at Thai’s request, ChatGPT/Codex assisted with installation instructions matching the merged CLI menu and generated selection. Codex inspected the focused diff and ran build/tests; independent human review is still required. This entry covers these follow-up edits and does not assert how the original author prepared their changes.

## Thai Koehnle (tak86): MS3 terminal integration

ChatGPT/Codex assisted with the CLI difficulty/seed selection, solver hint and
par wiring, generated-level integration boundary, score/error handling,
integration tests, and documentation. Review performed with Codex included
checking the diff for unrelated files, preserving the teammate solver and
adapter implementations, inspecting the documented interfaces and generator
handoff, replaying the handwritten CLI, and running `dune build`, `dune test`,
and `git diff --check`. Thai's independent review and teammate approval are
pending; no manual review by Thai is claimed here. The fixed-seed test uses a
contract fixture, not the unfinished real generator.

MS3 PR #8 follow-up: at Thai’s request, ChatGPT/Codex assisted with complete seeded-layout snapshots and a same-par nondeterminism regression. Codex inspected the focused diff and ran build/tests; independent human review is still required. This entry covers these follow-up edits and does not assert how the original author prepared their changes.

MS3 PR #10 follow-up: at Thai’s request, ChatGPT/Codex added the real medium/42 CLI completion/save/reload regression, updated the generator usage and limitations, and integrated the full-layout replay checks from #8. Codex reviewed the focused diff and ran build/tests. The original PR discloses AI assistance but does not identify the tool or independent author review; that information still needs the author's confirmation. Independent human review of these follow-up changes is pending.
