class_name Autopilot
extends RefCounted
## Simple choices for runs nobody is steering (captures, balance checks):
## the first skill on offer, the first talents that can be taken (filling the
## trees in order), and every item that scores as an upgrade.


static func choose(p: AgentProgress) -> void:
	while not p.skill_offers.is_empty():
		p.choose_skill(str(p.current_offer()[0]))
	var kit := ClassKits.kit(p.class_id)
	var guard := 0
	while p.talent_points > 0 and guard < 50:
		guard += 1
		var took := false
		for tree in kit["trees"]:
			for t in tree["talents"]:
				if not took and p.can_take_talent(str(t["id"])):
					took = p.take_talent(str(t["id"]))
		if not took:
			break
	for item in p.bag.duplicate():
		if p.upgrade_score(item) > 0.0:
			p.equip(str(item["id"]))
