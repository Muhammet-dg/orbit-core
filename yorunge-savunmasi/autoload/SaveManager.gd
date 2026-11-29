extends Node

signal crystals_changed(new_total: int)
signal meta_upgraded(upgrade_id: String, new_level: int)
signal settings_changed()
signal missions_updated()
signal skin_changed(skin_id: String)
signal mastery_updated(skin_id: String)
signal weekly_updated()
signal codex_updated()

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
var music_enabled: bool = true
var haptics_enabled: bool = true
var ads_removed: bool = false
var language: String = Localization.LANG_EN
var meta_upgrades: Dictionary = {
	"damage": 0,
	"fire_rate": 0,
	"max_hp": 0,
	"crystal_gain": 0,
}

# Core Skins & Class Mastery Milestones
var unlocked_skins: Array[String] = [CoreSkinDatabase.DEFAULT_SKIN_ID]
var equipped_skin: String = CoreSkinDatabase.DEFAULT_SKIN_ID
var skin_mastery_kills: Dictionary = {}
var skin_mastery_claimed: Dictionary = {}

# Daily Missions & Streak Rewards
var daily_date: String = ""
var daily_missions: Array[Dictionary] = []
var daily_streak: int = 0
var daily_last_complete_date: String = ""
var daily_streak_bonus_claimed: bool = false

# Weekly Mutator Challenge
var weekly_key: String = ""
var weekly_attempts_left: int = WeeklyMutatorDatabase.DEFAULT_WEEKLY_ATTEMPTS
var weekly_best_wave: int = 0
var weekly_reward_claimed: bool = false

# Codex Discoveries & Career Stats
var codex_discovered: Array[String] = []
var codex_claimed: Array[String] = []
var career_kills: int = 0
var career_boss_kills: int = 0
var career_best_streak: int = 0
var career_crystals_earned: int = 0


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		ensure_daily_missions_current()
		ensure_weekly_challenge_current()
		save_data()
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		ensure_daily_missions_current()
		ensure_weekly_challenge_current()
		return

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		ensure_daily_missions_current()
		ensure_weekly_challenge_current()
		return

	var data: Dictionary = parsed as Dictionary
	crystals = maxi(0, int(data.get("crystals", 0)))
	best_wave = maxi(0, int(data.get("best_wave", 0)))
	best_score = maxi(0, int(data.get("best_score", 0)))
	total_runs = maxi(0, int(data.get("total_runs", 0)))
	sound_enabled = bool(data.get("sound_enabled", true))
	music_enabled = bool(data.get("music_enabled", true))
	haptics_enabled = bool(data.get("haptics_enabled", true))
	ads_removed = bool(data.get("ads_removed", false))
	var saved_lang: String = str(data.get("language", Localization.LANG_EN))
	language = saved_lang if Localization.is_supported(saved_lang) else Localization.LANG_EN
	Localization.set_language(language)

	var saved_meta: Variant = data.get("meta_upgrades", {})
	if saved_meta is Dictionary:
		var saved_meta_dict: Dictionary = saved_meta as Dictionary
		for key_var: Variant in META_CONFIG.keys():
			var key: String = str(key_var)
			var max_lv: int = int((META_CONFIG[key] as Dictionary)["max_level"])
			meta_upgrades[key] = clampi(int(saved_meta_dict.get(key, 0)), 0, max_lv)

	# Core Skins (backward compatible)
	unlocked_skins = [CoreSkinDatabase.DEFAULT_SKIN_ID]
	var saved_skins: Variant = data.get("unlocked_skins", [])
	if saved_skins is Array:
		for s_var: Variant in (saved_skins as Array):
			var sid: String = str(s_var)
			if CoreSkinDatabase.has_skin(sid) and not unlocked_skins.has(sid):
				unlocked_skins.append(sid)
	var saved_equipped: String = str(data.get("equipped_skin", CoreSkinDatabase.DEFAULT_SKIN_ID))
	equipped_skin = saved_equipped if unlocked_skins.has(saved_equipped) else CoreSkinDatabase.DEFAULT_SKIN_ID

	# Class Mastery Milestones (backward compatible)
	skin_mastery_kills.clear()
	skin_mastery_claimed.clear()
	var saved_mk: Variant = data.get("skin_mastery_kills", {})
	if saved_mk is Dictionary:
		for k_var: Variant in (saved_mk as Dictionary).keys():
			var sid: String = str(k_var)
			if CoreSkinDatabase.has_skin(sid):
				skin_mastery_kills[sid] = maxi(0, int((saved_mk as Dictionary)[k_var]))
	var saved_mc: Variant = data.get("skin_mastery_claimed", {})
	if saved_mc is Dictionary:
		for k_var: Variant in (saved_mc as Dictionary).keys():
			var sid: String = str(k_var)
			if CoreSkinDatabase.has_skin(sid):
				skin_mastery_claimed[sid] = clampi(int((saved_mc as Dictionary)[k_var]), 0, CoreSkinDatabase.MASTERY_MILESTONES.size())

	# Weekly Mutator Challenge (backward compatible)
	weekly_key = str(data.get("weekly_key", ""))
	weekly_attempts_left = clampi(int(data.get("weekly_attempts_left", WeeklyMutatorDatabase.DEFAULT_WEEKLY_ATTEMPTS)), 0, 10)
	weekly_best_wave = maxi(0, int(data.get("weekly_best_wave", 0)))
	weekly_reward_claimed = bool(data.get("weekly_reward_claimed", false))

	# Codex Discoveries & Career Stats (backward compatible)
	codex_discovered.clear()
	var saved_disc: Variant = data.get("codex_discovered", [])
	if saved_disc is Array:
		for cid_var: Variant in (saved_disc as Array):
			var cid: String = str(cid_var)
			if CodexDatabase.has_entry(cid) and not codex_discovered.has(cid):
				codex_discovered.append(cid)
	codex_claimed.clear()
	var saved_clm: Variant = data.get("codex_claimed", [])
	if saved_clm is Array:
		for cid_var: Variant in (saved_clm as Array):
			var cid: String = str(cid_var)
			if CodexDatabase.has_entry(cid) and not codex_claimed.has(cid):
				codex_claimed.append(cid)
	career_kills = maxi(0, int(data.get("career_kills", 0)))
	career_boss_kills = maxi(0, int(data.get("career_boss_kills", 0)))
	career_best_streak = maxi(0, int(data.get("career_best_streak", 0)))
	career_crystals_earned = maxi(0, int(data.get("career_crystals_earned", 0)))

	# Daily Missions (backward compatible)
	daily_date = str(data.get("daily_date", ""))
	daily_streak = maxi(0, int(data.get("daily_streak", 0)))
	daily_last_complete_date = str(data.get("daily_last_complete_date", ""))
	daily_streak_bonus_claimed = bool(data.get("daily_streak_bonus_claimed", false))
	daily_missions.clear()
	var saved_missions: Variant = data.get("daily_missions", [])
	if saved_missions is Array:
		for m_var: Variant in (saved_missions as Array):
			if m_var is Dictionary:
				var md: Dictionary = m_var as Dictionary
				var mid: String = str(md.get("id", ""))
				var tmpl: Dictionary = DailyMissionDatabase.get_template_by_id(mid)
				var target_val: int = maxi(1, int(md.get("target", tmpl["target"])))
				daily_missions.append({
					"id": mid,
					"title": str(md.get("title", tmpl["title"])),
					"type": str(md.get("type", tmpl["type"])),
					"target": target_val,
					"progress": clampi(int(md.get("progress", 0)), 0, target_val),
					"reward": maxi(10, int(md.get("reward", tmpl["reward"]))),
					"claimed": bool(md.get("claimed", false)),
				})

	ensure_daily_missions_current()
	ensure_weekly_challenge_current()


func save_data() -> void:
	var payload: Dictionary = {
		"crystals": crystals,
		"best_wave": best_wave,
		"best_score": best_score,
		"total_runs": total_runs,
		"sound_enabled": sound_enabled,
		"music_enabled": music_enabled,
		"haptics_enabled": haptics_enabled,
		"ads_removed": ads_removed,
		"language": language,
		"meta_upgrades": meta_upgrades,
		"unlocked_skins": unlocked_skins,
		"equipped_skin": equipped_skin,
		"skin_mastery_kills": skin_mastery_kills,
		"skin_mastery_claimed": skin_mastery_claimed,
		"daily_date": daily_date,
		"daily_missions": daily_missions,
		"daily_streak": daily_streak,
		"daily_last_complete_date": daily_last_complete_date,
		"daily_streak_bonus_claimed": daily_streak_bonus_claimed,
		"weekly_key": weekly_key,
		"weekly_attempts_left": weekly_attempts_left,
		"weekly_best_wave": weekly_best_wave,
		"weekly_reward_claimed": weekly_reward_claimed,
		"codex_discovered": codex_discovered,
		"codex_claimed": codex_claimed,
		"career_kills": career_kills,
		"career_boss_kills": career_boss_kills,
		"career_best_streak": career_best_streak,
		"career_crystals_earned": career_crystals_earned,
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


func get_meta_ship_tier() -> int:
	var total_lv: int = 0
	for key_var: Variant in META_CONFIG.keys():
		total_lv += get_meta_level(str(key_var))
	if total_lv >= 28:
		return 5
	if total_lv >= 18:
		return 4
	if total_lv >= 10:
		return 3
	if total_lv >= 4:
		return 2
	return 1


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	save_data()
	settings_changed.emit()


func set_music_enabled(enabled: bool) -> void:
	if music_enabled == enabled:
		return
	music_enabled = enabled
	save_data()
	settings_changed.emit()


func set_haptics_enabled(enabled: bool) -> void:
	if haptics_enabled == enabled:
		return
	haptics_enabled = enabled
	save_data()
	settings_changed.emit()


func set_ads_removed(removed: bool) -> void:
	if ads_removed == removed:
		return
	ads_removed = removed
	save_data()
	settings_changed.emit()


func set_language(lang: String) -> void:
	var target: String = lang if Localization.is_supported(lang) else Localization.LANG_EN
	if language == target and Localization.get_language() == target:
		return
	language = target
	Localization.set_language(target)
	save_data()
	settings_changed.emit()


# ---------------------------------------------------------------------------
# DAILY MISSIONS & STREAK REWARDS
# ---------------------------------------------------------------------------

func ensure_daily_missions_current(override_date: String = "") -> void:
	var today: String = override_date if not override_date.is_empty() else DailyMissionDatabase.get_today_date_string()
	if daily_date == today and daily_missions.size() == 3:
		return
	var prev_day: String = DailyMissionDatabase.get_previous_date_string(today)
	if not daily_last_complete_date.is_empty() and daily_last_complete_date != today and daily_last_complete_date != prev_day:
		daily_streak = 0
	daily_date = today
	daily_missions = DailyMissionDatabase.generate_missions_for_date(today)
	daily_streak_bonus_claimed = false
	save_data()
	missions_updated.emit()


func is_mission_completed(mission: Dictionary) -> bool:
	return int(mission.get("progress", 0)) >= int(mission.get("target", 1))


func record_mission_progress(event_type: String, amount: int, use_max: bool = false) -> void:
	if amount <= 0:
		return
	ensure_daily_missions_current()
	var newly_completed: bool = false
	for m: Dictionary in daily_missions:
		if bool(m.get("claimed", false)):
			continue
		if str(m.get("type", "")) != event_type:
			continue
		var target_val: int = int(m.get("target", 1))
		var prev_val: int = int(m.get("progress", 0))
		if prev_val >= target_val:
			continue
		var next_val: int = maxi(prev_val, amount) if use_max else (prev_val + amount)
		next_val = mini(target_val, next_val)
		if next_val != prev_val:
			m["progress"] = next_val
			if next_val >= target_val:
				newly_completed = true
	if newly_completed:
		save_data()
		missions_updated.emit()


func are_all_daily_missions_claimed() -> bool:
	if daily_missions.is_empty():
		return false
	for m: Dictionary in daily_missions:
		if not bool(m.get("claimed", false)):
			return false
	return true


func can_claim_daily_streak_bonus() -> bool:
	return are_all_daily_missions_claimed() and not daily_streak_bonus_claimed


func get_daily_streak_bonus_reward() -> int:
	var preview_day: int = daily_streak if daily_last_complete_date == daily_date else (daily_streak + 1)
	return DailyMissionDatabase.get_streak_bonus_reward(maxi(1, preview_day))


func get_claimable_mission_count() -> int:
	ensure_daily_missions_current()
	ensure_weekly_challenge_current()
	var count: int = 0
	for m: Dictionary in daily_missions:
		if is_mission_completed(m) and not bool(m.get("claimed", false)):
			count += 1
	if can_claim_daily_streak_bonus():
		count += 1
	if can_claim_weekly_reward():
		count += 1
	count += get_claimable_codex_count()
	return count


func claim_mission(mission_id: String, doubled: bool = false) -> int:
	ensure_daily_missions_current()
	for m: Dictionary in daily_missions:
		if str(m.get("id", "")) != mission_id:
			continue
		if bool(m.get("claimed", false)) or not is_mission_completed(m):
			return 0
		m["claimed"] = true
		var base_reward: int = int(m.get("reward", 50))
		var granted: int = base_reward * 2 if doubled else base_reward
		crystals += granted

		# Advance daily completion streak when all 3 daily missions are claimed
		if are_all_daily_missions_claimed() and daily_last_complete_date != daily_date:
			var prev_day: String = DailyMissionDatabase.get_previous_date_string(daily_date)
			if daily_last_complete_date == prev_day:
				daily_streak += 1
			else:
				daily_streak = 1
			daily_last_complete_date = daily_date

		save_data()
		crystals_changed.emit(crystals)
		missions_updated.emit()
		return granted
	return 0


func claim_daily_streak_bonus() -> int:
	ensure_daily_missions_current()
	if not can_claim_daily_streak_bonus():
		return 0
	daily_streak_bonus_claimed = true
	var reward: int = DailyMissionDatabase.get_streak_bonus_reward(maxi(1, daily_streak))
	crystals += reward
	save_data()
	crystals_changed.emit(crystals)
	missions_updated.emit()
	return reward


# ---------------------------------------------------------------------------
# CORE SKINS (COSMETIC NEON THEMES)
# ---------------------------------------------------------------------------

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)


func can_afford_skin(skin_id: String) -> bool:
	if not CoreSkinDatabase.has_skin(skin_id) or is_skin_unlocked(skin_id):
		return false
	return crystals >= CoreSkinDatabase.get_skin_cost(skin_id)


func unlock_skin(skin_id: String) -> bool:
	if not can_afford_skin(skin_id):
		return false
	var cost: int = CoreSkinDatabase.get_skin_cost(skin_id)
	crystals -= cost
	unlocked_skins.append(skin_id)
	equipped_skin = skin_id
	save_data()
	crystals_changed.emit(crystals)
	skin_changed.emit(equipped_skin)
	return true


func equip_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	if equipped_skin == skin_id:
		return true
	equipped_skin = skin_id
	save_data()
	skin_changed.emit(equipped_skin)
	return true


# ---------------------------------------------------------------------------
# CLASS MASTERY MILESTONES
# ---------------------------------------------------------------------------

func get_skin_mastery_kills(skin_id: String) -> int:
	return int(skin_mastery_kills.get(skin_id, 0))


func get_skin_mastery_claimed_tier(skin_id: String) -> int:
	return int(skin_mastery_claimed.get(skin_id, 0))


func is_skin_mastered(skin_id: String) -> bool:
	return get_skin_mastery_claimed_tier(skin_id) >= CoreSkinDatabase.MASTERY_MILESTONES.size()


func record_skin_kill(skin_id: String, amount: int = 1) -> void:
	if amount <= 0 or not CoreSkinDatabase.has_skin(skin_id):
		return
	var prev_kills: int = get_skin_mastery_kills(skin_id)
	var next_kills: int = prev_kills + amount
	skin_mastery_kills[skin_id] = next_kills

	var claimed_tier: int = get_skin_mastery_claimed_tier(skin_id)
	if claimed_tier < CoreSkinDatabase.MASTERY_MILESTONES.size():
		var next_req: int = int((CoreSkinDatabase.MASTERY_MILESTONES[claimed_tier] as Dictionary)["kills"])
		if prev_kills < next_req and next_kills >= next_req:
			save_data()
			mastery_updated.emit(skin_id)


func can_claim_skin_mastery(skin_id: String) -> bool:
	var claimed_tier: int = get_skin_mastery_claimed_tier(skin_id)
	if claimed_tier >= CoreSkinDatabase.MASTERY_MILESTONES.size():
		return false
	var req_kills: int = int((CoreSkinDatabase.MASTERY_MILESTONES[claimed_tier] as Dictionary)["kills"])
	return get_skin_mastery_kills(skin_id) >= req_kills


func get_next_skin_mastery_info(skin_id: String) -> Dictionary:
	var claimed_tier: int = get_skin_mastery_claimed_tier(skin_id)
	if claimed_tier >= CoreSkinDatabase.MASTERY_MILESTONES.size():
		return {"tier": CoreSkinDatabase.MASTERY_MILESTONES.size(), "kills": 800, "reward": 0, "maxed": true}
	var m: Dictionary = CoreSkinDatabase.MASTERY_MILESTONES[claimed_tier] as Dictionary
	return {
		"tier": int(m["tier"]),
		"kills": int(m["kills"]),
		"reward": int(m["reward"]),
		"maxed": false,
	}


func claim_skin_mastery(skin_id: String) -> int:
	if not can_claim_skin_mastery(skin_id):
		return 0
	var claimed_tier: int = get_skin_mastery_claimed_tier(skin_id)
	var reward: int = int((CoreSkinDatabase.MASTERY_MILESTONES[claimed_tier] as Dictionary)["reward"])
	skin_mastery_claimed[skin_id] = claimed_tier + 1
	crystals += reward
	save_data()
	crystals_changed.emit(crystals)
	mastery_updated.emit(skin_id)
	return reward


func get_claimable_mastery_count() -> int:
	var count: int = 0
	for sid: String in CoreSkinDatabase.SKIN_ORDER:
		if can_claim_skin_mastery(sid):
			count += 1
	return count


# ---------------------------------------------------------------------------
# WEEKLY MUTATOR CHALLENGE
# ---------------------------------------------------------------------------

func ensure_weekly_challenge_current(override_week: String = "") -> void:
	var cur_week: String = override_week if not override_week.is_empty() else WeeklyMutatorDatabase.get_current_week_key()
	if weekly_key == cur_week:
		return
	weekly_key = cur_week
	weekly_attempts_left = WeeklyMutatorDatabase.DEFAULT_WEEKLY_ATTEMPTS
	weekly_best_wave = 0
	weekly_reward_claimed = false
	save_data()
	weekly_updated.emit()


func get_current_weekly_mutator() -> Dictionary:
	ensure_weekly_challenge_current()
	return WeeklyMutatorDatabase.get_mutator_for_week(weekly_key)


func consume_weekly_attempt() -> bool:
	ensure_weekly_challenge_current()
	if weekly_attempts_left <= 0:
		return false
	weekly_attempts_left -= 1
	save_data()
	weekly_updated.emit()
	return true


func grant_extra_weekly_attempt() -> void:
	ensure_weekly_challenge_current()
	weekly_attempts_left = mini(10, weekly_attempts_left + 1)
	save_data()
	weekly_updated.emit()


func record_weekly_wave(wave_reached: int) -> void:
	ensure_weekly_challenge_current()
	if wave_reached > weekly_best_wave:
		weekly_best_wave = wave_reached
		save_data()
		weekly_updated.emit()
		missions_updated.emit()


func can_claim_weekly_reward() -> bool:
	ensure_weekly_challenge_current()
	if weekly_reward_claimed:
		return false
	var mut: Dictionary = get_current_weekly_mutator()
	return weekly_best_wave >= int(mut["target_wave"])


func claim_weekly_reward() -> int:
	if not can_claim_weekly_reward():
		return 0
	var mut: Dictionary = get_current_weekly_mutator()
	var reward: int = int(mut["reward"])
	weekly_reward_claimed = true
	crystals += reward
	save_data()
	crystals_changed.emit(crystals)
	weekly_updated.emit()
	missions_updated.emit()
	return reward


# ---------------------------------------------------------------------------
# CODEX DISCOVERIES & CAREER STATS
# ---------------------------------------------------------------------------

func is_codex_discovered(entry_id: String) -> bool:
	return codex_discovered.has(entry_id)


func is_codex_claimed(entry_id: String) -> bool:
	return codex_claimed.has(entry_id)


func can_claim_codex(entry_id: String) -> bool:
	return is_codex_discovered(entry_id) and not is_codex_claimed(entry_id)


func discover_codex_entry(entry_id: String) -> bool:
	if entry_id.is_empty() or not CodexDatabase.has_entry(entry_id):
		return false
	if codex_discovered.has(entry_id):
		return false
	codex_discovered.append(entry_id)
	save_data()
	codex_updated.emit()
	missions_updated.emit()
	return true


func claim_codex_reward(entry_id: String) -> int:
	if not can_claim_codex(entry_id):
		return 0
	var reward: int = CodexDatabase.get_entry_reward(entry_id)
	codex_claimed.append(entry_id)
	crystals += reward
	save_data()
	crystals_changed.emit(crystals)
	codex_updated.emit()
	missions_updated.emit()
	return reward


func get_claimable_codex_count() -> int:
	var count: int = 0
	for cid: String in codex_discovered:
		if not codex_claimed.has(cid):
			count += 1
	return count


func record_career_kill(current_streak: int) -> void:
	career_kills += 1
	if current_streak > career_best_streak:
		career_best_streak = current_streak


func record_career_boss_kill() -> void:
	career_boss_kills += 1


func record_career_crystals(amount: int) -> void:
	if amount > 0:
		career_crystals_earned += amount
