Status: done
Blocked by: 08

# 11: Art pass

- **Spec:** 001 (M1)
- **Process step:** 2.12
- **Goals affected:** G1
- **User stories:** 4, 18, 20, 61–64

## What to build
Comic-book look: outline and halftone shader, palettes per map with 60/30/10 slots, agent and boss art, captions and held frames on key moments, the three lairs and all screens.

## Acceptance criteria
- [x] Every map uses a palette with dominant, secondary and accent slots, and only agents, danger and loot use the accent
- [x] Big hits, crits, saves and deaths get a caption and a short held frame
- [x] Art can be changed in the Godot editor without touching game rules

## Comments
- 2026-12-03 (session 10): all three criteria pass on the creator's PC (`tests/scenarios/test_art.gd`, 136 tests in all) and were checked by eye in captured frames of all three lairs, the menu and the briefing. Art is drawn in code from resources in `art/` (decision 0035): no bundled sprites, portraits or comic font yet; those can be dropped into the UnitLook and theme resources later. Loot isn't shown on the map yet, so the accent's loot use is only in the palette rule.
