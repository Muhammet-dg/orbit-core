extends Node

enum GameState {
	MENU,
	PLAYING,
	UPGRADE_SELECT,
	REVIVE_PROMPT,
	PAUSED,
	GAME_OVER,
}

enum OrbitalAnomaly {
	NONE,
	METEOR_SHOWER,
	SOLAR_STORM,
	EMP_FIELD,
}

signal state_changed(new_state: GameState)
signal stats_updated()
signal hp_changed(current: float, maximum: float)
signal wave_changed(wave: int)
signal score_changed(new_score: int)
signal run_crystals_changed(new_amount: int)
signal upgrade_applied(upgrade_id: String)
signal revive_triggered()
signal core_destroyed()
signal screen_shake_requested(intensity: float, duration: float)
signal hitstop_requested(time_scale: float, duration: float)
signal core_damaged_fx()
signal overdrive_changed(charge_ratio: float, is_active: bool, time_ratio: float)
signal overdrive_activated()
signal overdrive_ended()
signal bonus_cache_changed(count: int)
signal streak_changed(streak_count: int, multiplier: float, tiered_up: bool, was_reset: bool)
signal ship_tier_changed(new_tier: int)
signal aegis_shield_changed(charges: int)
signal aegis_shield_broken()
signal anomaly_started(anomaly_type: int, duration: float)
signal anomaly_updated(anomaly_type: int, time_ratio: float)
signal anomaly_ended(anomaly_type: int)
signal supply_pod_boost_changed(active_2x_wave: bool)

const BASE_DAMAGE: float = 16.0
const BASE_FIRE_RATE: float = 3.2
const BASE_MAX_HP: float = 100.0
const BASE_MAGNET_RANGE: float = 250.0
const OVERDRIVE_MAX_CHARGE: float = 100.0
const OVERDRIVE_DURATION: float = 4.0
const STREAK_TIER_1_KILLS: int = 10
const STREAK_TIER_2_KILLS: int = 25
const STREAK_TIER_3_KILLS: int = 50

var state: GameState = GameState.MENU
var current_wave: int = 1
var score: int = 0
var run_crystals: int = 0
var base_run_crystals: int = 0
var enemies_killed: int = 0
var revive_used: bool = false
var crystals_doubled: bool = false
var reroll_used_this_wave: bool = false
var is_new_best_wave: bool = false
var runs_since_interstitial: int = 0

var damage_mult: float = 1.0
var fire_rate_mult: float = 1.0
var max_hp: float = BASE_MAX_HP
var current_hp: float = BASE_MAX_HP
var projectile_count: int = 1
var ricochet_count: int = 0
var pierce_count: int = 0
var orbital_drone_count: int = 0
var frost_nova_level: int = 0
var crit_chance: float = 0.05
var crit_multiplier: float = 1.75
var magnet_range: float = BASE_MAGNET_RANGE
var crystal_value_mult: float = 1.0
var invuln_timer: float = 0.0
var acquired_upgrades: Dictionary = {}

# Weapon Evolution flags
var has_prism_lance: bool = false
var has_cryo_satellites: bool = false
var has_storm_chain: bool = false

# Overdrive Beam state
var overdrive_charge: float = 0.0
var overdrive_active: bool = false
var overdrive_time_left: float = 0.0
var boss_overdrive_ad_used_wave: int = -1

# Supply Comet Bonus Cache state
var bonus_caches_earned: int = 0
var bonus_cache_opened: bool = false

# No-Hit Kill Streak Multiplier state
var no_hit_kill_streak: int = 0
var best_run_streak: int = 0
var score_multiplier: float = 1.0

# Visual Spacecraft Evolution Tier (1..5) & Active Class Core Passive state
var ship_tier: int = 1
var aegis_shield_charges: int = 0
var player_position: Vector2 = Vector2.ZERO

# Weekly Mutator & Starter Drop AD state
var is_weekly_run: bool = false
var active_mutator: Dictionary = {}
var _weekly_start_best_wave: int = 0
var starter_drop_used: bool = false
var starter_drop_time_left: float = 0.0

# In-run Orbital Anomaly Event state
var active_anomaly: int = OrbitalAnomaly.NONE
var anomaly_time_left: float = 0.0
var anomaly_duration: float = 9.0
var last_anomaly_type: int = OrbitalAnomaly.NONE

# Post-Boss Supply Pod state
var double_crystal_wave: int = -1


func _process(delta: float) -> void:
	if state != GameState.PLAYING:
		return
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if starter_drop_time_left > 0.0:
		starter_drop_time_left = maxf(0.0, starter_drop_time_left - delta)
	if active_anomaly != OrbitalAnomaly.NONE:
		anomaly_time_left = maxf(0.0, anomaly_time_left - delta)
		var a_ratio: float = clampf(anomaly_time_left / maxf(anomaly_duration, 0.1), 0.0, 1.0)
		anomaly_updated.emit(active_anomaly, a_ratio)
		if anomaly_time_left <= 0.0:
			var ended_type: int = active_anomaly
			active_anomaly = OrbitalAnomaly.NONE
			anomaly_time_left = 0.0
			anomaly_ended.emit(ended_type)
	if overdrive_active:
		overdrive_time_left = maxf(0.0, overdrive_time_left - delta)
		var t_ratio: float = clampf(overdrive_time_left / OVERDRIVE_DURATION, 0.0, 1.0)
		overdrive_changed.emit(0.0, true, t_ratio)
		if overdrive_time_left <= 0.0:
			overdrive_active = false
			overdrive_changed.emit(0.0, false, 0.0)
			overdrive_ended.emit()


func start_new_run(weekly_mode: bool = false) -> void:
	current_wave = 1
	score = 0
	run_crystals = 0
	base_run_crystals = 0
	enemies_killed = 0
	revive_used = false
	crystals_doubled = false
	reroll_used_this_wave = false
	is_new_best_wave = false
	invuln_timer = 0.0
	acquired_upgrades.clear()

	has_prism_lance = false
	has_cryo_satellites = false
	has_storm_chain = false

	overdrive_charge = 0.0
	overdrive_active = false
	overdrive_time_left = 0.0
	boss_overdrive_ad_used_wave = -1

	bonus_caches_earned = 0
	bonus_cache_opened = false

	no_hit_kill_streak = 0
	best_run_streak = 0
	score_multiplier = 1.0
	ship_tier = 1
	aegis_shield_charges = 1 if get_active_core_passive() == CoreSkinDatabase.CorePassive.AEGIS_SHIELD else 0

	is_weekly_run = weekly_mode
	active_mutator = SaveManager.get_current_weekly_mutator() if weekly_mode else {}
	_weekly_start_best_wave = SaveManager.weekly_best_wave if weekly_mode else 0
	starter_drop_used = false
	starter_drop_time_left = 10.0 if not weekly_mode else 0.0
	active_anomaly = OrbitalAnomaly.NONE
	anomaly_time_left = 0.0
	anomaly_duration = 9.0
	last_anomaly_type = OrbitalAnomaly.NONE
	double_crystal_wave = -1

	SaveManager.ensure_daily_missions_current()
	SaveManager.record_mission_progress("wave", current_wave, true)

	damage_mult = SaveManager.get_meta_damage_multiplier()
	fire_rate_mult = SaveManager.get_meta_fire_rate_multiplier()
	max_hp = BASE_MAX_HP + SaveManager.get_meta_max_hp_bonus()
	if is_weekly_run:
		damage_mult *= float(active_mutator.get("damage_mult", 1.0))
		max_hp = maxf(25.0, round(max_hp * float(active_mutator.get("hp_mult", 1.0))))
	current_hp = max_hp
	projectile_count = 1
	ricochet_count = 0
	pierce_count = 0
	orbital_drone_count = 0
	frost_nova_level = 0
	crit_chance = minf(0.85, 0.05 + (float(active_mutator.get("crit_bonus", 0.0)) if is_weekly_run else 0.0))
	crit_multiplier = 1.75
	magnet_range = BASE_MAGNET_RANGE
	crystal_value_mult = SaveManager.get_meta_crystal_multiplier() * (float(active_mutator.get("crystal_mult", 1.0)) if is_weekly_run else 1.0)

	set_state(GameState.PLAYING)
	wave_changed.emit(current_wave)
	score_changed.emit(score)
	run_crystals_changed.emit(run_crystals)
	hp_changed.emit(current_hp, max_hp)
	overdrive_changed.emit(0.0, false, 0.0)
	bonus_cache_changed.emit(0)
	streak_changed.emit(0, 1.0, false, false)
	ship_tier_changed.emit(ship_tier)
	aegis_shield_changed.emit(aegis_shield_charges)
	supply_pod_boost_changed.emit(false)
	stats_updated.emit()


func get_active_weapon_style() -> int:
	return CoreSkinDatabase.get_weapon_style(SaveManager.equipped_skin)


func get_active_core_passive() -> int:
	return CoreSkinDatabase.get_core_passive(SaveManager.equipped_skin)


func get_effective_magnet_range() -> float:
	if get_active_core_passive() == CoreSkinDatabase.CorePassive.GOLDEN_OVERCHARGE:
		return magnet_range * 1.35
	return magnet_range


func get_mutator_enemy_speed_mult() -> float:
	if is_weekly_run:
		return float(active_mutator.get("enemy_speed_mult", 1.0))
	return 1.0


func get_mutator_boss_interval() -> int:
	if is_weekly_run:
		return maxi(2, int(active_mutator.get("boss_interval", 5)))
	return 5


func is_boss_wave(wave: int) -> bool:
	var interval: int = get_mutator_boss_interval()
	return wave > 0 and (wave % interval) == 0


func can_use_starter_drop() -> bool:
	return state == GameState.PLAYING and not is_weekly_run and current_wave == 1 and not starter_drop_used and starter_drop_time_left > 0.0 and not overdrive_active and not is_overdrive_ready()


func claim_starter_drop() -> Dictionary:
	if starter_drop_used:
		return {}
	starter_drop_used = true
	starter_drop_time_left = 0.0
	var card: Dictionary = UpgradeDatabase.roll_starter_card(acquired_upgrades)
	if not card.is_empty():
		apply_upgrade(str(card["id"]))
	return card


func get_in_run_ship_tier() -> int:
	if has_prism_lance or has_cryo_satellites or has_storm_chain:
		return CoreSkinDatabase.MAX_SHIP_TIER
	var total_picks: int = 0
	for count_var: Variant in acquired_upgrades.values():
		total_picks += int(count_var)
	if total_picks >= 9:
		return 5
	if total_picks >= 6:
		return 4
	if total_picks >= 3:
		return 3
	if total_picks >= 1:
		return 2
	return 1


func get_active_ship_tier() -> int:
	if state == GameState.MENU:
		return SaveManager.get_meta_ship_tier()
	return ship_tier


func set_state(new_state: GameState) -> void:
	state = new_state
	match state:
		GameState.MENU, GameState.PLAYING:
			get_tree().paused = false
		GameState.UPGRADE_SELECT, GameState.REVIVE_PROMPT, GameState.PAUSED, GameState.GAME_OVER:
			get_tree().paused = true
	state_changed.emit(state)


func get_damage() -> float:
	return BASE_DAMAGE * damage_mult


func get_fire_rate() -> float:
	return BASE_FIRE_RATE * fire_rate_mult * get_anomaly_fire_rate_mult()


func start_anomaly(anomaly_type: int, duration: float = 9.0) -> void:
	if anomaly_type == OrbitalAnomaly.NONE:
		return
	active_anomaly = anomaly_type
	last_anomaly_type = anomaly_type
	anomaly_duration = maxf(4.0, duration)
	anomaly_time_left = anomaly_duration
	anomaly_started.emit(active_anomaly, anomaly_duration)
	anomaly_updated.emit(active_anomaly, 1.0)


func clear_anomaly() -> void:
	if active_anomaly == OrbitalAnomaly.NONE:
		return
	var ended_type: int = active_anomaly
	active_anomaly = OrbitalAnomaly.NONE
	anomaly_time_left = 0.0
	anomaly_ended.emit(ended_type)


func get_anomaly_fire_rate_mult() -> float:
	return 1.22 if active_anomaly == OrbitalAnomaly.SOLAR_STORM else 1.0


func get_anomaly_projectile_speed_mult() -> float:
	return 1.40 if active_anomaly == OrbitalAnomaly.SOLAR_STORM else 1.0


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func get_multiplier_for_streak(streak_count: int) -> float:
	if streak_count >= STREAK_TIER_3_KILLS:
		return 3.0
	if streak_count >= STREAK_TIER_2_KILLS:
		return 2.0
	if streak_count >= STREAK_TIER_1_KILLS:
		return 1.5
	return 1.0


func register_enemy_kill(base_score: int) -> int:
	enemies_killed += 1
	no_hit_kill_streak += 1
	best_run_streak = maxi(best_run_streak, no_hit_kill_streak)

	var new_mult: float = get_multiplier_for_streak(no_hit_kill_streak)
	var tiered_up: bool = new_mult > score_multiplier
	score_multiplier = new_mult

	var awarded: int = maxi(1, int(round(float(base_score) * score_multiplier)))
	add_score(awarded)

	SaveManager.record_mission_progress("kills", 1)
	SaveManager.record_mission_progress("streak", no_hit_kill_streak, true)
	SaveManager.record_skin_kill(SaveManager.equipped_skin, 1)
	SaveManager.record_career_kill(no_hit_kill_streak)

	if tiered_up:
		AudioManager.play_sfx("card_select", -5.0, 1.12, 1.24, 0)
	streak_changed.emit(no_hit_kill_streak, score_multiplier, tiered_up, false)
	return awarded


func add_run_crystals(raw_amount: int) -> int:
	var wave_boost_mult: float = 2.0 if is_double_crystal_wave_active() else 1.0
	var gained: int = maxi(1, int(round(float(raw_amount) * crystal_value_mult * wave_boost_mult)))
	run_crystals += gained
	SaveManager.record_mission_progress("crystals", gained)
	SaveManager.record_career_crystals(gained)
	if get_active_core_passive() == CoreSkinDatabase.CorePassive.GOLDEN_OVERCHARGE:
		add_overdrive_charge(1.8)
	run_crystals_changed.emit(run_crystals)
	return gained


func spend_run_crystals(cost: int) -> bool:
	if cost < 0 or run_crystals < cost:
		return false
	run_crystals -= cost
	run_crystals_changed.emit(run_crystals)
	return true


func is_double_crystal_wave_active() -> bool:
	return double_crystal_wave > 0 and double_crystal_wave == current_wave


func get_supply_pod_cost(boost_id: String, wave: int) -> int:
	var interval: float = float(maxi(2, get_mutator_boss_interval()))
	var boss_tier: int = maxi(1, int(ceil(float(maxi(1, wave)) / interval)))
	match boost_id:
		"shield_charge":
			return 18 + (boss_tier - 1) * 10
		"full_repair":
			return 22 + (boss_tier - 1) * 10
		"next_wave_2x":
			return 16 + (boss_tier - 1) * 8
		_:
			return 20


func apply_supply_pod_boost(boost_id: String, via_ad: bool = false) -> bool:
	if not via_ad:
		var cost: int = get_supply_pod_cost(boost_id, current_wave)
		if not spend_run_crystals(cost):
			return false

	match boost_id:
		"shield_charge":
			aegis_shield_charges = mini(3, aegis_shield_charges + 1)
			aegis_shield_changed.emit(aegis_shield_charges)
		"full_repair":
			if current_hp >= max_hp * 0.90:
				max_hp += 15.0
			current_hp = max_hp
			hp_changed.emit(current_hp, max_hp)
		"next_wave_2x":
			double_crystal_wave = current_wave + 1
			supply_pod_boost_changed.emit(is_double_crystal_wave_active())
		_:
			return false

	AudioManager.play_upgrade_buy()
	stats_updated.emit()
	return true


func add_overdrive_charge(amount: float) -> void:
	if overdrive_active or amount <= 0.0:
		return
	var was_ready: bool = overdrive_charge >= OVERDRIVE_MAX_CHARGE
	overdrive_charge = minf(OVERDRIVE_MAX_CHARGE, overdrive_charge + amount)
	var ratio: float = clampf(overdrive_charge / OVERDRIVE_MAX_CHARGE, 0.0, 1.0)
	overdrive_changed.emit(ratio, false, 0.0)
	if not was_ready and overdrive_charge >= OVERDRIVE_MAX_CHARGE:
		AudioManager.play_upgrade_buy()


func is_overdrive_ready() -> bool:
	return (not overdrive_active) and overdrive_charge >= OVERDRIVE_MAX_CHARGE


func activate_overdrive() -> bool:
	if state != GameState.PLAYING or not is_overdrive_ready():
		return false
	overdrive_charge = 0.0
	overdrive_active = true
	overdrive_time_left = OVERDRIVE_DURATION
	SaveManager.record_mission_progress("overdrive", 1)
	AudioManager.play_overdrive()
	request_shake(16.0, 0.32)
	overdrive_changed.emit(0.0, true, 1.0)
	overdrive_activated.emit()
	return true


func can_use_boss_overdrive_ad() -> bool:
	return is_boss_wave(current_wave) and boss_overdrive_ad_used_wave != current_wave and not overdrive_active and not is_overdrive_ready()


func grant_instant_boss_overdrive() -> void:
	boss_overdrive_ad_used_wave = current_wave
	overdrive_charge = OVERDRIVE_MAX_CHARGE
	activate_overdrive()


func record_supply_comet_destroyed() -> void:
	bonus_caches_earned += 1
	SaveManager.record_mission_progress("comets", 1)
	bonus_cache_changed.emit(bonus_caches_earned)


func get_bonus_cache_reward() -> int:
	if bonus_caches_earned <= 0:
		return 0
	var base_reward: float = float((28 + current_wave * 8) * bonus_caches_earned)
	return maxi(15, int(round(base_reward * crystal_value_mult)))


func open_bonus_cache() -> int:
	if bonus_cache_opened or bonus_caches_earned <= 0:
		return 0
	bonus_cache_opened = true
	var reward: int = get_bonus_cache_reward()
	run_crystals += reward
	SaveManager.add_crystals(reward)
	run_crystals_changed.emit(run_crystals)
	AudioManager.play_evolution()
	return reward


func damage_core(amount: float) -> void:
	if state != GameState.PLAYING or invuln_timer > 0.0 or current_hp <= 0.0:
		return
	if aegis_shield_charges > 0:
		aegis_shield_charges -= 1
		invuln_timer = 0.65
		aegis_shield_changed.emit(aegis_shield_charges)
		aegis_shield_broken.emit()
		AudioManager.play_frost_nova()
		AudioManager.vibrate(28, 0.65)
		request_shake(12.0, 0.22)
		return
	current_hp = maxf(0.0, current_hp - amount)
	if no_hit_kill_streak > 0 or score_multiplier > 1.0:
		var had_mult: bool = score_multiplier > 1.0
		no_hit_kill_streak = 0
		score_multiplier = 1.0
		streak_changed.emit(0, 1.0, false, had_mult)
	hp_changed.emit(current_hp, max_hp)
	core_damaged_fx.emit()
	AudioManager.play_core_hit()
	request_shake(24.0, 0.30)

	if current_hp <= 0.0:
		overdrive_active = false
		overdrive_time_left = 0.0
		overdrive_changed.emit(clampf(overdrive_charge / OVERDRIVE_MAX_CHARGE, 0.0, 1.0), false, 0.0)
		core_destroyed.emit()


func heal_core(amount: float) -> void:
	current_hp = minf(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)


func trigger_revive() -> void:
	revive_used = true
	current_hp = max_hp * 0.5
	invuln_timer = 1.8
	set_state(GameState.PLAYING)
	hp_changed.emit(current_hp, max_hp)
	AudioManager.play_revive()
	request_shake(20.0, 0.35)
	revive_triggered.emit()


func finish_run() -> void:
	clear_anomaly()
	runs_since_interstitial += 1
	base_run_crystals = run_crystals
	if is_weekly_run:
		SaveManager.record_weekly_wave(current_wave)
		SaveManager.total_runs += 1
		is_new_best_wave = current_wave > _weekly_start_best_wave
	else:
		is_new_best_wave = SaveManager.record_run_result(current_wave, score)
	if run_crystals > 0:
		SaveManager.add_crystals(run_crystals)
	SaveManager.save_data()
	set_state(GameState.GAME_OVER)


func get_double_crystals_bonus() -> int:
	if state == GameState.GAME_OVER:
		return base_run_crystals
	return run_crystals


func double_run_crystals() -> void:
	var bonus: int = get_double_crystals_bonus()
	if crystals_doubled or bonus <= 0:
		return
	crystals_doubled = true
	run_crystals += bonus
	SaveManager.add_crystals(bonus)
	run_crystals_changed.emit(run_crystals)
	AudioManager.play_wave_clear()


func advance_wave() -> void:
	clear_anomaly()
	current_wave += 1
	reroll_used_this_wave = false
	starter_drop_time_left = 0.0
	if is_weekly_run:
		SaveManager.record_weekly_wave(current_wave)
	if get_active_core_passive() == CoreSkinDatabase.CorePassive.AEGIS_SHIELD:
		aegis_shield_charges = maxi(1, aegis_shield_charges)
		aegis_shield_changed.emit(aegis_shield_charges)
	SaveManager.record_mission_progress("wave", current_wave, true)
	SaveManager.save_data()
	supply_pod_boost_changed.emit(is_double_crystal_wave_active())
	wave_changed.emit(current_wave)


func apply_upgrade(upgrade_id: String) -> void:
	var prev_count: int = int(acquired_upgrades.get(upgrade_id, 0))
	acquired_upgrades[upgrade_id] = prev_count + 1

	var is_evo: bool = UpgradeDatabase.is_evolution_id(upgrade_id)

	match upgrade_id:
		"multi_shot":
			projectile_count += 1
		"rapid_fire":
			fire_rate_mult *= 1.20
		"heavy_core":
			damage_mult *= 1.25
		"ricochet":
			ricochet_count += 1
		"piercing_laser":
			pierce_count += 1
		"orbital_drone":
			orbital_drone_count += 1
		"frost_nova":
			frost_nova_level += 1
		"critical_overdrive":
			crit_chance = minf(0.85, crit_chance + 0.15)
			crit_multiplier = maxf(2.0, crit_multiplier + 0.25)
		"magnet_field":
			magnet_range += 115.0
			crystal_value_mult += 0.25
		"nano_repair":
			max_hp += 25.0
			heal_core(max_hp * 0.35)
		"evo_prism_lance":
			has_prism_lance = true
			projectile_count += 1
			pierce_count += 2
			damage_mult *= 1.35
		"evo_cryo_satellites":
			has_cryo_satellites = true
			orbital_drone_count += 2
		"evo_storm_chain":
			has_storm_chain = true
			ricochet_count += 2
			crit_chance = minf(0.95, crit_chance + 0.20)

	if is_evo:
		SaveManager.discover_codex_entry(upgrade_id)
		AudioManager.play_evolution()
	else:
		AudioManager.play_card_select()

	var next_tier: int = get_in_run_ship_tier()
	if next_tier != ship_tier:
		ship_tier = next_tier
		ship_tier_changed.emit(ship_tier)

	hp_changed.emit(current_hp, max_hp)
	stats_updated.emit()
	upgrade_applied.emit(upgrade_id)


func request_shake(intensity: float, duration: float) -> void:
	screen_shake_requested.emit(intensity, duration)


func request_hitstop(time_scale: float, duration: float) -> void:
	hitstop_requested.emit(time_scale, duration)
