# Authors and sources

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
benchmark test uses a test-only conversion between the level types. The final
release also has a shared gameplay adapter. These AI-assisted benchmark
contributions are included in the release. Matthew's personal review of this
earlier benchmark work has not been separately documented.

For MS3, Matthew contributed the seeded level generator in `lib/generator.ml`
and its tests. PR #10 discloses AI-assisted implementation and testing; the
generator implementation commit credits Codex. The precise division of
implementation and review work between Matthew and the tool is not recorded
in that PR.

## Kevin Dang (kd548): level files and scores

Kevin contributed the level-file and completed-score persistence
work in `lib/levels/`, including stable generated-level score IDs and support
for existing MS2 score files. MS3 saves best completed scores; it does not
resume unfinished games. Kevin's original implementation PR does not specify
his AI tools or personal review steps.

For the PR #9 installation-guide follow-up, ChatGPT/Codex assisted at Thai's
request with instructions matching the merged CLI. Codex checked the diff and
ran build/tests. Thai's account approved the updated PR. This disclosure is
about the follow-up edits, not Kevin's original implementation.

## Thai Koehnle (tak86): MS3 terminal integration

ChatGPT/Codex assisted with the CLI difficulty/seed selection, solver hint and
par wiring, generated-level integration boundary, score/error handling,
integration tests, and documentation. Review performed with Codex included
checking the diff for unrelated files, preserving the teammate solver and
adapter implementations, inspecting the documented interfaces and generator
handoff, replaying the handwritten CLI, and running `dune build`, `dune test`,
and `git diff --check`. Matthew approved PR #7 and described his review as
AI-assisted. Thai's separate personal review steps for this contribution are
not documented here. The original fixed-seed integration test uses a contract
fixture. The final release also includes the real generator; `test/ms3.t`
completes medium seed 42 in 29 moves and checks score save/reload.

MS3 PR #8 follow-up: at Thai's request, ChatGPT/Codex assisted with complete
seeded-layout snapshots and a same-par nondeterminism regression. Codex
checked the diff and ran build/tests. Thai's account approved the updated PR.
This entry covers the follow-up edits, not the original solver work.

MS3 PR #10 follow-up: at Thai's request, ChatGPT/Codex added the real medium/42
CLI completion/save/reload regression, updated generator documentation, and
integrated the full-layout replay checks from #8. Codex checked the diff and
ran build/tests. Thai's account approved the updated PR. These checks and
approval do not establish a separate human review of every assisted edit.

## Naman Soni (ns2227): MS3 generated-rules validation

Naman contributed generated-level rules tests (`test/test_rules_generated.ml`)
and the stress executable (`experiments/rules_fuzz.ml`) with Claude assistance.
In PR #11, he stated that he reviewed and ran the work. Thai approved the
corrected PR. These tests replay solver paths through the engine, exercise
undo/restart and rule invariants, and search reachable states for soft locks.

## MS3 release materials (2026-12-07)

ChatGPT/Codex assisted Thai with the release validation record, gallery
metadata, report drafting and revision, and source ZIP preparation. The
validation record states which build, test, and CLI commands were run and
their limits. Gamunu separately recorded the fresh-clone/fresh-switch
installation check in `INSTALL.md`. The team produced the product video.
