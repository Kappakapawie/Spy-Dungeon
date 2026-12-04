class_name Codex
extends RefCounted
## The in-game codex: every class and boss, and the real history behind them
## (decision 0012: codenames that wink at real spies, not literal depictions).


static func classes() -> Array:
	return [
		{"id": "enforcer", "name": "Enforcer", "based_on": "the vanilla Warrior",
			"text": "Bodyguard and street brawler. Builds adrenaline from hitting and being hit, holds the enemy's attention with Taunt and Hammer Fist, and survives the worst with Shield Wall."},
		{"id": "confessor", "name": "Confessor", "based_on": "the vanilla Priest",
			"text": "Field medic who doubles as an interrogator. Shields, heals and purges poisons, curses and charms, and gets the fallen back on their feet between fights."},
		{"id": "infiltrator", "name": "Infiltrator", "based_on": "the vanilla Rogue",
			"text": "Silent assassin. Builds setups with focus and cashes them in with Take Down; Kick stops casts and Sap takes an enemy out of the fight."},
		{"id": "diplomat", "name": "Diplomat", "based_on": "the vanilla Paladin",
			"text": "Untouchable envoy. Can tank, heal or fight; Diplomatic Immunity makes them briefly invulnerable."},
		{"id": "tracker", "name": "Tracker", "based_on": "the vanilla Hunter",
			"text": "Marksman with a trained dog. Traps, Play Dead to drop threat, and a Tranquilizer Dart that calms an enraged enemy."},
		{"id": "quartermaster", "name": "Quartermaster", "based_on": "the vanilla Shaman",
			"text": "Gadget expert. Deploys jammers and cleaners that counter specific threats, heals in chains, and has a Backup Plan to revive themself."},
		{"id": "chemist", "name": "Chemist", "based_on": "the vanilla Mage",
			"text": "Demolitions and chemical warfare. Huge bursts and area damage, a Sedative Dart to take an enemy out, and a Cryo Shell to escape."},
		{"id": "blackmailer", "name": "Blackmailer", "based_on": "the vanilla Warlock",
			"text": "Leverage and slow ruin. Pressure that ticks over time, a turned informant as a pet, curses, and an Insurance Policy that revives an ally."},
		{"id": "chameleon", "name": "Chameleon", "based_on": "the vanilla Druid",
			"text": "Master of disguise. Switches cover to tank, heal or fight, and can revive a fallen ally in the middle of a fight."},
	]


static func bosses() -> Array:
	return [
		{"id": "dancer", "name": "The Dancer", "inspired_by": "Mata Hari",
			"history": "Margaretha Zelle, a Dutch exotic dancer in Paris, was executed by France in 1917 as a German spy; how much she really spied is still argued about.",
			"mechanic": "Charms the team's strongest damage dealer, who turns on the team until purged."},
		{"id": "gentleman_traitor", "name": "The Gentleman Traitor", "inspired_by": "Kim Philby and the Cambridge Five",
			"history": "Philby rose high in British intelligence while spying for the Soviet Union, part of a ring recruited at Cambridge in the 1930s; he fled to Moscow in 1963.",
			"mechanic": "Poisoned Toast cuts healing on his target; the Old Boys make every enemy hit harder while they live."},
		{"id": "ace_of_spies", "name": "Ace of Spies", "inspired_by": "Sidney Reilly",
			"history": "A master of disguise who worked for British intelligence in Russia after the 1917 revolution, with so many identities that his origins are still uncertain.",
			"mechanic": "Changes disguise at 66% and 33% health and sets the ground on fire under his target."},
		{"id": "phantom_network", "name": "The Phantom Network", "inspired_by": "Juan Pujol García, codename Garbo",
			"history": "A Spanish double agent who fed Nazi Germany reports from a network of 27 invented agents, helping to mislead it about the D-Day landings.",
			"mechanic": "Summons decoys and real agents, and enrages if the fight drags on."},
		{"id": "syndicate_head", "name": "The Admiral, head of the Syndicate", "inspired_by": "Admiral Wilhelm Canaris",
			"history": "Canaris ran Nazi Germany's military intelligence, the Abwehr, from 1935 while secretly working against the regime; he was executed in 1945.",
			"mechanic": "Orders a kill on your strongest damage dealer (interrupt it), calls his guard, then plays the double game with a damage buff a purge can strip."},
	]
