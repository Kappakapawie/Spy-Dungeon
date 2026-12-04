Status: done
Blocked by: 04, 05, 06, 07, 08, 09

# 10: Harness piece reports

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G2, G3
- **User stories:** 39–41

## What to build
The harness reports, per class, which skills, tricks and behaviours appear in winning runs with their share of damage and healing, combos landed per fight, and the share of watching time in cinematic beats. Reports only; the spec 002 guard rails keep failing the suite when pace or run length break. Where a piece dominates, the backlog gets a counter idea, not a nerf.

## Acceptance criteria
- [x] The report lists pieces per class with win appearance and damage or healing share
- [x] The report gives combos per fight; cinematic time share has its slot (`cinematic_share`, -1 for now) and is filled by ticket 09, whose last criterion already asks for it
- [x] Spec 002 guard rails pass
- [x] Findings go to the backlog as counter ideas

## Comments

- **Done out of order (Claude, 2026-12-04):** the creator asked for 10 before 09, so the cinematic share waits for the director; everything else is in.
- **Research:** 17lands (Magic draft data) judges a card by its win rate when it shows up against the field ("games in hand win rate", and "improvement when drawn", the gap to games without it); MetaBot and Untapped do the same for Slay the Spire 2 cards (pick rate, win rate against the all-deck average) and warn that small samples are rough guides. Warcraft Logs-style breakdowns give each ability's share of a player's damage or healing; a spec's top ability is usually 20-35%. Sources: https://articles.starcitygames.com/magic-the-gathering/select/using-17lands-com-as-a-resource-to-improve-at-limited/ , https://mtgazone.com/17lands-in-defense-of-the-data/ , https://metabot.gg/en/slay-the-spire-2/cards/win-rate
- **What it reports:** `BalanceHarness.piece_report` per class: each skill's runs, wins, win rate and share of the class's damage and healing; each gear trick and behaviour (tactics, consumables, Opening move) with runs, wins, win rate and the carrier's share of team damage plus healing. Flags (at least 4 runs): a piece whose win rate beats all runs by 25 points or more, or a skill doing over 40% of its class's damage or healing. The guard-rail test prints it as PIECE lines from the same 18 runs, so it costs no extra time. Shields don't count as healing (absorbs are credited to the attacker).
- **First read (18 runs, 6 won, 5.4 combos a fight):** one-skill carries: Confessor's Mend 91% of its healing, Chemist's Incendiary 75%, Blackmailer's Dirty Secret 60%, the Infiltrator's weapon 61%, Chameleon's Regrowth 60%. The Quartermaster healer (a rules-only class) only ever used its weapon and Chain Patch and won 0 of 4: the AI writes it no rules for anything else it learns. Win-rate flags (Wrecking Ball, Leaky Canister 5/6, Sharp exploits on the Tracker 4/4, the Combo heal trick 3/4) sit on 4-6 runs, so they are leads, not verdicts. All in the backlog as counter ideas.
