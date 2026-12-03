Status: done
Blocked by: None

# 01: Project skeleton

- **Spec:** 001 (M1)
- **Process step:** 2.1
- **Goals affected:** G1, G2, G3
- **User stories:** —

## What to build
Godot 4.7 project with the three-layer folder layout (simulation, run, view), data and tests folders, a main scene that opens an empty DEAD DROP window, GUT vendored, a headless test command that writes a results file, and one passing smoke test.

## Acceptance criteria
- [x] The project opens in Godot 4.7.2 without errors
- [x] Running the main scene shows an empty window titled DEAD DROP
- [x] The headless test command runs GUT and writes a JUnit XML results file
- [x] One smoke test passes

## Comments
- 2026-12-03: Verified on the creator's PC with Godot 4.7.2: 1 test, 2 asserts passing; title screen captured with Movie Maker mode.
