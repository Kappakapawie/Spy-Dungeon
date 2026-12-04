# Backlog

Newest at the top. Format: `- [source, YYYY-MM-DD] item`

- [Claude, 2026-12-04] Runs end now (ticket 002/05), but winning is too easy and deaths come too early. 18 uncapped autopilot runs (Enforcer tank, Confessor healer, Infiltrator DPS, 6 seeds each): 9 wins (15-22 minutes), deaths 5 in operation 1, 3 in operation 2, 1 in operation 3; the Confessor healer won 1 of 6, the Infiltrator 5 of 6. Spec 002 wants most runs to die in operation 2 or 3 and wins to be rare at first. For ticket 07's guard rails and balance (0036).
- [creator, 2026-12-03] Maybe later: let the player shape the whole team, not just their own agent, once single-player is fun (decision 0039).
- [Claude, 2026-12-03] Art upgrades the creator can drop in (decision 0035): real sprites in `art/looks/*.tres` (texture), portraits (portrait), a comic font in `art/theme/comic_theme.tres`, floor textures in `art/maps/*.tres`. Units often overlap and their names collide in crowded fights; consider spreading tokens or shortening labels.
- [Claude, 2026-12-03] Runs never end (ticket 12, goal G2). Uncapped probes (6 seeds, Infiltrator DPS, up to 120 fights): at trash 1.35-1.65 no run dies, all 22 missions in 120 fights (about 69 minutes and still going); at 1.8-2.2 runs either die in the first mission or go 60+ minutes. The same happens before ticket 10, so decision 0032's "24+ minutes" came from the probe's 40-fight cap. No trash value gives 15-30 minute runs; Heat (+15% per operation) doesn't outgrow the team's levels, gear and talents. Needs a structural fix, such as steeper Heat, a final operation, or bosses that scale harder.
- [Claude, 2026-12-03] Player as healer is the weak link (ticket 12). Probe of every class and role at trash 1.35 (60-fight cap): deaths only with the player as Chameleon healer (3/6), Confessor DPS (3/6) or Confessor healer (2/6); every other combination never dies. At 2.0, Confessor healer dies 4/6, while Enforcer, Blackmailer and the hybrids in DPS die 0/6. The autopilot's healer choices (or player-healer rules) look weaker than the AI healer teammate's. No class is broken by a wide margin; pets (Tracker, Blackmailer) are in line.
- [Claude, 2026-12-03] `tools/run_tests.ps1` exits 1 in Windows PowerShell 5.1 even when all tests pass: Godot's "ObjectDB instances leaked" warning goes to stderr and `$ErrorActionPreference = "Stop"` turns it into an error. Read `test_output.log` for the real result, or set the preference to Continue around the Godot call.

- [creator, 2026-12-03] More boss variety beyond M1's four (M4): each boss should pressure a different role, as Poisoned Toast does for tank and healer.

- [Claude, 2026-12-03] Add `*.json` to the export filter when setting up Windows exports (decision 0023).
