class_name FirstPlayable
extends RefCounted
## Placeholder content for the first playable fight (ticket 03): a five-agent
## team against a three-enemy pack. Real class kits replace this in ticket 04.

const PLAYER_ID := "knife"


static func setup() -> Dictionary:
	return {
		"units": [
			{"id": "bulwark", "name": "Bulwark", "team": "agents", "role": "tank", "tank": true,
				"max_health": 3000.0, "armor": 600.0, "crit": 0.05, "threat_multiplier": 1.5,
				"resource": "adrenaline", "x": -20.0, "y": 0.0,
				"abilities": [
					{"id": "hammer_fist", "name": "Hammer Fist", "amount": 60.0, "threat": 3.0},
					{"id": "taunt", "name": "Taunt", "effect": "taunt", "cooldown": 8.0, "gcd": false},
				],
				"rules": [
					{"when": "enemy_target_not_me", "use": "taunt", "label": "Pull it off a teammate"},
					{"when": "always", "use": "hammer_fist", "label": "Hold the line"},
				]},
			{"id": "knife", "name": "Knife", "team": "agents", "role": "dps",
				"max_health": 1800.0, "armor": 150.0, "crit": 0.2,
				"resource": "focus", "x": -21.0, "y": 3.0,
				"abilities": [
					{"id": "backstab", "name": "Backstab", "amount": 120.0, "cost": 30.0},
					{"id": "jab", "name": "Jab", "amount": 50.0},
				],
				"rules": [
					{"when": "always", "use": "backstab", "label": "Backstab when focused"},
					{"when": "always", "use": "jab", "label": "Jab while focus builds"},
				]},
			{"id": "marksman", "name": "Marksman", "team": "agents", "role": "dps",
				"max_health": 1700.0, "armor": 100.0, "crit": 0.15, "x": -27.0, "y": -4.0,
				"abilities": [
					{"id": "aimed_shot", "name": "Aimed Shot", "amount": 140.0, "cast": 1.5, "cooldown": 6.0, "reach": 30.0},
					{"id": "quick_shot", "name": "Quick Shot", "amount": 60.0, "reach": 30.0},
				]},
			{"id": "chemist", "name": "Chemist", "team": "agents", "role": "dps",
				"max_health": 1500.0, "crit": 0.1, "resource": "mana", "max_resource": 1200.0,
				"mana_regen": 20.0, "x": -27.0, "y": 4.0,
				"abilities": [
					{"id": "incendiary", "name": "Incendiary", "amount": 220.0, "cast": 2.5, "cost": 80.0,
						"reach": 30.0, "physical": false},
				]},
			{"id": "medic", "name": "Medic", "team": "agents", "role": "healer",
				"max_health": 1600.0, "resource": "mana", "max_resource": 1000.0, "mana_regen": 25.0,
				"x": -30.0, "y": 0.0,
				"abilities": [
					{"id": "quick_patch", "name": "Quick Patch", "effect": "heal", "amount": 180.0,
						"cost": 40.0, "cooldown": 6.0, "reach": 30.0},
					{"id": "field_dressing", "name": "Field Dressing", "effect": "heal", "amount": 350.0,
						"cost": 60.0, "cast": 2.0, "reach": 30.0},
				],
				"rules": [
					{"when": "ally_health_below", "below": 0.5, "use": "quick_patch", "label": "Emergency patch"},
					{"when": "ally_health_below", "below": 0.85, "use": "field_dressing", "label": "Keep them topped up"},
				]},
			{"id": "bruiser", "name": "Syndicate Bruiser", "team": "enemies",
				"max_health": 3900.0, "armor": 300.0, "x": 0.0, "y": 0.0,
				"abilities": [{"id": "haymaker", "name": "Haymaker", "amount": 170.0}]},
			{"id": "gunman", "name": "Syndicate Gunman", "team": "enemies",
				"max_health": 2700.0, "armor": 150.0, "x": 4.0, "y": -6.0,
				"abilities": [{"id": "pistol", "name": "Pistol Shot", "amount": 125.0, "reach": 25.0}]},
			{"id": "fixer", "name": "Syndicate Fixer", "team": "enemies",
				"max_health": 2400.0, "x": 4.0, "y": 6.0,
				"abilities": [{"id": "toxin", "name": "Nerve Toxin", "amount": 100.0, "reach": 20.0, "physical": false}]},
		],
		# The tank opens the pull, so every enemy starts on the tank.
		"threat": {"bruiser": {"bulwark": 300.0}, "gunman": {"bulwark": 300.0}, "fixer": {"bulwark": 300.0}},
		"targets": {"bruiser": "bulwark", "gunman": "bulwark", "fixer": "bulwark"},
	}
