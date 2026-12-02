# Decisions

Append-only, newest at the bottom.

## 0001: Specs and tickets live in docs/specs/
Specs and tickets are local markdown under `docs/specs/` rather than a hosted issue tracker, so the repo is self-contained.

## 0002: Decision log replaces ADRs
Decisions are appended here as short entries instead of separate files in `docs/adr/`, to keep the record in one readable place.

## 0003: Five-agent teams, 1 tank / 1 healer / 3 DPS
Vanilla's dungeon shape is what made the trinity click for the creator, and it leaves room for hybrids to pick a role.

## 0004: Agent death is permanent unless revived before the mission ends
A downed agent can be revived by a teammate with a revive skill; it is gone for good if the team wipes or the mission ends with it down. Keeps the "healer saved me" feeling and lets a weak team doom you.

## 0005: Missions play live with a speed control; no offline progress in M1
The joy is seeing the build work, so missions are watched, not returned to.

## 0006: Decisions only at calm moments
Talent and skill picks on level-up; loot, gear and behaviour between missions. Never during combat, which is the payoff you watch.

## 0007: The mole is occasional and high-stakes
Not every team has one; when it appears, how much power the team gave it decides the ending. Fits the wind-down player while keeping betrayal a shock.

## 0008: M1 is single-player with AI teammates, in the browser
Proves the core loop is fun before building multiplayer; a browser game is playable with nothing to install.
