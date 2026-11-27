class_name DailyMissionDatabase
extends RefCounted

# Daily-resetting 3-mission catalog + daily completion streak bonus calculator.
# Purely local offline date hashing (YYYY-MM-DD); no server required.

const SLOT_POOLS: Array = [
	# Slot 0: Combat & Precision
	[
		{
			"id": "combat_kills_120",
			"title": "DESTROY 120 ENEMIES",
			"type": "kills",
			"target": 120,
			"reward": 65,
			"icon": "damage",
			"accent": Color("#FF2E88"),
		},
		{
			"id": "combat_kills_180",
			"title": "DESTROY 180 ENEMIES",
			"type": "kills",
			"target": 180,
			"reward": 85,
			"icon": "damage",
			"accent": Color("#FF2E88"),
		},
		{
			"id": "combat_streak_25",
			"title": "REACH 25 NO-HIT STREAK",
			"type": "streak",
			"target": 25,
			"reward": 80,
			"icon": "star",
			"accent": Color("#FF2E88"),
		},
	],
	# Slot 1: Wave & Boss Progression
	[
		{
			"id": "prog_wave_6",
			"title": "REACH WAVE 6",
			"type": "wave",
			"target": 6,
			"reward": 70,
			"icon": "wave",
			"accent": Color("#00F0FF"),
		},
		{
			"id": "prog_wave_8",
			"title": "REACH WAVE 8",
			"type": "wave",
			"target": 8,
			"reward": 95,
			"icon": "wave",
			"accent": Color("#00F0FF"),
		},
		{
			"id": "prog_boss_1",
			"title": "DEFEAT 1 BOSS",
			"type": "boss_kills",
			"target": 1,
			"reward": 90,
			"icon": "skull",
			"accent": Color("#00F0FF"),
		},
	],
	# Slot 2: Active Abilities & Economy
	[
		{
			"id": "act_overdrive_2",
			"title": "USE OVERDRIVE 2 TIMES",
			"type": "overdrive",
			"target": 2,
			"reward": 75,
			"icon": "bolt",
			"accent": Color("#FFD166"),
		},
		{
			"id": "act_crystals_120",
			"title": "COLLECT 120 CRYSTALS",
			"type": "crystals",
			"target": 120,
			"reward": 70,
			"icon": "crystal",
			"accent": Color("#FFD166"),
		},
		{
			"id": "act_comet_1",
			"title": "DESTROY 1 SUPPLY COMET",
			"type": "comets",
			"target": 1,
			"reward": 85,
			"icon": "chest",
			"accent": Color("#FFD166"),
		},
	],
]


static func get_today_date_string() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]


static func get_previous_date_string(date_str: String) -> String:
	var parts: PackedStringArray = date_str.split("-")
	if parts.size() != 3:
		return ""
	var dt: Dictionary = {
		"year": int(parts[0]),
		"month": int(parts[1]),
		"day": int(parts[2]),
		"hour": 12,
		"minute": 0,
		"second": 0,
	}
	var unix_ts: int = Time.get_unix_time_from_datetime_dict(dt) - 86400
	var prev: Dictionary = Time.get_date_dict_from_unix_time(unix_ts)
	return "%04d-%02d-%02d" % [int(prev.get("year", 2026)), int(prev.get("month", 1)), int(prev.get("day", 1))]


static func generate_missions_for_date(date_str: String) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(abs(hash("orbit_core_daily_" + date_str)))

	var result: Array[Dictionary] = []
	for slot_var: Variant in SLOT_POOLS:
		var pool: Array = slot_var as Array
		var idx: int = rng.randi_range(0, pool.size() - 1)
		var tmpl: Dictionary = pool[idx] as Dictionary
		result.append({
			"id": str(tmpl["id"]),
			"title": str(tmpl["title"]),
			"type": str(tmpl["type"]),
			"target": int(tmpl["target"]),
			"progress": 0,
			"reward": int(tmpl["reward"]),
			"claimed": false,
		})
	return result


static func get_template_by_id(mission_id: String) -> Dictionary:
	for slot_var: Variant in SLOT_POOLS:
		var pool: Array = slot_var as Array
		for entry_var: Variant in pool:
			var entry: Dictionary = entry_var as Dictionary
			if str(entry["id"]) == mission_id:
				return entry
	return {
		"id": mission_id,
		"title": "DAILY TARGET",
		"type": "kills",
		"target": 100,
		"reward": 70,
		"icon": "star",
		"accent": Color("#00F0FF"),
	}


static func get_streak_bonus_reward(streak_day: int) -> int:
	var clamped_day: int = clampi(maxi(1, streak_day), 1, 7)
	return 80 + (clamped_day - 1) * 25


static func get_mission_title(mission_id: String, fallback: String = "") -> String:
	var key: String = "mission_%s" % mission_id
	var localized: String = Localization.t(key)
	if localized != key:
		return localized
	if not fallback.is_empty():
		return fallback
	return Localization.t("mission_fallback")
