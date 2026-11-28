class_name WeeklyMutatorDatabase
extends RefCounted

# Offline deterministic Weekly Challenge & Mutator catalog.
# Rotates automatically every 7 days using local system time (no server required).

const DEFAULT_WEEKLY_ATTEMPTS: int = 3

const MUTATORS: Array[Dictionary] = [
	{
		"id": "turbo_orbit",
		"enemy_speed_mult": 1.65,
		"crystal_mult": 2.0,
		"damage_mult": 1.0,
		"hp_mult": 1.0,
		"crit_bonus": 0.0,
		"boss_interval": 5,
		"target_wave": 6,
		"reward": 220,
		"accent": Color("#00F0FF"),
	},
	{
		"id": "boss_rush",
		"enemy_speed_mult": 1.12,
		"crystal_mult": 1.5,
		"damage_mult": 1.18,
		"hp_mult": 1.0,
		"crit_bonus": 0.0,
		"boss_interval": 2,
		"target_wave": 6,
		"reward": 260,
		"accent": Color("#FF2E88"),
	},
	{
		"id": "glass_cannon",
		"enemy_speed_mult": 1.18,
		"crystal_mult": 1.75,
		"damage_mult": 1.65,
		"hp_mult": 0.50,
		"crit_bonus": 0.10,
		"boss_interval": 5,
		"target_wave": 7,
		"reward": 240,
		"accent": Color("#FFD166"),
	},
	{
		"id": "hyper_crit",
		"enemy_speed_mult": 1.32,
		"crystal_mult": 1.5,
		"damage_mult": 1.0,
		"hp_mult": 1.0,
		"crit_bonus": 0.55,
		"boss_interval": 5,
		"target_wave": 7,
		"reward": 250,
		"accent": Color("#B95CFF"),
	},
]


static func get_current_week_key() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	var dt: Dictionary = {
		"year": int(d.get("year", 2026)),
		"month": int(d.get("month", 1)),
		"day": int(d.get("day", 1)),
		"hour": 12,
		"minute": 0,
		"second": 0,
	}
	var unix_days: int = int(Time.get_unix_time_from_datetime_dict(dt) / 86400)
	# Align weeks cleanly to Monday (1970-01-01 was Thursday -> +3 days offset)
	var week_index: int = int((unix_days + 3) / 7)
	return "W%d" % week_index


static func get_mutator_for_week(week_key: String = "") -> Dictionary:
	var key: String = week_key if not week_key.is_empty() else get_current_week_key()
	var idx: int = int(abs(hash("orbit_core_weekly_" + key))) % MUTATORS.size()
	return MUTATORS[idx] as Dictionary


static func get_mutator_title(mutator_id: String) -> String:
	return Localization.t("weekly_%s_title" % mutator_id)


static func get_mutator_desc(mutator_id: String) -> String:
	return Localization.t("weekly_%s_desc" % mutator_id)
