# Session log

Newest at the top. Each entry: date, done, next, blockers, spec status.

## 2026-12-03 (session 6)
- **Done:** Ticket 03, the first playable fight (top-down view, speed control, team frames with threat as share of pull, rule captions, fight log), verified on the creator's PC. The creator postponed the feel check (2.4) and asked for Claude's player-eye view instead: readable, but no stakes, no decisions in the rules, nothing to react to, a diagram look and a noisy log. Started ticket 04: effects, auto-attacks, interrupts, dispels, crowd control, setups, revives, the three starting kits as JSON, the agent builder, a Fixer to answer, a framing camera, 2x default speed and a filtered colour log.
- **Then:** 43 tests pass on the creator's PC. Balance probe found a cliff (no downs up to 2.7x enemy damage, downs in most fights at 2.8x); default set to 2.75x. Ticket 04 closed.
- **Next:** Confirm 2.75x in the next test run, then ticket 05 (level-up choices).
- **Blockers:** None.
- **Spec status:** 001: tickets 01-04 done, 05-12 ready.

## 2026-12-03 (session 5)
- **Done:** Ticket 02, the combat simulation core: deterministic 0.1 s ticks, threat with 110%/130% switching, taunt, heal threat, three resources, global cooldown, casts, armor, movement, behaviour rules, event log. 21 tests pass on the creator's PC. The session script now fails on script errors (GUT exits 0 when a test file can't load).
- **Next:** Ticket 03, the first playable fight on screen.
- **Blockers:** None.
- **Spec status:** 001: tickets 01-02 done, 03-12 ready.

## 2026-12-03 (session 4)
- **Done:** Spec 001 approved; decisions 0016-0022 logged; 12 tickets written. Ticket 01 (project skeleton) built and verified on the creator's PC: tests pass, title screen renders, pushed to GitHub from the PC.
- **Next:** Ticket 02, the combat simulation core.
- **Blockers:** None.
- **Spec status:** 001 approved; ticket 01 done, 02-12 ready.

## 2026-12-03 (session 3)
- **Done:** Phase 1 research (`docs/RESEARCH.md`): the nine classes, the dungeon experience, watchable auto-combat, spy classes, bosses, comic look. Wrote the M1 spec `docs/specs/001-m1-beta.md` with two test seams (encounter simulation, run state machine) and a balance harness.
- **Next:** Creator approves the spec (1.6), then tickets (1.7) and the one-time Godot setup (2.0).
- **Blockers:** Spec approval. Godot can't be downloaded in Claude's workspace, so the creator supplies the Linux binary.
- **Spec status:** 001 written, approval pending.

## 2026-12-03 (session 2)
- **Done:** Grill round 2 accepted (decisions 0009-0013). Switched the engine from browser to Godot 4 (0014), with combat as a deterministic simulation kept apart from the visuals (0015). Wrote `docs/DESIGN.md` and the process map `docs/PROCESS.md`. The grill is finished.
- **Next:** Phase 1 in `docs/PROCESS.md`: research, then the M1 spec, then the creator's approval.
- **Blockers:** None.
- **Spec status:** No spec yet.

## 2026-12-03 (session 1)
- **Done:** Bootstrapped the repo (CLAUDE.md, agent skills, skill config, doc stubs). Wrote the vision into README. Grill round 1 settled goals G1-G3, milestones M1-M4 and decisions 0003-0008. Recorded the whole founding conversation in `docs/CONVERSATION.md`.
- **Next:** Creator answers grill round 2 (see `docs/CONVERSATION.md` section 4), then the M1 spec.
- **Blockers:** Round 2 answers.
- **Spec status:** No spec yet.
