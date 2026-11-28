class_name UpgradeDatabase
extends RefCounted

enum Rarity {
	COMMON,
	RARE,
	EPIC,
	EVOLUTION,
}

const RARITY_COLORS: Dictionary = {
	Rarity.COMMON: Color("#00F0FF"),
	Rarity.RARE: Color("#B95CFF"),
	Rarity.EPIC: Color("#FFD166"),
	Rarity.EVOLUTION: Color("#FF3E9D"),
}

const RARITY_NAMES: Dictionary = {
	Rarity.COMMON: "COMMON",
	Rarity.RARE: "RARE",
	Rarity.EPIC: "EPIC",
	Rarity.EVOLUTION: "EVOLUTION",
}

const UPGRADES: Array[Dictionary] = [
	{
		"id": "multi_shot",
		"title": "MULTI-SHOT",
		"desc": "+1 Extra laser bolt per volley",
		"rarity": Rarity.EPIC,
		"max_stacks": 4,
		"weight": 0.65,
	},
	{
		"id": "rapid_fire",
		"title": "RAPID FIRE",
		"desc": "+20% Turret fire rate",
		"rarity": Rarity.COMMON,
		"max_stacks": 8,
		"weight": 1.35,
	},
	{
		"id": "heavy_core",
		"title": "HEAVY CORE",
		"desc": "+25% Projectile damage",
		"rarity": Rarity.COMMON,
		"max_stacks": 8,
		"weight": 1.35,
	},
	{
		"id": "ricochet",
		"title": "RICOCHET",
		"desc": "Shots bounce to +1 nearby foe",
		"rarity": Rarity.RARE,
		"max_stacks": 4,
		"weight": 0.95,
	},
	{
		"id": "piercing_laser",
		"title": "PIERCING LASER",
		"desc": "Shots pierce through +1 enemy",
		"rarity": Rarity.RARE,
		"max_stacks": 4,
		"weight": 0.95,
	},
	{
		"id": "orbital_drone",
		"title": "ORBITAL DRONE",
		"desc": "+1 Auto-orbiting attack drone",
		"rarity": Rarity.EPIC,
		"max_stacks": 4,
		"weight": 0.70,
	},
	{
		"id": "frost_nova",
		"title": "FROST NOVA",
		"desc": "Pulses a freezing slow wave",
		"rarity": Rarity.RARE,
		"max_stacks": 4,
		"weight": 0.90,
	},
	{
		"id": "critical_overdrive",
		"title": "CRIT OVERDRIVE",
		"desc": "+15% Crit chance & 2x+ crit DMG",
		"rarity": Rarity.RARE,
		"max_stacks": 5,
		"weight": 0.95,
	},
	{
		"id": "magnet_field",
		"title": "MAGNET FIELD",
		"desc": "Wider magnet & +25% crystals",
		"rarity": Rarity.COMMON,
		"max_stacks": 5,
		"weight": 1.15,
	},
	{
		"id": "nano_repair",
		"title": "NANO REPAIR",
		"desc": "Restore 35% HP & +25 Max HP",
		"rarity": Rarity.COMMON,
		"max_stacks": 6,
		"weight": 1.10,
	},
]

const EVOLUTIONS: Array[Dictionary] = [
	{
		"id": "evo_prism_lance",
		"title": "PRISM LANCE",
		"desc": "SYNERGY: +1 Bolt, +2 Pierce & +35% Prismatic DMG",
		"synergy_label": "MULTI-SHOT + PIERCING",
		"rarity": Rarity.EVOLUTION,
		"max_stacks": 1,
		"weight": 4.0,
		"requires": {"multi_shot": 2, "piercing_laser": 2},
	},
	{
		"id": "evo_cryo_satellites",
		"title": "CRYO SATELLITES",
		"desc": "SYNERGY: +2 Frost Drones that freeze on contact",
		"synergy_label": "DRONE + FROST NOVA",
		"rarity": Rarity.EVOLUTION,
		"max_stacks": 1,
		"weight": 4.0,
		"requires": {"orbital_drone": 2, "frost_nova": 2},
	},
	{
		"id": "evo_storm_chain",
		"title": "STORM CHAIN",
		"desc": "SYNERGY: +2 Bounces & ricochets auto-CRIT",
		"synergy_label": "RICOCHET + CRIT OVERDRIVE",
		"rarity": Rarity.EVOLUTION,
		"max_stacks": 1,
		"weight": 4.0,
		"requires": {"ricochet": 2, "critical_overdrive": 2},
	},
]


static func get_all_upgrade_entries() -> Array[Dictionary]:
	var all_entries: Array[Dictionary] = []
	for item: Dictionary in UPGRADES:
		all_entries.append(item)
	for evo: Dictionary in EVOLUTIONS:
		all_entries.append(evo)
	return all_entries


static func get_rarity_color(rarity: int) -> Color:
	return RARITY_COLORS.get(rarity, Color("#00F0FF")) as Color


static func get_rarity_name(rarity: int) -> String:
	match rarity:
		Rarity.COMMON:
			return Localization.t("rarity_common")
		Rarity.RARE:
			return Localization.t("rarity_rare")
		Rarity.EPIC:
			return Localization.t("rarity_epic")
		Rarity.EVOLUTION:
			return Localization.t("rarity_evolution")
	return Localization.t("rarity_common")


static func get_upgrade_title(data: Dictionary) -> String:
	var uid: String = str(data.get("id", ""))
	var key: String = "upg_%s_title" % uid
	var res: String = Localization.t(key)
	return str(data.get("title", "")) if res == key else res


static func get_upgrade_desc(data: Dictionary) -> String:
	var uid: String = str(data.get("id", ""))
	var key: String = "upg_%s_desc" % uid
	var res: String = Localization.t(key)
	return str(data.get("desc", "")) if res == key else res


static func get_synergy_label(data: Dictionary) -> String:
	var uid: String = str(data.get("id", ""))
	var key: String = "upg_%s_syn" % uid
	var res: String = Localization.t(key)
	return str(data.get("synergy_label", "")) if res == key else res


static func is_evolution_id(upgrade_id: String) -> bool:
	for evo: Dictionary in EVOLUTIONS:
		if str(evo["id"]) == upgrade_id:
			return true
	return false


static func get_unlocked_evolutions(acquired: Dictionary) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	for evo: Dictionary in EVOLUTIONS:
		var uid: String = str(evo["id"])
		if int(acquired.get(uid, 0)) >= int(evo["max_stacks"]):
			continue
		var reqs: Dictionary = evo["requires"] as Dictionary
		var met: bool = true
		for req_key_var: Variant in reqs.keys():
			var req_key: String = str(req_key_var)
			var req_lv: int = int(reqs[req_key])
			if int(acquired.get(req_key, 0)) < req_lv:
				met = false
				break
		if met:
			unlocked.append(evo)
	return unlocked


static func roll_cards(count: int, acquired: Dictionary, exclude_ids: Array[String] = []) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	var evo_candidates: Array[Dictionary] = []
	for evo: Dictionary in get_unlocked_evolutions(acquired):
		if not exclude_ids.has(str(evo["id"])):
			evo_candidates.append(evo)

	# Guarantee 1 newly unlocked Evolution card in the roll when eligible
	if not evo_candidates.is_empty() and chosen.size() < count:
		evo_candidates.shuffle()
		chosen.append(evo_candidates[0])

	var pool: Array[Dictionary] = []
	for item: Dictionary in UPGRADES:
		var uid: String = str(item["id"])
		var current_stacks: int = int(acquired.get(uid, 0))
		if current_stacks >= int(item["max_stacks"]):
			continue
		if exclude_ids.has(uid):
			continue
		pool.append(item)

	# Include other unlocked evolutions in weighted pool too
	for evo_idx: int in range(1, evo_candidates.size()):
		pool.append(evo_candidates[evo_idx])

	# If excluding previous roll leaves fewer than needed, relax exclusions
	var needed: int = count - chosen.size()
	if pool.size() < needed:
		pool.clear()
		for item: Dictionary in UPGRADES:
			var uid: String = str(item["id"])
			var current_stacks: int = int(acquired.get(uid, 0))
			if current_stacks >= int(item["max_stacks"]):
				continue
			pool.append(item)

	# Final fallback if everything is somehow maxed
	if pool.size() < needed:
		for item: Dictionary in UPGRADES:
			if not pool.has(item):
				pool.append(item)

	var available: Array[Dictionary] = pool.duplicate()
	var picks: int = mini(needed, available.size())

	for _i: int in range(picks):
		var total_weight: float = 0.0
		for entry: Dictionary in available:
			total_weight += float(entry["weight"])

		var roll: float = randf() * total_weight
		var acc: float = 0.0
		var selected_idx: int = available.size() - 1
		for idx: int in range(available.size()):
			acc += float(available[idx]["weight"])
			if roll <= acc:
				selected_idx = idx
				break

		chosen.append(available[selected_idx])
		available.remove_at(selected_idx)

	return chosen


static func roll_starter_card(acquired: Dictionary) -> Dictionary:
	var pool: Array[Dictionary] = []
	for item: Dictionary in UPGRADES:
		var rarity: int = int(item["rarity"])
		if rarity != Rarity.COMMON and rarity != Rarity.RARE:
			continue
		var uid: String = str(item["id"])
		if int(acquired.get(uid, 0)) >= int(item["max_stacks"]):
			continue
		pool.append(item)
	if pool.is_empty():
		return {}
	pool.shuffle()
	return pool[0]
