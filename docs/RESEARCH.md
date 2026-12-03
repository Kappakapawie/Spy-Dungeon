# Research notes (Phase 1)

Background research behind the M1 spec. Each section ends with what it means for DEAD DROP.

## 1. The nine vanilla-era classes

| Class | Roles | Resource | Three talent trees | Strengths | Weaknesses |
|-------|-------|----------|--------------------|-----------|------------|
| Warrior | Tank, melee DPS | Rage, built by dealing and taking damage | Arms, Fury, Protection | Best tank, strong melee damage once geared | No healing and no self-sustain; slow to start before rage builds |
| Paladin | Healer, tank, melee DPS | Mana | Holy, Protection, Retribution | Very hard to kill (immunity bubble, emergency full heal), blessings and auras for the team | Low damage, runs out of mana, few ways to escape or control enemies |
| Hunter | Ranged physical DPS | Mana | Beast Mastery, Marksmanship, Survival | A pet tanks for them, traps for crowd control, feign death drops threat | Weak at point-blank range; gear depends on one ranged weapon |
| Rogue | Melee DPS | Energy plus combo points | Assassination, Combat, Subtlety | High single-target damage, stealth, interrupts, crowd control out of combat (Sap) | Fragile, poor area damage |
| Priest | Healer, ranged magic DPS | Mana | Discipline, Holy, Shadow | Strongest healer, shields, dispels, mass fear, resurrection | Fragile; Shadow gives up healing to deal damage |
| Shaman | Healer, melee DPS, ranged magic DPS | Mana | Elemental, Enhancement, Restoration | Totems buff the group and counter specific threats (fear, poison, fire); chain heal; can revive itself | A jack of all trades; totems are fixed in place |
| Mage | Ranged magic DPS | Mana | Arcane, Fire, Frost | Highest burst and area damage; Polymorph crowd control; Blink and Ice Block to escape | Fragile, high threat, very mana-hungry |
| Warlock | Ranged magic DPS | Mana, paid for with health (Life Tap) | Affliction, Demonology, Destruction | Damage over time, demon pets, curses, fear, Soulstone to pre-revive an ally | Slow to ramp up; Life Tap costs health |
| Druid | Tank, healer, melee DPS, ranged magic DPS (by changing shape) | Mana in caster form, rage as a bear, energy as a cat | Balance, Feral, Restoration | Covers every role; revives in combat (Rebirth); restores a healer's mana (Innervate) | Can only fill one role at a time; good at all of them, the best at none |

**Patterns that made vanilla work, and that DEAD DROP keeps:**
- **Hybrid tax.** Pure classes (Warrior, Rogue, Mage, Hunter, Warlock, Priest) do their one job best. Hybrids can do several jobs but each a little worse. That's why "if two can heal, one heals and the other goes DPS" is a real decision.
- **Talent trees are identity.** Each class has three trees of about 15 talents with prerequisites. Deep points unlock a defining ability. Spreading points means flexibility; going deep means a specialist.
- **New abilities keep arriving while levelling,** and each one changes how you play.
- **Counters are specific.** Fear counters (Tremor Totem, Berserker Rage), dispels (Priest, Paladin, Shaman), interrupts (Rogue Kick, Warrior Pummel), crowd control (Polymorph, Sap, traps), enrage removal (Hunter Tranquilizing Shot). A team missing a counter has to make it up another way or fail.
- **Resources shape rhythm.** Rage builds as the fight goes on; energy is quick bursts; mana runs dry over a long fight, so healers have to manage it.

**For DEAD DROP:** keep all nine roles, the three trees per class, the hybrid tax and specific counters. Simplify the numbers: about 10 talents per tree, and a cap of 6 active skills, so a new skill competes for a slot.

## 2. How a player experiences a five-person dungeon

- **The rhythm is pull, fight, rest, then a boss.** The tank pulls a pack, the team kills it in a set order (marks: skull first, X second, CC'd targets last), then rests to regain mana and health. A boss sits at the end of a wing.
- **Threat is the hidden system everyone feels.** The tank builds threat so enemies hit them. A DPS who out-damages the tank's threat pulls aggro and usually dies. A healer's healing also creates threat, spread across all enemies.
- **Healing pressure is the tension.** Whether the healer's mana lasts through the boss is the question of the fight.
- **Bosses teach one idea each:** an add to kill first, a fear, a spot not to stand in, an enrage timer, a mind control.
- **Wipes are understood.** After a wipe, players say why: "the tank lost aggro", "nobody interrupted". That's goal G1.
- **Loot is the payoff,** and each boss has its own list. Seeing the item you wanted drop is a highlight.

**For DEAD DROP:** missions are a chain of trash packs and bosses with rests in between. Show threat, mana and cooldowns on screen. Each boss teaches one mechanic that a counter answers. Every fight gets an after-action report that answers "why".

## 3. What makes watching auto-battles satisfying

Drawn from auto-battlers and games where you set behaviour rules (Final Fantasy XII gambits, Dragon Age tactics, Teamfight Tactics, Darkest Dungeon):
- **Behaviour rules you can read.** A short "if this, then that" priority list per agent ("if an ally is below 40% health → big heal"). When something works, you can see which rule fired.
- **Clarity over spectacle.** Big readable hits, clear colours by role, a short pause on key moments (a crit, a save, a death).
- **Reasons, not just results.** A death recap ("killed by The Dancer's Kiss while charmed; no dispel available") turns a loss into a lesson.
- **Speed control.** Pause, 1×, 2× and 4×, so a calm watcher can slow down the important moment.
- **Decisions before the fight, payoff during it.** This matches decision 0006.

**For DEAD DROP:** gambit-style behaviour rules are the "behaviour" choice, highlighted on screen when they fire. Speed control, a fight log, an after-action report and a death recap support G1.

## 4. From vanilla classes to spy classes

Original names and themes; vanilla supplies the role, the mechanics and the counters.

| Spy class | Based on | Roles | Fantasy | Signature mechanics |
|-----------|----------|-------|---------|----------------------|
| **Enforcer** ★ | Warrior | Tank, DPS | Bodyguard and street brawler | Adrenaline (rage), taunt, Shield Wall, interrupt |
| **Confessor** ★ | Priest | Healer, DPS | Field medic who doubles as an interrogator | Shields, dispels, mass panic, resuscitation; Interrogation is the shadow tree |
| **Infiltrator** ★ | Rogue | DPS | Silent assassin | Focus (energy) plus setups (combo points), stealth opener, Sap, interrupt, Vanish |
| **Diplomat** | Paladin | Healer, tank, DPS | Untouchable envoy | Diplomatic Immunity (bubble), team auras, emergency full heal, dispel |
| **Tracker** | Hunter | DPS | Marksman with a trained dog | Dog companion, traps, Play Dead (drops threat), Tranquilizer Dart (removes enrage) |
| **Quartermaster** | Shaman | Healer, DPS | Gadget expert | Deployable gadgets (totems): jammer against panic, field cleaner against poison; Backup Plan (self-revive) |
| **Chemist** | Mage | DPS | Demolitions and chemical warfare | Incendiary, Cryogenic and Experimental trees; Sedative Dart (polymorph), Cryo Shell (ice block), area bursts |
| **Blackmailer** | Warlock | DPS | Leverage and slow ruin | Pressure over time (DoTs), a turned informant as a pet, curses, Insurance Policy (pre-revive) |
| **Chameleon** | Druid | Tank, healer, DPS | Master of disguise who changes cover mid-mission | Covers: Heavy (tank), Shadow (melee), Medic (healer), Field (ranged); combat revive |

★ = starting class (decision 0011): one tank, one healer and one DPS. All three are pure classes, the simplest way to learn the trinity; the hybrids are the unlocks.

## 5. Bosses and the spies behind them

Bosses are villains of the Syndicate. Each one winks at a notorious real spy, and the codex says who.

| Boss | Inspired by | The one idea it teaches | Counters it rewards / weaknesses it punishes |
|------|-------------|-------------------------|-----------------------------------------------|
| **The Dancer** | Mata Hari, dancer and WWI double agent | Charm: she turns your strongest DPS against the team for 8 seconds | Rewards dispels and crowd control on the charmed ally; punishes teams with no dispel |
| **The Gentleman Traitor** | Kim Philby and the Cambridge Five | Four "Old Boys" protect him and buff each other until each is dealt with | Rewards crowd control and area damage; punishes teams with neither |
| **The Gentleman Traitor**, second mechanic | (same) | **Poisoned Toast**: a stacking debuff on his target that cuts healing received by 25% per stack (up to 75%) and can't be purged. Based on vanilla's Mortal Strike and wound effects | Rewards shields (absorbs aren't affected), defensive cooldowns timed to the stacks, crowd control on the Old Boys and fast kills; punishes teams that rely on raw healing |
| **Ace of Spies** | Sidney Reilly, master of disguise | Changes disguise each phase and leaves incendiary ground to avoid | Rewards ranged and mobile agents; punishes slow melee teams |
| **The Phantom Network** (final boss) | Juan Pujol García ("Garbo"), who ran a network of 27 invented agents | Summons decoy agents; only the real ones hurt, and an enrage timer runs | Rewards target-switching and high DPS; punishes low damage |

Missions are set in Evil Genius-style lairs: a Monte Carlo casino, an embassy ball and a mountain base.

## 6. The comic-book look and the 60/30/10 rule

- **Spider-Verse traits to borrow:** thick ink outlines, halftone and Ben-Day dot shading, flat colour fills, offset-print colour misregistration on hits, on-screen onomatopoeia ("THWACK"), and held frames on impact.
- **60/30/10:** 60% one dominant value and colour (floors and walls), 30% a secondary one (furniture and cover), 10% an accent reserved for what matters (agents, danger zones, loot). The accent is never used for decoration, so danger is always readable.
- **In Godot:** a canvas outline-and-halftone shader on 2D sprites, a palette resource per map with three slots so the rule is enforced, and floating text as comic captions.
