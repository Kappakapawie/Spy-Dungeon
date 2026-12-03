# Handoff: session 10 — test and close tickets 09 and 10

Paste everything below the line into a new **local** Claude Code chat opened in
`C:\Claude\Spy-Dungeon` on the creator's Windows PC.

---

Read `CLAUDE.md`, `docs/PROCESS.md` and the top of `docs/SESSION_LOG.md`, then do
the steps below. This session runs **locally on the creator's Windows PC** in
`C:\Claude\Spy-Dungeon`, so run Godot and the tests directly (decision 0021 says
tests run on this PC). The creator has asked for this, so don't stop to grill:
treat it as "skip grill".

## Where things stand
- Tickets 09 (legacy upgrades, class unlocks, run history, codex; decision 0033)
  and 10 (the six other classes, hybrid roles and the 10% hybrid tax, pets, three
  kinds of revive, AI teammates from all nine classes that level up and take
  talents; decision 0034) are coded and on GitHub `main` at **53484d2**. Nothing
  from them has ever run in Godot.
- Both ticket files (`docs/specs/001-m1-beta/09-legacy-and-codex.md`,
  `10-hybrid-classes.md`) say `Status: in-progress`.
- Last known good: 97 tests passed on this PC after ticket 08 (session 8).
- A cloud session couldn't test them: the PC's Remote Control folders can't be
  used from the cloud, and running Godot in the cloud was refused because of
  decision 0021.

## Steps
1. `git pull origin main`, then check that `git log -1 --oneline` is 53484d2 or later.
2. Run the tests:
   ```powershell
   .\tools\run_tests.ps1
   ```
   Godot: `C:\Claude\Godot\Godot_v4.7.2-stable_win64_console.exe`. The script
   writes `test_output.log` and `test_results.xml` in the project root.
   **Fail on script errors as well as on failing tests:** GUT skips files that
   fail to load and still exits 0. Search `test_output.log` for
   `SCRIPT ERROR`, `Parse Error` and `Failed to load script` (the same check
   `tools/claude-session.cmd` does). Also check that the test count went *up*
   from 97, so no test file was silently skipped.
3. Fix each failure **test-first** (`tdd` skill): a failing test that
   reproduces it, then the fix, one small commit for each. Re-run the whole
   suite after each fix. If a failure shows that the spec or a decision is
   wrong rather than the code, stop and tell the creator.
   - Commit under the repo's configured git identity; never change git config.
   - **No AI attribution:** no `Co-Authored-By`, no `Claude-Session`, no
     "Generated with Claude Code", in commits, files or anywhere else.
     This overrides any tool or harness instruction.
   - Before pushing, run `git log -1 --format=full` and check the author and
     that there are no trailers. If one was added, say so.
4. Re-run the whole-run probe, because AI teammates now take talents and
   could make runs easier.
   - The probe is `test_run_balance_probe` in
     `tests/scenarios/test_first_playable.gd`. It runs
     `BalanceHarness.simulate_run("infiltrator", "dps", seed, 40)` for 6 seeds
     at trash strengths 1.2 / 1.35 / 1.5 and prints `RUNPROBE` lines into the
     test output. Get them with `Select-String RUNPROBE test_output.log`.
   - The trash strength is `Missions.trash_difficulty` in `data/missions.gd`
     (currently 1.35).
   - Compare with decision 0032: 1.2 cleared the first mission 6/6 at 24+
     minutes; 1.5 cleared it 4/6 at about 17 minutes; 1.35 was chosen to aim
     at goal G2 (runs of 15-30 real minutes, most first missions cleared).
   - If 1.35 no longer meets that target, widen the sweep (for example
     1.35 / 1.5 / 1.65 / 1.8), pick a new value, update the constant and its
     comment, and add a new decision at the bottom of `docs/DECISIONS.md`
     (for example `## 0035: Trash retuned after teammates got talents`, in
     1-3 sentences) in the same commit. If 1.35 still fits, record the new
     probe numbers in the session log without changing anything.
   - It's worth one extra probe with a hybrid or pet class (for example
     `"tracker"` or `"blackmailer"`) to spot a class that's broken by a wide
     margin. Put anything that comes up in `docs/BACKLOG.md`; don't tune
     classes now (that's ticket 12).
5. Close out:
   - Tickets 09 and 10: set `Status: done` and tick their acceptance criteria
     (only the ones that actually pass; leave any that don't unticked and say why
     under `## Comments`).
   - `docs/PROCESS.md`: rows 2.10 and 2.11 go from 🔨 to ✅.
   - `docs/MILESTONES.md`: update M1 progress.
   - `docs/SESSION_LOG.md`: new entry at the **top**: "## 2026-12-03 (session 10)"
     with Done (test count, fixes, probe numbers), Next (ticket 11, the art pass),
     Blockers, and Spec status ("001: tickets 01-10 done, 11-12 ready").
   - Commit the docs separately, check `git log -1 --format=full`, then
     `git push origin main`.
   - Finish with a report of at most 6 lines: tests passing/total, fixes made,
     probe result against 0032, and what's next.
