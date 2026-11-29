class_name Core
extends Node2D

signal projectile_fired(pos: Vector2, dir: Vector2, damage: float, is_crit: bool, pierce: int, ricochet: int, weapon_style: int)
signal frost_nova_emitted(radius: float, slow_factor: float, slow_duration: float, damage: float)
signal drone_impact(world_pos: Vector2, color: Color, is_cryo: bool)
signal beam_impact(world_pos: Vector2, color: Color)
signal passive_fx_requested(world_pos: Vector2, color: Color, kind: String)

const SHIP_COLLISION_RADIUS: float = 34.0
const DRONE_ORBIT_RADIUS: float = 112.0
const DRONE_RADIUS: float = 16.0
const BEAM_LENGTH: float = 1950.0
const BEAM_HALF_WIDTH: float = 40.0
const BEAM_TICK_INTERVAL: float = 0.095
const RAILGUN_LENGTH: float = 1980.0
const RAILGUN_HALF_WIDTH: float = 26.0
const SOLAR_AURA_RADIUS: float = 185.0
const GRAVITY_WELL_RADIUS: float = 250.0
const KEYBOARD_MOVE_SPEED: float = 720.0

var turret_angle: float = -PI * 0.5
var target_angle: float = -PI * 0.5

var _time: float = 0.0
var _fire_cooldown: float = 0.0
var _beam_tick_timer: float = 0.0
var _recoil: float = 0.0
var _muzzle_flash: float = 0.0
var _damage_flash: float = 0.0
var _drone_angle: float = 0.0
var _drone_hit_cooldowns: Dictionary = {}
var _frost_timer: float = 2.0
var _frost_interval: float = 5.2

# Free-movement vertical shooter kinematics
var _target_position: Vector2 = Vector2(0.0, 420.0)
var _velocity: Vector2 = Vector2.ZERO
var _bank_angle: float = 0.0
var _thrust_boost: float = 0.0

# Ship sprite visual state (single spacecraft — no center core tower)
var _ship_sprite: Sprite2D
var _visual_ship_tier: int = 1
var _visual_skin_id: String = ""
var _tier_pop_scale: float = 1.0

# Class Passive ability timers
var _solar_aura_timer: float = 0.45
var _gravity_well_timer: float = 0.25
var _nano_regen_tick_timer: float = 0.25
var _nano_regen_fx_timer: float = 1.4

# Transient animated Railgun lightning beams
var _railgun_beams: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("player_ship")

	_ship_sprite = Sprite2D.new()
	_ship_sprite.name = "ShipSprite"
	_ship_sprite.centered = true
	_ship_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ship_sprite)

	GameManager.core_damaged_fx.connect(_on_core_damaged)
	GameManager.stats_updated.connect(_on_stats_updated)
	GameManager.state_changed.connect(_on_game_state_changed)
	GameManager.ship_tier_changed.connect(_on_ship_tier_changed)
	SaveManager.skin_changed.connect(_on_skin_changed)
	SaveManager.meta_upgraded.connect(_on_meta_upgraded)
	_on_stats_updated()
	_refresh_ship_sprite(false)
	GameManager.player_position = global_position


func _on_skin_changed(_skin_id: String) -> void:
	_refresh_ship_sprite(true)
	queue_redraw()


func _on_meta_upgraded(_upgrade_id: String, _new_level: int) -> void:
	if GameManager.state == GameManager.GameState.MENU:
		var prev_tier: int = _visual_ship_tier
		_refresh_ship_sprite(false)
		if _visual_ship_tier > prev_tier:
			_tier_pop_scale = 1.38
		queue_redraw()


func _on_game_state_changed(_new_state: GameManager.GameState) -> void:
	_refresh_ship_sprite(false)
	queue_redraw()


func _on_ship_tier_changed(_new_tier: int) -> void:
	_refresh_ship_sprite(true)
	queue_redraw()


func _get_ship_world_height() -> float:
	# Slightly larger hero scale since the single spacecraft is now the focal star
	return CoreSkinDatabase.get_ship_world_height(_visual_ship_tier) * 1.24


func _get_ship_nose_offset() -> float:
	return _get_ship_world_height() * 0.48


func _get_ship_tail_offset() -> float:
	return _get_ship_world_height() * 0.44


func _get_play_bounds() -> Rect2:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	if vis.x <= 10.0 or vis.y <= 10.0:
		vis = Vector2(1080.0, 1920.0)
	var half_w: float = vis.x * 0.5
	var half_h: float = vis.y * 0.5
	var pad_x: float = 58.0
	var top_limit: float = -half_h + 190.0
	var bot_limit: float = half_h - 175.0
	return Rect2(Vector2(-half_w + pad_x, top_limit), Vector2((half_w - pad_x) * 2.0, maxf(200.0, bot_limit - top_limit)))


func _clamp_to_play_bounds(pos: Vector2) -> Vector2:
	var b: Rect2 = _get_play_bounds()
	return Vector2(clampf(pos.x, b.position.x, b.end.x), clampf(pos.y, b.position.y, b.end.y))


func move_by_world_delta(world_delta: Vector2) -> void:
	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		return
	_target_position = _clamp_to_play_bounds(_target_position + world_delta)


func set_target_world_position(world_pos: Vector2) -> void:
	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		return
	_target_position = _clamp_to_play_bounds(world_pos)


func set_aim_world_position(_world_pos: Vector2) -> void:
	turret_angle = -PI * 0.5
	target_angle = -PI * 0.5


func set_aim_direction(_dir: Vector2) -> void:
	turret_angle = -PI * 0.5
	target_angle = -PI * 0.5


func _refresh_ship_sprite(pop_anim: bool) -> void:
	var target_tier: int = GameManager.get_active_ship_tier()
	var target_skin: String = SaveManager.equipped_skin

	var ship_changed: bool = (target_tier != _visual_ship_tier) or (target_skin != _visual_skin_id) or (_ship_sprite != null and _ship_sprite.texture == null)
	_visual_ship_tier = target_tier
	_visual_skin_id = target_skin

	if _ship_sprite != null and ship_changed:
		_ship_sprite.texture = CoreSkinDatabase.get_ship_texture(target_skin, target_tier)
		if pop_anim:
			_tier_pop_scale = 1.34

	_update_ship_sprite_transform()


func _update_ship_sprite_transform() -> void:
	if _ship_sprite == null or _ship_sprite.texture == null:
		return
	_ship_sprite.position = Vector2(0.0, _recoil)
	_ship_sprite.rotation = _bank_angle

	var tex_sz: Vector2 = _ship_sprite.texture.get_size()
	var target_h: float = _get_ship_world_height()
	var base_scale: float = target_h / maxf(tex_sz.y, 1.0)
	var final_scale: float = base_scale * _tier_pop_scale
	_ship_sprite.scale = Vector2(final_scale, final_scale)

	if _damage_flash > 0.05:
		_ship_sprite.modulate = Color.WHITE.lerp(Color(1.9, 0.35, 0.48, 1.0), _damage_flash)
	elif GameManager.overdrive_active:
		var od_pulse: float = 1.18 + sin(_time * 36.0) * 0.12
		_ship_sprite.modulate = Color(od_pulse, od_pulse, od_pulse, 1.0)
	elif _muzzle_flash > 0.15:
		var flash_boost: float = 1.0 + _muzzle_flash * 0.14
		_ship_sprite.modulate = Color(flash_boost, flash_boost, flash_boost, 1.0)
	else:
		_ship_sprite.modulate = Color.WHITE


func reset_for_run() -> void:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	if vis.x <= 10.0 or vis.y <= 10.0:
		vis = Vector2(1080.0, 1920.0)
	var start_pos: Vector2 = _clamp_to_play_bounds(Vector2(0.0, vis.y * 0.28))
	global_position = start_pos
	_target_position = start_pos
	_velocity = Vector2.ZERO
	_bank_angle = 0.0
	_thrust_boost = 0.0
	turret_angle = -PI * 0.5
	target_angle = -PI * 0.5
	GameManager.player_position = global_position

	_fire_cooldown = 0.12
	_beam_tick_timer = 0.0
	_recoil = 0.0
	_muzzle_flash = 0.0
	_damage_flash = 0.0
	_tier_pop_scale = 1.0
	_solar_aura_timer = 0.45
	_gravity_well_timer = 0.25
	_nano_regen_tick_timer = 0.25
	_nano_regen_fx_timer = 1.4
	_railgun_beams.clear()
	_drone_hit_cooldowns.clear()
	_frost_timer = 1.6
	_on_stats_updated()
	_refresh_ship_sprite(false)


func _on_core_damaged() -> void:
	_damage_flash = 1.0


func _on_stats_updated() -> void:
	var lv: int = GameManager.frost_nova_level
	if lv > 0:
		_frost_interval = maxf(2.4, 5.4 - float(lv - 1) * 0.72)
		_frost_timer = minf(_frost_timer, _frost_interval)


func _process(delta: float) -> void:
	_time += delta
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-22.0 * delta))
	_tier_pop_scale = lerpf(_tier_pop_scale, 1.0, 1.0 - exp(-12.0 * delta))
	_muzzle_flash = maxf(0.0, _muzzle_flash - delta * 11.0)
	_damage_flash = maxf(0.0, _damage_flash - delta * 4.5)
	var drone_speed: float = 3.15 if GameManager.has_cryo_satellites else 2.55
	_drone_angle = fmod(_drone_angle + drone_speed * delta, TAU)

	# Decay animated railgun lightning beams
	if not _railgun_beams.is_empty():
		var kept: Array[Dictionary] = []
		for b: Dictionary in _railgun_beams:
			var next_age: float = float(b["age"]) + delta
			if next_age < float(b["duration"]):
				b["age"] = next_age
				kept.append(b)
		_railgun_beams = kept

	if GameManager.state == GameManager.GameState.MENU:
		_bank_angle = sin(_time * 1.4) * 0.06
		_thrust_boost = 0.25 + 0.15 * sin(_time * 4.0)
		position = Vector2(sin(_time * 0.9) * 14.0, 32.0 + cos(_time * 1.8) * 10.0)
		GameManager.player_position = global_position
		_update_ship_sprite_transform()
		queue_redraw()
		return

	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		_update_ship_sprite_transform()
		queue_redraw()
		return

	# Optional desktop keyboard movement (WASD / Arrow keys) alongside mobile drag
	var key_dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		key_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		key_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		key_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		key_dir.y += 1.0
	if key_dir.length_squared() > 0.01:
		_target_position = _clamp_to_play_bounds(_target_position + key_dir.normalized() * KEYBOARD_MOVE_SPEED * delta)

	# Ultra-snappy responsive ship glide toward target
	var prev_pos: Vector2 = global_position
	var clamped_target: Vector2 = _clamp_to_play_bounds(_target_position)
	_target_position = clamped_target
	global_position = global_position.lerp(clamped_target, 1.0 - exp(-28.0 * delta))
	_velocity = (global_position - prev_pos) / maxf(delta, 0.0001)
	GameManager.player_position = global_position

	# Smooth banking tilt & thruster flare based on flight velocity
	var target_bank: float = clampf(_velocity.x * 0.00030, -0.24, 0.24)
	_bank_angle = lerpf(_bank_angle, target_bank, 1.0 - exp(-16.0 * delta))
	var target_thrust: float = clampf(-_velocity.y / 650.0, -0.35, 0.85)
	_thrust_boost = lerpf(_thrust_boost, target_thrust, 1.0 - exp(-14.0 * delta))

	# Always fire straight upward in vertical space shooter mode
	turret_angle = -PI * 0.5
	target_angle = -PI * 0.5

	# Overdrive Continuous Plasma Beam vs Class-Specific Auto-Fire Weapon
	if GameManager.overdrive_active:
		_recoil = 7.0 + sin(_time * 42.0) * 2.2
		_muzzle_flash = 1.0
		_update_overdrive_beam(delta)
	else:
		_fire_cooldown -= delta
		if _fire_cooldown <= 0.0:
			_fire_volley()
			_fire_cooldown = _get_weapon_fire_interval()

	# Update Class Passive Defense Ability (centered on moving ship)
	_update_core_passive(delta)

	# Update Orbital Drones (orbiting moving ship)
	if GameManager.orbital_drone_count > 0:
		_update_orbital_drones(delta)

	# Update Frost Nova pulse (centered on moving ship)
	if GameManager.frost_nova_level > 0:
		_frost_timer -= delta
		if _frost_timer <= 0.0:
			_trigger_frost_nova()
			_frost_timer = _frost_interval

	_update_ship_sprite_transform()
	queue_redraw()


func _get_weapon_fire_interval() -> float:
	var base_interval: float = 1.0 / maxf(0.5, GameManager.get_fire_rate())
	match GameManager.get_active_weapon_style():
		CoreSkinDatabase.WeaponStyle.SOLAR_SCATTER:
			return base_interval * 1.65
		CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
			return base_interval * 1.32
		CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			return base_interval * 1.45
		CoreSkinDatabase.WeaponStyle.CYBER_RAILGUN:
			return base_interval * 1.48
		_:
			return base_interval


func _update_core_passive(delta: float) -> void:
	match GameManager.get_active_core_passive():
		CoreSkinDatabase.CorePassive.SOLAR_AURA:
			_solar_aura_timer -= delta
			if _solar_aura_timer <= 0.0:
				_solar_aura_timer = 0.45
				var burn_dmg: float = GameManager.get_damage() * 0.42
				var r_sq: float = SOLAR_AURA_RADIUS * SOLAR_AURA_RADIUS
				for node: Node in get_tree().get_nodes_in_group("enemies"):
					if not (node is Enemy):
						continue
					var enemy: Enemy = node as Enemy
					if not enemy.is_alive():
						continue
					if enemy.global_position.distance_squared_to(global_position) <= r_sq:
						var push_dir: Vector2 = (enemy.global_position - global_position).normalized()
						if push_dir == Vector2.ZERO:
							push_dir = Vector2.UP
						enemy.take_damage(burn_dmg, push_dir, false, 0.35)
						passive_fx_requested.emit(enemy.global_position, Color("#FF8A1E"), "burn")
		CoreSkinDatabase.CorePassive.GRAVITY_WELL:
			_gravity_well_timer -= delta
			if _gravity_well_timer <= 0.0:
				_gravity_well_timer = 0.25
				var g_sq: float = GRAVITY_WELL_RADIUS * GRAVITY_WELL_RADIUS
				for node: Node in get_tree().get_nodes_in_group("enemies"):
					if not (node is Enemy):
						continue
					var enemy: Enemy = node as Enemy
					if not enemy.is_alive():
						continue
					if enemy.global_position.distance_squared_to(global_position) <= g_sq:
						enemy.apply_slow(0.75, 0.42)
		CoreSkinDatabase.CorePassive.NANO_REGEN:
			if GameManager.current_hp < GameManager.max_hp:
				_nano_regen_tick_timer -= delta
				if _nano_regen_tick_timer <= 0.0:
					const REGEN_TICK: float = 0.25
					_nano_regen_tick_timer += REGEN_TICK
					var heal_rate: float = maxf(1.8, GameManager.max_hp * 0.016)
					GameManager.heal_core(heal_rate * REGEN_TICK)
				_nano_regen_fx_timer -= delta
				if _nano_regen_fx_timer <= 0.0:
					_nano_regen_fx_timer = 1.6
					passive_fx_requested.emit(global_position, Color("#4DFF9E"), "heal")
			else:
				_nano_regen_tick_timer = 0.25


func _update_overdrive_beam(delta: float) -> void:
	_beam_tick_timer -= delta
	if _beam_tick_timer > 0.0:
		return
	_beam_tick_timer = BEAM_TICK_INTERVAL

	var forward: Vector2 = Vector2.UP
	var beam_start: Vector2 = global_position + forward * _get_ship_nose_offset()
	var tick_base_dmg: float = GameManager.get_damage() * 0.78
	var hit_any: bool = false

	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Enemy):
			continue
		var enemy: Enemy = node as Enemy
		if not enemy.is_alive():
			continue
		var hit_info: Vector2 = _project_onto_beam(enemy.global_position, beam_start, forward, enemy.radius + BEAM_HALF_WIDTH)
		if hit_info.x > 0.0:
			var is_crit: bool = randf() < minf(0.90, GameManager.crit_chance + 0.25)
			var dmg: float = tick_base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
			enemy.take_damage(dmg, forward, is_crit, 0.55)
			beam_impact.emit(enemy.global_position, Color(1.65, 0.45, 1.35, 1.0))
			hit_any = true

	for node: Node in get_tree().get_nodes_in_group("comets"):
		if not (node is SupplyComet):
			continue
		var comet: SupplyComet = node as SupplyComet
		if not comet.is_alive():
			continue
		var hit_info: Vector2 = _project_onto_beam(comet.global_position, beam_start, forward, comet.radius + BEAM_HALF_WIDTH)
		if hit_info.x > 0.0:
			var is_crit: bool = randf() < minf(0.90, GameManager.crit_chance + 0.25)
			var dmg: float = tick_base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
			comet.take_damage(dmg, is_crit)
			beam_impact.emit(comet.global_position, Color(1.65, 1.32, 0.35, 1.0))
			hit_any = true

	for node: Node in get_tree().get_nodes_in_group("meteors"):
		if not (node is CrystalMeteor):
			continue
		var meteor: CrystalMeteor = node as CrystalMeteor
		if not meteor.is_alive():
			continue
		var m_hit: Vector2 = _project_onto_beam(meteor.global_position, beam_start, forward, meteor.radius + BEAM_HALF_WIDTH)
		if m_hit.x > 0.0:
			var is_crit: bool = randf() < minf(0.90, GameManager.crit_chance + 0.25)
			var dmg: float = tick_base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
			meteor.take_damage(dmg, is_crit)
			beam_impact.emit(meteor.global_position, Color(0.25, 1.52, 1.75, 1.0))
			hit_any = true

	AudioManager.play_beam_tick()
	GameManager.request_shake(5.5 if hit_any else 3.2, 0.11)


func _project_onto_beam(target_pos: Vector2, beam_start: Vector2, beam_dir: Vector2, max_perp_dist: float) -> Vector2:
	var rel: Vector2 = target_pos - beam_start
	var along: float = rel.dot(beam_dir)
	if along < -24.0 or along > BEAM_LENGTH:
		return Vector2(-1.0, 0.0)
	var closest: Vector2 = beam_start + beam_dir * clampf(along, 0.0, BEAM_LENGTH)
	var perp_dist: float = target_pos.distance_to(closest)
	if perp_dist <= max_perp_dist:
		return Vector2(1.0, along)
	return Vector2(-1.0, 0.0)


func _fire_volley() -> void:
	var style: int = GameManager.get_active_weapon_style()
	var count: int = maxi(1, GameManager.projectile_count)
	var forward: Vector2 = Vector2.UP
	var right: Vector2 = Vector2.RIGHT
	var muzzle_origin: Vector2 = global_position + forward * _get_ship_nose_offset()

	var base_dmg: float = GameManager.get_damage()
	var pierce: int = GameManager.pierce_count
	var ricochet: int = GameManager.ricochet_count

	match style:
		CoreSkinDatabase.WeaponStyle.SOLAR_SCATTER:
			var pellets: int = 5 + (count - 1) * 2
			var fan_deg: float = minf(50.0, 28.0 + float(pellets - 5) * 3.2)
			var half_rad: float = deg_to_rad(fan_deg * 0.5)
			var pellet_dmg: float = base_dmg * 0.44
			for p_idx: int in range(pellets):
				var frac: float = (float(p_idx) / float(maxi(1, pellets - 1))) * 2.0 - 1.0
				var jitter: float = randf_range(-0.022, 0.022)
				var shot_dir: Vector2 = forward.rotated(frac * half_rad + jitter)
				var is_crit: bool = randf() < GameManager.crit_chance
				var final_dmg: float = pellet_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
				projectile_fired.emit(muzzle_origin + right * (frac * 12.0), shot_dir, final_dmg, is_crit, pierce, ricochet, style)
			_recoil = 10.0
			_muzzle_flash = 1.0
			AudioManager.play_sfx("explosion", -11.5, 1.35, 1.55, 55)
			return

		CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
			var glaive_dmg: float = base_dmg * 0.90
			for i: int in range(count):
				var offset_idx: float = float(i) - float(count - 1) * 0.5
				var shot_dir: Vector2 = forward.rotated(offset_idx * deg_to_rad(13.5))
				var is_crit: bool = randf() < GameManager.crit_chance
				var final_dmg: float = glaive_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
				projectile_fired.emit(muzzle_origin + right * (offset_idx * 10.0), shot_dir, final_dmg, is_crit, pierce, ricochet, style)
			_recoil = 8.0
			_muzzle_flash = 0.85
			AudioManager.play_sfx("shoot", -10.5, 0.72, 0.84, 45)
			return

		CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			var mortar_dmg: float = base_dmg * 1.38
			for i: int in range(count):
				var offset_idx: float = float(i) - float(count - 1) * 0.5
				var shot_dir: Vector2 = forward.rotated(offset_idx * deg_to_rad(8.0))
				var spawn_pos: Vector2 = muzzle_origin + right * (offset_idx * 16.0)
				var is_crit: bool = randf() < GameManager.crit_chance
				var final_dmg: float = mortar_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
				projectile_fired.emit(spawn_pos, shot_dir, final_dmg, is_crit, pierce, ricochet, style)
			_recoil = 10.0
			_muzzle_flash = 1.0
			AudioManager.play_sfx("shoot", -9.5, 0.62, 0.74, 50)
			return

		CoreSkinDatabase.WeaponStyle.CYBER_RAILGUN:
			_fire_railgun_volley(muzzle_origin, forward, right, count, base_dmg * 1.55, pierce, ricochet)
			return

		_:
			# Classic Vertical Shmup Parallel & Tight-Spread Laser Bolts (like classic arcade jets!)
			for i: int in range(count):
				var offset_idx: float = float(i) - float(count - 1) * 0.5
				var spawn_pos: Vector2 = muzzle_origin + right * (offset_idx * 20.0)
				var shot_dir: Vector2 = forward
				if count >= 4:
					shot_dir = forward.rotated(offset_idx * deg_to_rad(4.2))
				elif count == 3:
					spawn_pos.y += absf(offset_idx) * 14.0
					shot_dir = forward.rotated(offset_idx * deg_to_rad(2.2))
				var is_crit: bool = randf() < GameManager.crit_chance
				var final_dmg: float = base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
				projectile_fired.emit(spawn_pos, shot_dir, final_dmg, is_crit, pierce, ricochet, style)

			_recoil = 8.0
			_muzzle_flash = 1.0
			AudioManager.play_shoot()


func _fire_railgun_volley(muzzle_origin: Vector2, forward: Vector2, right: Vector2, count: int, rail_base_dmg: float, pierce: int, ricochet: int) -> void:
	var max_hits: int = 3 + pierce
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	var beam_col: Color = skin["projectile_hdr"] as Color
	var any_crit: bool = false

	for i: int in range(count):
		var offset_idx: float = float(i) - float(count - 1) * 0.5
		var start_pos: Vector2 = muzzle_origin + right * (offset_idx * 18.0)
		var dir: Vector2 = forward.rotated(offset_idx * deg_to_rad(4.5))
		var is_crit: bool = randf() < minf(0.95, GameManager.crit_chance + 0.15)
		if is_crit:
			any_crit = true
		var dmg: float = rail_base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
		var end_pos: Vector2 = start_pos + dir * RAILGUN_LENGTH

		var hits: Array[Dictionary] = []
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Enemy):
				continue
			var enemy: Enemy = node as Enemy
			if not enemy.is_alive():
				continue
			var proj: Vector2 = _project_onto_beam(enemy.global_position, start_pos, dir, enemy.radius + RAILGUN_HALF_WIDTH)
			if proj.x > 0.0:
				hits.append({"enemy": enemy, "dist": proj.y})

		hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))

		var hit_ids: Array[int] = []
		var first_hit_enemy: Enemy = null
		var first_hit_pos: Vector2 = Vector2.ZERO
		var has_first_hit: bool = false
		var hits_applied: int = 0
		for entry: Dictionary in hits:
			if hits_applied >= max_hits:
				break
			var target: Enemy = entry["enemy"] as Enemy
			if not is_instance_valid(target) or not target.is_alive():
				continue
			var target_pos: Vector2 = target.global_position
			var target_id: int = target.get_instance_id()
			target.take_damage(dmg, dir, is_crit, 0.85)
			beam_impact.emit(target_pos, beam_col)
			hit_ids.append(target_id)
			if not has_first_hit:
				has_first_hit = true
				first_hit_enemy = target
				first_hit_pos = target_pos
			hits_applied += 1
			if hits_applied >= max_hits:
				end_pos = target_pos

		for c_node: Node in get_tree().get_nodes_in_group("comets"):
			if not (c_node is SupplyComet):
				continue
			var comet: SupplyComet = c_node as SupplyComet
			if not comet.is_alive():
				continue
			var c_proj: Vector2 = _project_onto_beam(comet.global_position, start_pos, dir, comet.radius + RAILGUN_HALF_WIDTH)
			if c_proj.x > 0.0:
				comet.take_damage(dmg, is_crit)
				beam_impact.emit(comet.global_position, Color(1.75, 1.42, 0.45, 1.0))

		for m_node: Node in get_tree().get_nodes_in_group("meteors"):
			if not (m_node is CrystalMeteor):
				continue
			var meteor: CrystalMeteor = m_node as CrystalMeteor
			if not meteor.is_alive():
				continue
			var m_proj: Vector2 = _project_onto_beam(meteor.global_position, start_pos, dir, meteor.radius + RAILGUN_HALF_WIDTH)
			if m_proj.x > 0.0:
				meteor.take_damage(dmg, is_crit)
				beam_impact.emit(meteor.global_position, Color(0.25, 1.52, 1.75, 1.0))

		_spawn_railgun_visual(start_pos, end_pos, Color(1.9, 1.6, 0.65, 1.0) if is_crit else beam_col, 8.5 if is_crit else 6.0)

		if ricochet > 0 and has_first_hit:
			var chain_origin: Vector2 = first_hit_enemy.global_position if is_instance_valid(first_hit_enemy) else first_hit_pos
			var chain_dmg: float = dmg * (1.15 if GameManager.has_storm_chain else 0.78)
			for _b: int in range(ricochet):
				var next_e: Enemy = _find_chain_target(chain_origin, hit_ids, 460.0)
				if next_e == null:
					break
				var chain_crit: bool = is_crit or GameManager.has_storm_chain
				next_e.take_damage(chain_dmg, (next_e.global_position - chain_origin).normalized(), chain_crit, 0.5)
				beam_impact.emit(next_e.global_position, Color(1.85, 1.55, 0.58, 1.0))
				_spawn_railgun_visual(chain_origin, next_e.global_position, Color(1.85, 1.48, 0.52, 1.0), 5.0)
				hit_ids.append(next_e.get_instance_id())
				chain_origin = next_e.global_position

	_recoil = 11.0
	_muzzle_flash = 1.0
	if any_crit:
		AudioManager.play_crit()
		GameManager.request_shake(7.5, 0.12)
	else:
		AudioManager.play_sfx("shoot", -8.0, 1.28, 1.42, 45)
		GameManager.request_shake(4.5, 0.08)


func _find_chain_target(origin: Vector2, exclude_ids: Array[int], max_radius: float) -> Enemy:
	var best: Enemy = null
	var best_sq: float = max_radius * max_radius
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Enemy):
			continue
		var cand: Enemy = node as Enemy
		if not cand.is_alive() or exclude_ids.has(cand.get_instance_id()):
			continue
		var d_sq: float = origin.distance_squared_to(cand.global_position)
		if d_sq < best_sq:
			best_sq = d_sq
			best = cand
	return best


func _spawn_railgun_visual(world_start: Vector2, world_end: Vector2, color: Color, width: float) -> void:
	var local_start: Vector2 = to_local(world_start)
	var local_end: Vector2 = to_local(world_end)
	var diff: Vector2 = local_end - local_start
	var dist: float = diff.length()
	var dir: Vector2 = diff / maxf(dist, 0.001)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var segs: int = clampi(int(dist / 70.0), 4, 16)
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(local_start)
	for s: int in range(1, segs):
		var t: float = float(s) / float(segs)
		var jitter: float = randf_range(-16.0, 16.0)
		pts.append(local_start.lerp(local_end, t) + perp * jitter)
	pts.append(local_end)
	_railgun_beams.append({
		"pts": pts,
		"start": local_start,
		"end": local_end,
		"color": color,
		"width": width,
		"age": 0.0,
		"duration": 0.24,
		"mastered": SaveManager.is_skin_mastered(SaveManager.equipped_skin),
	})


func _update_orbital_drones(delta: float) -> void:
	var expired: Array[int] = []
	for key_var: Variant in _drone_hit_cooldowns.keys():
		var key: int = int(key_var)
		var remaining: float = float(_drone_hit_cooldowns[key]) - delta
		if remaining <= 0.0:
			expired.append(key)
		else:
			_drone_hit_cooldowns[key] = remaining
	for key: int in expired:
		_drone_hit_cooldowns.erase(key)

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var comets: Array[Node] = get_tree().get_nodes_in_group("comets")
	var meteors: Array[Node] = get_tree().get_nodes_in_group("meteors")
	if enemies.is_empty() and comets.is_empty() and meteors.is_empty():
		return

	var count: int = GameManager.orbital_drone_count
	var is_cryo: bool = GameManager.has_cryo_satellites
	var drone_dmg: float = GameManager.get_damage() * (1.18 if is_cryo else 0.92)
	var impact_col: Color = Color("#7DF9FF") if is_cryo else Color("#FFD166")

	for d_idx: int in range(count):
		var a: float = _drone_angle + (float(d_idx) / float(count)) * TAU
		var drone_pos: Vector2 = global_position + Vector2(cos(a), sin(a)) * DRONE_ORBIT_RADIUS

		for node: Node in enemies:
			if not (node is Enemy):
				continue
			var enemy: Enemy = node as Enemy
			if not enemy.is_alive():
				continue
			var enemy_id: int = enemy.get_instance_id()
			if _drone_hit_cooldowns.has(enemy_id):
				continue
			var hit_dist: float = DRONE_RADIUS + enemy.radius
			if drone_pos.distance_squared_to(enemy.global_position) <= hit_dist * hit_dist:
				var is_crit: bool = randf() < (GameManager.crit_chance * 0.65)
				var dmg: float = drone_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
				var kb_dir: Vector2 = (enemy.global_position - global_position).normalized()
				enemy.take_damage(dmg, kb_dir, is_crit, 1.25)
				if is_cryo:
					enemy.apply_slow(0.45, 2.4)
				_drone_hit_cooldowns[enemy_id] = 0.30 if is_cryo else 0.34
				AudioManager.play_hit()
				drone_impact.emit(drone_pos, impact_col, is_cryo)

		for c_node: Node in comets:
			if not (c_node is SupplyComet):
				continue
			var comet: SupplyComet = c_node as SupplyComet
			if not comet.is_alive():
				continue
			var cid: int = comet.get_instance_id()
			if _drone_hit_cooldowns.has(cid):
				continue
			var c_dist: float = DRONE_RADIUS + comet.radius
			if drone_pos.distance_squared_to(comet.global_position) <= c_dist * c_dist:
				comet.take_damage(drone_dmg, false)
				_drone_hit_cooldowns[cid] = 0.30
				AudioManager.play_hit()
				drone_impact.emit(drone_pos, impact_col, is_cryo)

		for m_node: Node in meteors:
			if not (m_node is CrystalMeteor):
				continue
			var meteor: CrystalMeteor = m_node as CrystalMeteor
			if not meteor.is_alive():
				continue
			var mid: int = meteor.get_instance_id()
			if _drone_hit_cooldowns.has(mid):
				continue
			var m_dist: float = DRONE_RADIUS + meteor.radius
			if drone_pos.distance_squared_to(meteor.global_position) <= m_dist * m_dist:
				meteor.take_damage(drone_dmg, false)
				_drone_hit_cooldowns[mid] = 0.28
				AudioManager.play_hit()
				drone_impact.emit(drone_pos, impact_col, is_cryo)


func _trigger_frost_nova() -> void:
	var lv: int = GameManager.frost_nova_level
	var nova_radius: float = 340.0 + float(lv - 1) * 55.0
	var slow_factor: float = maxf(0.32, 0.52 - float(lv - 1) * 0.05)
	var slow_duration: float = 3.0 + float(lv - 1) * 0.55
	var nova_dmg: float = GameManager.get_damage() * (0.45 + float(lv - 1) * 0.22)

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node: Node in enemies:
		if not (node is Enemy):
			continue
		var enemy: Enemy = node as Enemy
		if not enemy.is_alive():
			continue
		if enemy.global_position.distance_to(global_position) <= nova_radius + enemy.radius:
			enemy.apply_slow(slow_factor, slow_duration)
			var kb_dir: Vector2 = (enemy.global_position - global_position).normalized()
			if kb_dir == Vector2.ZERO:
				kb_dir = Vector2.UP
			enemy.take_damage(nova_dmg, kb_dir, false, 0.75)

	AudioManager.play_frost_nova()
	frost_nova_emitted.emit(nova_radius, slow_factor, slow_duration, nova_dmg)


func _draw() -> void:
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	var primary_col: Color = skin["core_hdr"] as Color
	var drone_base: Color = skin["drone_hdr"] as Color
	var cryo_col: Color = Color(0.55, 1.50, 1.75, 1.0)
	var ship_r: float = _get_ship_world_height() * 0.52

	# 1. Animated Neon Engine Thruster Plume underneath the ship (classic vertical shooter feel!)
	_draw_thruster_plume(primary_col)

	# 2. Subtle Gameplay Auras around the moving ship (no cluttering center tower/orbit rings!)
	if GameManager.state == GameManager.GameState.PLAYING:
		_draw_passive_field(primary_col, ship_r)

		# Subtle Overdrive charge / active arc hugging the ship
		var od_r: float = ship_r + 12.0
		if GameManager.overdrive_active:
			var t_ratio: float = clampf(GameManager.overdrive_time_left / GameManager.OVERDRIVE_DURATION, 0.0, 1.0)
			draw_arc(Vector2.ZERO, od_r, -PI * 0.5, -PI * 0.5 + TAU * t_ratio, 40, Color(1.75, 0.42, 1.15, 0.90), 3.6, true)
		else:
			var od_ratio: float = clampf(GameManager.overdrive_charge / GameManager.OVERDRIVE_MAX_CHARGE, 0.0, 1.0)
			if od_ratio > 0.05:
				var ready_pulse: float = 1.0 + (0.35 * sin(_time * 12.0) if od_ratio >= 1.0 else 0.0)
				var od_col: Color = Color(1.65 * ready_pulse, 1.25 * ready_pulse, 0.35, 0.85) if od_ratio >= 1.0 else Color(1.45, 0.32, 0.82, 0.48)
				draw_arc(Vector2.ZERO, od_r, -PI * 0.5, -PI * 0.5 + TAU * od_ratio, 36, od_col, 2.8 if od_ratio >= 1.0 else 2.0, true)

		# Invulnerability shield flash after Revive / Aegis Block
		if GameManager.invuln_timer > 0.0:
			var shield_alpha: float = 0.55 + sin(_time * 22.0) * 0.30
			draw_arc(Vector2.ZERO, ship_r + 18.0, 0.0, TAU, 40, Color(primary_col.r, primary_col.g, primary_col.b, shield_alpha), 4.0, true)

		# Overdrive Vertical Plasma Beam shooting straight upward from ship nose
		if GameManager.overdrive_active:
			_draw_overdrive_beam(Vector2(0.0, -_get_ship_nose_offset() + _recoil), Vector2.UP, skin)

	# 3. Class Mastery Tier 3 Cosmetic Golden Halo
	if SaveManager.is_skin_mastered(SaveManager.equipped_skin):
		var m_r: float = ship_r + 16.0
		var m_col: Color = Color(1.65, 1.35, 0.55, 0.65)
		for m_idx: int in range(4):
			var ma: float = -_time * 1.1 + float(m_idx) * (PI * 0.5)
			draw_arc(Vector2.ZERO, m_r, ma, ma + 0.50, 10, Color(m_col.r, m_col.g, m_col.b, 0.42), 2.4, true)
			var spark_p: Vector2 = Vector2(cos(ma + 0.25), sin(ma + 0.25)) * m_r
			draw_circle(spark_p, 2.8, Color(1.0, 0.96, 0.80, 0.88))

	# 4. Crackling Sovereign Railgun beams
	_draw_railgun_beams()

	# 5. Fallback procedural jet silhouette only if sprite missing
	if _ship_sprite == null or _ship_sprite.texture == null:
		var fallback_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, -34.0),
			Vector2(24.0, 18.0),
			Vector2(0.0, 8.0),
			Vector2(-24.0, 18.0),
		])
		draw_colored_polygon(fallback_pts, primary_col)

	# 6. Orbital Drones orbiting around the ship
	if GameManager.orbital_drone_count > 0:
		_draw_orbital_drones(cryo_col if GameManager.has_cryo_satellites else drone_base, GameManager.has_cryo_satellites)


func _draw_thruster_plume(primary_col: Color) -> void:
	var tail_y: float = _get_ship_tail_offset() + _recoil - 4.0
	var flicker: float = 0.86 + 0.14 * sin(_time * 48.0) + 0.08 * cos(_time * 73.0)
	var boost_mult: float = clampf(1.0 + _thrust_boost * 0.55, 0.65, 1.55)
	if GameManager.overdrive_active:
		boost_mult *= 1.38
	var flame_len: float = (52.0 + float(_visual_ship_tier) * 5.0) * flicker * boost_mult
	var flame_w: float = (16.0 + float(_visual_ship_tier) * 1.6) * (0.92 + 0.08 * flicker)

	var outer_col: Color = Color(0.28, 0.56, 1.65, 0.34).lerp(Color(primary_col.r, primary_col.g, primary_col.b, 0.36), 0.45)
	var mid_col: Color = Color(0.45, 0.82, 1.85, 0.72).lerp(Color(primary_col.r, primary_col.g, primary_col.b, 0.78), 0.35)
	var core_col: Color = Color(0.95, 0.98, 1.0, 0.96)

	var base_p: Vector2 = Vector2(0.0, tail_y).rotated(_bank_angle)
	var down_dir: Vector2 = Vector2.DOWN.rotated(_bank_angle)
	var right_dir: Vector2 = Vector2.RIGHT.rotated(_bank_angle)

	# Outer soft atmospheric engine bloom
	var outer_poly: PackedVector2Array = PackedVector2Array([
		base_p - right_dir * (flame_w * 0.85),
		base_p + right_dir * (flame_w * 0.85),
		base_p + down_dir * (flame_len * 1.22) + right_dir * (flame_w * 0.32),
		base_p + down_dir * (flame_len * 1.40),
		base_p + down_dir * (flame_len * 1.22) - right_dir * (flame_w * 0.32),
	])
	draw_colored_polygon(outer_poly, outer_col)

	# Vibrant mid plasma exhaust jet
	var mid_poly: PackedVector2Array = PackedVector2Array([
		base_p - right_dir * (flame_w * 0.55),
		base_p + right_dir * (flame_w * 0.55),
		base_p + down_dir * flame_len,
	])
	draw_colored_polygon(mid_poly, mid_col)

	# White-hot inner jet core
	var core_poly: PackedVector2Array = PackedVector2Array([
		base_p - right_dir * (flame_w * 0.28),
		base_p + right_dir * (flame_w * 0.28),
		base_p + down_dir * (flame_len * 0.58),
	])
	draw_colored_polygon(core_poly, core_col)
	draw_circle(base_p + down_dir * 4.0, flame_w * 0.42, Color(0.85, 0.96, 1.0, 0.75))


func _draw_passive_field(primary_col: Color, ship_r: float) -> void:
	# Render Aegis Shield barrier for ANY class whenever shield charges > 0
	if GameManager.aegis_shield_charges > 0:
		var shield_r: float = ship_r + 16.0 + sin(_time * 4.2) * 2.0
		draw_circle(Vector2.ZERO, shield_r, Color(0.0, 0.94, 1.0, 0.08))
		draw_arc(Vector2.ZERO, shield_r, 0.0, TAU, 44, Color(0.2, 1.45, 1.75, 0.72), 2.8, true)
		for h_i: int in range(6):
			var ha: float = -_time * 0.7 + float(h_i) * (TAU / 6.0)
			draw_arc(Vector2.ZERO, shield_r + 4.0, ha, ha + 0.32, 6, Color(0.5, 1.6, 1.85, 0.85), 2.2, true)
		if GameManager.aegis_shield_charges >= 2:
			draw_arc(Vector2.ZERO, shield_r + 9.0, 0.0, TAU, 44, Color(0.65, 1.65, 1.95, 0.55), 2.0, true)

	match GameManager.get_active_core_passive():
		CoreSkinDatabase.CorePassive.AEGIS_SHIELD:
			pass
		CoreSkinDatabase.CorePassive.SOLAR_AURA:
			var wave_r: float = SOLAR_AURA_RADIUS * (0.94 + 0.06 * sin(_time * 5.0))
			draw_circle(Vector2.ZERO, wave_r, Color(1.0, 0.45, 0.08, 0.05))
			draw_arc(Vector2.ZERO, SOLAR_AURA_RADIUS, 0.0, TAU, 56, Color(1.65, 0.65, 0.14, 0.25), 2.2, true)
			var heat_pulse: float = fmod(_time * 0.85, 1.0)
			draw_arc(Vector2.ZERO, lerpf(ship_r + 8.0, SOLAR_AURA_RADIUS, heat_pulse), 0.0, TAU, 48, Color(1.65, 0.78, 0.18, (1.0 - heat_pulse) * 0.28), 2.0, true)
		CoreSkinDatabase.CorePassive.GRAVITY_WELL:
			draw_circle(Vector2.ZERO, GRAVITY_WELL_RADIUS, Color(0.62, 0.18, 0.95, 0.045))
			draw_arc(Vector2.ZERO, GRAVITY_WELL_RADIUS, 0.0, TAU, 64, Color(1.15, 0.42, 1.68, 0.24), 2.0, true)
			var pull_t: float = fmod(_time * 0.75, 1.0)
			var pull_r: float = lerpf(GRAVITY_WELL_RADIUS, ship_r + 12.0, pull_t)
			draw_arc(Vector2.ZERO, pull_r, 0.0, TAU, 48, Color(1.25, 0.45, 1.75, sin(pull_t * PI) * 0.28), 1.8, true)
		CoreSkinDatabase.CorePassive.NANO_REGEN:
			if GameManager.current_hp < GameManager.max_hp:
				var regen_p: float = fmod(_time * 0.65, 1.0)
				draw_arc(Vector2.ZERO, lerpf(ship_r + 6.0, ship_r + 48.0, regen_p), 0.0, TAU, 40, Color(0.25, 1.65, 0.95, (1.0 - regen_p) * 0.42), 2.6, true)
		CoreSkinDatabase.CorePassive.GOLDEN_OVERCHARGE:
			var g_p: float = fmod(_time * 0.45, 1.0)
			draw_arc(Vector2.ZERO, lerpf(ship_r + 12.0, GameManager.get_effective_magnet_range() * 0.55, g_p), 0.0, TAU, 48, Color(primary_col.r, primary_col.g, primary_col.b, (1.0 - g_p) * 0.15), 1.8, true)


func _draw_railgun_beams() -> void:
	for b: Dictionary in _railgun_beams:
		var age: float = float(b["age"])
		var dur: float = maxf(float(b["duration"]), 0.01)
		var alpha: float = clampf(1.0 - (age / dur), 0.0, 1.0)
		var col: Color = b["color"] as Color
		var w: float = float(b["width"]) * (0.45 + 0.55 * alpha)
		var start_p: Vector2 = b["start"] as Vector2
		var end_p: Vector2 = b["end"] as Vector2
		var pts: PackedVector2Array = b["pts"] as PackedVector2Array
		var mastered: bool = bool(b.get("mastered", false))

		draw_line(start_p, end_p, Color(col.r, col.g, col.b, alpha * 0.30), w * 3.8, true)
		draw_line(start_p, end_p, Color(col.r, col.g, col.b, alpha * 0.68), w * 1.4, true)
		if pts.size() >= 2:
			if mastered:
				draw_polyline(pts, Color(1.90, 1.56, 0.55, alpha * 0.68), maxf(4.2, w * 1.45), true)
				for p_idx: int in range(1, pts.size() - 1, 2):
					draw_circle(pts[p_idx], maxf(2.6, w * 0.55), Color(1.0, 0.96, 0.72, alpha * 0.85))
			draw_polyline(pts, Color(1.0, 0.98, 0.85, alpha * 0.98), maxf(2.0, w * 0.62), true)


func _draw_overdrive_beam(origin: Vector2, forward: Vector2, skin: Dictionary) -> void:
	var end_pos: Vector2 = origin + forward * BEAM_LENGTH
	var pulse_w: float = 1.0 + sin(_time * 48.0) * 0.14
	var outer_col: Color = skin["beam_outer"] as Color
	var mid_col: Color = skin["beam_mid"] as Color
	var core_col: Color = skin["beam_core"] as Color
	var white_col: Color = Color(1.3, 1.3, 1.3, 0.98)

	draw_line(origin, end_pos, outer_col, 86.0 * pulse_w, true)
	draw_line(origin, end_pos, mid_col, 48.0 * pulse_w, true)
	draw_line(origin, end_pos, core_col, 26.0 * pulse_w, true)
	draw_line(origin, end_pos, white_col, 12.0 * pulse_w, true)

	for k: int in range(7):
		var flow: float = fmod(_time * 3.8 + float(k) / 7.0, 1.0)
		var node_pos: Vector2 = origin + forward * (flow * 1350.0)
		var r_node: float = (18.0 + sin(_time * 30.0 + float(k)) * 4.0) * (1.0 - flow * 0.35)
		draw_circle(node_pos, r_node, Color(core_col.r, core_col.g, core_col.b, 0.45 * (1.0 - flow * 0.5)))

	draw_circle(origin, 44.0 * pulse_w, Color(outer_col.r, outer_col.g, outer_col.b, 0.38))
	draw_circle(origin, 24.0 * pulse_w, Color(mid_col.r, mid_col.g, mid_col.b, 0.85))
	draw_circle(origin, 12.0 * pulse_w, Color(1.2, 1.2, 1.2, 1.0))


func _draw_orbital_drones(drone_col: Color, is_cryo: bool) -> void:
	var count: int = GameManager.orbital_drone_count
	draw_arc(Vector2.ZERO, DRONE_ORBIT_RADIUS, 0.0, TAU, 56, Color(drone_col.r, drone_col.g, drone_col.b, 0.14 if is_cryo else 0.09), 1.6, true)

	for i: int in range(count):
		var a: float = _drone_angle + (float(i) / float(count)) * TAU
		var dpos: Vector2 = Vector2(cos(a), sin(a)) * DRONE_ORBIT_RADIUS

		draw_arc(Vector2.ZERO, DRONE_ORBIT_RADIUS, a - 0.42, a, 12, Color(drone_col.r, drone_col.g, drone_col.b, 0.42), 4.2 if is_cryo else 3.8, true)

		var spin: float = _time * (7.0 if is_cryo else 5.0) + float(i)
		var r: float = DRONE_RADIUS * (1.14 if is_cryo else 1.0)
		var pts: PackedVector2Array = PackedVector2Array([
			dpos + Vector2(0.0, -r).rotated(spin),
			dpos + Vector2(r * 0.8, 0.0).rotated(spin),
			dpos + Vector2(0.0, r).rotated(spin),
			dpos + Vector2(-r * 0.8, 0.0).rotated(spin),
		])
		draw_circle(dpos, r * 1.32, Color(drone_col.r, drone_col.g, drone_col.b, 0.26))
		if is_cryo:
			draw_arc(dpos, r * 1.15, 0.0, TAU, 16, Color(0.75, 1.6, 1.8, 0.65), 2.0, true)
		draw_colored_polygon(pts, drone_col)
		draw_circle(dpos, r * 0.36, Color(1.0, 1.0, 1.0, 0.95))
