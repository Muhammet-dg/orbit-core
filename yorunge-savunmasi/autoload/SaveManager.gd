extends Node

signal crystals_changed(new_total: int)
signal meta_upgraded(upgrade_id: String, new_level: int)
signal settings_changed()

const SAVE_PATH: String = "user://save_data.json"

const META_CONFIG: Dictionary = {
	"damage": {
		"title": "DAMAGE",
		"short_stat": "+12% DMG",
		"max_level": 10,
		"base_cost": 25,
		"cost_scale": 1.62,
		"bonus_per_level": 0.12,
	},
	"fire_rate": {
		"title": "FIRE RATE",
		"short_stat": "+8% SPD",
		"max_level": 10,
		"base_cost": 30,
		"cost_scale": 1.65,
		"bonus_per_level": 0.08,
	},
	"max_hp": {
		"title": "MAX HP",
		"short_stat": "+20 HP",
		"max_level": 10,
		"base_cost": 25,
		"cost_scale": 1.60,
		"bonus_per_level": 20.0,
	},
	"crystal_gain": {
		"title": "CRYSTALS",
		"short_stat": "+15% GAIN",
		"max_level": 10,
		"base_cost": 35,
		"cost_scale": 1.70,
		"bonus_per_level": 0.15,
	},
}

var crystals: int = 0
var best_wave: int = 0
var best_score: int = 0
var total_runs: int = 0
var sound_enabled: bool = true
var ads_removed: bool = false
var meta_upgrades: Dictionary = {
	"damage": 0,
	"fire_rate": 0,
	"max_hp": 0,
	"crystal_gain": 0,
}


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_data()
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return

	var data: Dictionary = parsed as Dictionary
	crystals = maxi(0, int(data.get("crystals", 0)))
	best_wave = maxi(0, int(data.get("best_wave", 0)))
	best_score = maxi(0, int(data.get("best_score", 0)))
	total_runs = maxi(0, int(data.get("total_runs", 0)))
	sound_enabled = bool(data.get("sound_enabled", true))
	ads_removed = bool(data.get("ads_removed", false))

	var saved_meta: Variant = data.get("meta_upgrades", {})
	if saved_meta is Dictionary:
		var saved_meta_dict: Dictionary = saved_meta as Dictionary
		for key_var: Variant in META_CONFIG.keys():
			var key: String = str(key_var)
			var max_lv: int = int((META_CONFIG[key] as Dictionary)["max_level"])
			meta_upgrades[key] = clampi(int(saved_meta_dict.get(key, 0)), 0, max_lv)


func save_data() -> void:
	var payload: Dictionary = {
		"crystals": crystals,
		"best_wave": best_wave,
		"best_score": best_score,
		"total_runs": total_runs,
		"sound_enabled": sound_enabled,
		"ads_removed": ads_removed,
		"meta_upgrades": meta_upgrades,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func add_crystals(amount: int) -> void:
	if amount <= 0:
		return
	crystals += amount
	save_data()
	crystals_changed.emit(crystals)


func record_run_result(wave_reached: int, run_score: int) -> bool:
	total_runs += 1
	var is_new_best_wave: bool = wave_reached > best_wave
	if is_new_best_wave:
		best_wave = wave_reached
	if run_score > best_score:
		best_score = run_score
	save_data()
	return is_new_best_wave


func get_meta_level(upgrade_id: String) -> int:
	return int(meta_upgrades.get(upgrade_id, 0))


func get_meta_max_level(upgrade_id: String) -> int:
	if not META_CONFIG.has(upgrade_id):
		return 0
	return int((META_CONFIG[upgrade_id] as Dictionary)["max_level"])


func get_meta_cost(upgrade_id: String) -> int:
	if not META_CONFIG.has(upgrade_id):
		return 0
	var cfg: Dictionary = META_CONFIG[upgrade_id] as Dictionary
	var level: int = get_meta_level(upgrade_id)
	var base_cost: float = float(cfg["base_cost"])
	var scale: float = float(cfg["cost_scale"])
	return int(round(base_cost * pow(scale, float(level))))


func is_meta_maxed(upgrade_id: String) -> bool:
	return get_meta_level(upgrade_id) >= get_meta_max_level(upgrade_id)


func can_afford_meta(upgrade_id: String) -> bool:
	if is_meta_maxed(upgrade_id):
		return false
	return crystals >= get_meta_cost(upgrade_id)


func buy_meta_upgrade(upgrade_id: String) -> bool:
	if not can_afford_meta(upgrade_id):
		return false
	var cost: int = get_meta_cost(upgrade_id)
	crystals -= cost
	var new_level: int = get_meta_level(upgrade_id) + 1
	meta_upgrades[upgrade_id] = new_level
	save_data()
	crystals_changed.emit(crystals)
	meta_upgraded.emit(upgrade_id, new_level)
	return true


func get_meta_damage_multiplier() -> float:
	var lv: int = get_meta_level("damage")
	return 1.0 + float(lv) * float((META_CONFIG["damage"] as Dictionary)["bonus_per_level"])


func get_meta_fire_rate_multiplier() -> float:
	var lv: int = get_meta_level("fire_rate")
	return 1.0 + float(lv) * float((META_CONFIG["fire_rate"] as Dictionary)["bonus_per_level"])


func get_meta_max_hp_bonus() -> float:
	var lv: int = get_meta_level("max_hp")
	return float(lv) * float((META_CONFIG["max_hp"] as Dictionary)["bonus_per_level"])


func get_meta_crystal_multiplier() -> float:
	var lv: int = get_meta_level("crystal_gain")
	return 1.0 + float(lv) * float((META_CONFIG["crystal_gain"] as Dictionary)["bonus_per_level"])


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	save_data()
	settings_changed.emit()


func set_ads_removed(removed: bool) -> void:
	if ads_removed == removed:
		return
	ads_removed = removed
	save_data()
	settings_changed.emit()
