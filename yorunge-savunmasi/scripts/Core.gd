class_name Core
extends Node2D

signal projectile_fired(pos: Vector2, dir: Vector2, damage: float, is_crit: bool, pierce: int, ricochet: int)
signal frost_nova_emitted(radius: float, slow_factor: float, slow_duration: float, damage: float)
signal drone_impact(world_pos: Vector2, color: Color, is_cryo: bool)
signal beam_impact(world_pos: Vector2, color: Color)

const CORE_RADIUS: float = 54.0
const ORBIT_RADIUS: float = 128.0
const DRONE_ORBIT_RADIUS: float = 196.0
const DRONE_RADIUS: float = 17.0
const AIM_LINE_LENGTH: float = 540.0
const BEAM_LENGTH: float = 1420.0
const BEAM_HALF_WIDTH: float = 36.0
const BEAM_TICK_INTERVAL: float = 0.095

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
var _ship_sprite: Sprite2D
var _visual_ship_tier: int = 1
var _visual_skin_id: String = ""
var _tier_pop_scale: float = 1.0


func _ready() -> void:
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


func _get_ship_orbit_radius() -> float:
	return ORBIT_RADIUS + float(_visual_ship_tier - 1) * 3.0


func _get_ship_nose_offset() -> float:
	return CoreSkinDatabase.get_ship_world_height(_visual_ship_tier) * 0.46


func _refresh_ship_sprite(pop_anim: bool) -> void:
	var target_tier: int = GameManager.get_active_ship_tier()
	var target_skin: String = SaveManager.equipped_skin
	var changed: bool = (target_tier != _visual_ship_tier) or (target_skin != _visual_skin_id) or (_ship_sprite != null and _ship_sprite.texture == null)
	_visual_ship_tier = target_tier
	_visual_skin_id = target_skin
	if _ship_sprite == null:
		return
	if changed:
		var tex: Texture2D = CoreSkinDatabase.get_ship_texture(target_skin, target_tier)
		_ship_sprite.texture = tex
		if pop_anim:
			_tier_pop_scale = 1.34
	_update_ship_sprite_transform()


func _update_ship_sprite_transform() -> void:
	if _ship_sprite == null or _ship_sprite.texture == null:
		return
	var forward: Vector2 = Vector2.RIGHT.rotated(turret_angle)
	var orbit_r: float = _get_ship_orbit_radius()
	_ship_sprite.position = forward * (orbit_r - _recoil)
	_ship_sprite.rotation = turret_angle + PI * 0.5

	var tex_sz: Vector2 = _ship_sprite.texture.get_size()
	var target_h: float = CoreSkinDatabase.get_ship_world_height(_visual_ship_tier)
	var base_scale: float = target_h / maxf(tex_sz.y, 1.0)
	var final_scale: float = base_scale * _tier_pop_scale
	_ship_sprite.scale = Vector2(final_scale, final_scale)

	if GameManager.overdrive_active:
		var od_pulse: float = 1.18 + sin(_time * 36.0) * 0.12
		_ship_sprite.modulate = Color(od_pulse, od_pulse, od_pulse, 1.0)
	elif _muzzle_flash > 0.15:
		var flash_boost: float = 1.0 + _muzzle_flash * 0.14
		_ship_sprite.modulate = Color(flash_boost, flash_boost, flash_boost, 1.0)
	else:
		_ship_sprite.modulate = Color.WHITE


func reset_for_run() -> void:
	_fire_cooldown = 0.12
	_beam_tick_timer = 0.0
	_recoil = 0.0
	_muzzle_flash = 0.0
	_damage_flash = 0.0
	_tier_pop_scale = 1.0
	_drone_hit_cooldowns.clear()
	_frost_timer = 1.6
	_on_stats_updated()
	_refresh_ship_sprite(false)


func set_aim_world_position(world_pos: Vector2) -> void:
	var diff: Vector2 = world_pos - global_position
	if diff.length_squared() > 16.0:
		target_angle = diff.angle()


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
	var drone_speed: float = 2.95 if GameManager.has_cryo_satellites else 2.35
	_drone_angle = fmod(_drone_angle + drone_speed * delta, TAU)

	if GameManager.state == GameManager.GameState.MENU:
		# Graceful live orbit animation in main menu
		target_angle = fmod(_time * 0.78 - PI * 0.5, TAU)
		turret_angle = lerp_angle(turret_angle, target_angle, 1.0 - exp(-10.0 * delta))
		_update_ship_sprite_transform()
		queue_redraw()
		return

	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		_update_ship_sprite_transform()
		queue_redraw()
		return

	# Snappy, responsive single-finger orbit smoothing
	turret_angle = lerp_angle(turret_angle, target_angle, 1.0 - exp(-24.0 * delta))

	# Overdrive Continuous Plasma Beam vs Auto-Fire Turret
	if GameManager.overdrive_active:
		_recoil = 8.0 + sin(_time * 42.0) * 2.5
		_muzzle_flash = 1.0
		_update_overdrive_beam(delta)
	else:
		_fire_cooldown -= delta
		if _fire_cooldown <= 0.0:
			_fire_volley()
			_fire_cooldown = 1.0 / maxf(0.5, GameManager.get_fire_rate())

	# Update Orbital Drones
	if GameManager.orbital_drone_count > 0:
		_update_orbital_drones(delta)

	# Update Frost Nova pulse
	if GameManager.frost_nova_level > 0:
		_frost_timer -= delta
		if _frost_timer <= 0.0:
			_trigger_frost_nova()
			_frost_timer = _frost_interval

	_update_ship_sprite_transform()
	queue_redraw()


func _update_overdrive_beam(delta: float) -> void:
	_beam_tick_timer -= delta
	if _beam_tick_timer > 0.0:
		return
	_beam_tick_timer = BEAM_TICK_INTERVAL

	var forward: Vector2 = Vector2.RIGHT.rotated(turret_angle)
	var beam_start: Vector2 = global_position + forward * (_get_ship_orbit_radius() + _get_ship_nose_offset())
	var tick_base_dmg: float = GameManager.get_damage() * 0.78
	var hit_any: bool = false

	# Sweep all active enemies along the plasma beam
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

	# Sweep Supply Comets too!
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
	var count: int = maxi(1, GameManager.projectile_count)
	var forward: Vector2 = Vector2.RIGHT.rotated(turret_angle)
	var right: Vector2 = Vector2(-forward.y, forward.x)
	var muzzle_origin: Vector2 = global_position + forward * (_get_ship_orbit_radius() + _get_ship_nose_offset())

	var base_dmg: float = GameManager.get_damage()
	var pierce: int = GameManager.pierce_count
	var ricochet: int = GameManager.ricochet_count

	for i: int in range(count):
		var offset_idx: float = float(i) - float(count - 1) * 0.5
		var spawn_pos: Vector2 = muzzle_origin
		var shot_dir: Vector2 = forward

		if count == 2:
			spawn_pos += right * (offset_idx * 17.0)
			shot_dir = forward.rotated(offset_idx * 0.032)
		elif count >= 3:
			var spread_rad: float = deg_to_rad(7.2)
			spawn_pos += right * (offset_idx * 8.0)
			shot_dir = forward.rotated(offset_idx * spread_rad)

		var is_crit: bool = randf() < GameManager.crit_chance
		var final_dmg: float = base_dmg * (GameManager.crit_multiplier if is_crit else 1.0)
		projectile_fired.emit(spawn_pos, shot_dir, final_dmg, is_crit, pierce, ricochet)

	_recoil = 11.0
	_muzzle_flash = 1.0
	AudioManager.play_shoot()


func _update_orbital_drones(delta: float) -> void:
	# Decay per-target cooldowns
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
	if enemies.is_empty() and comets.is_empty():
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
		if enemy.global_position.length() <= nova_radius + enemy.radius:
			enemy.apply_slow(slow_factor, slow_duration)
			var kb_dir: Vector2 = enemy.global_position.normalized()
			enemy.take_damage(nova_dmg, kb_dir, false, 0.75)

	AudioManager.play_frost_nova()
	frost_nova_emitted.emit(nova_radius, slow_factor, slow_duration, nova_dmg)


func _draw() -> void:
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	var primary_col: Color = skin["core_hdr"] as Color
	var orbit_base: Color = skin["orbit_hdr"] as Color
	var aim_col: Color = skin["aim_hdr"] as Color
	var muzzle_col: Color = skin["muzzle_hdr"] as Color
	var drone_base: Color = skin["drone_hdr"] as Color
	var warn_gold: Color = Color(1.5, 1.2, 0.4, 1.0)
	var danger: Color = Color(1.6, 0.25, 0.45, 1.0)
	var cryo_col: Color = Color(0.55, 1.50, 1.75, 1.0)
	var hp_ratio: float = clampf(GameManager.current_hp / maxf(GameManager.max_hp, 1.0), 0.0, 1.0)
	if GameManager.state == GameManager.GameState.MENU:
		hp_ratio = 1.0

	var hp_col: Color = primary_col
	if hp_ratio < 0.28:
		hp_col = danger
	elif hp_ratio < 0.55:
		hp_col = warn_gold

	# Subtle magnet radius ring during gameplay
	if GameManager.state == GameManager.GameState.PLAYING:
		draw_arc(Vector2.ZERO, GameManager.magnet_range, 0.0, TAU, 72, Color(primary_col.r * 0.72, primary_col.g * 0.72, primary_col.b * 0.72, 0.055), 1.8, true)

	# Glowing Orbit Ring
	var orbit_col: Color = Color(1.55, 0.45, 1.0, 0.75) if GameManager.overdrive_active else orbit_base
	draw_arc(Vector2.ZERO, ORBIT_RADIUS, 0.0, TAU, 72, Color(orbit_col.r, orbit_col.g, orbit_col.b, 0.16), 10.0, true)
	draw_arc(Vector2.ZERO, ORBIT_RADIUS, 0.0, TAU, 72, orbit_col, 2.4, true)

	# Rotating orbit accent ticks
	for t_idx: int in range(6):
		var a: float = _time * (1.8 if GameManager.overdrive_active else 0.35) + float(t_idx) * (TAU / 6.0)
		draw_arc(Vector2.ZERO, ORBIT_RADIUS, a, a + 0.14, 6, Color(orbit_col.r, orbit_col.g, orbit_col.b, 0.85), 3.6, true)

	# Core outer atmospheric halo
	var pulse: float = 1.0 + sin(_time * 3.4) * 0.055
	var core_glow_col: Color = hp_col.lerp(danger, _damage_flash)
	draw_circle(Vector2.ZERO, CORE_RADIUS * 1.48 * pulse, Color(core_glow_col.r, core_glow_col.g, core_glow_col.b, 0.12))
	draw_circle(Vector2.ZERO, CORE_RADIUS * 1.20 * pulse, Color(core_glow_col.r, core_glow_col.g, core_glow_col.b, 0.20))

	# Dark planet body
	draw_circle(Vector2.ZERO, CORE_RADIUS, Color(0.05, 0.07, 0.15, 0.98))

	# Rotating inner geometric hexagon tech lattice
	var hex_pts: PackedVector2Array = PackedVector2Array()
	var hex_r: float = CORE_RADIUS * 0.74
	for i: int in range(6):
		var a: float = _time * 0.55 + float(i) * (TAU / 6.0)
		hex_pts.append(Vector2(cos(a), sin(a)) * hex_r)
	hex_pts.append(hex_pts[0])
	draw_polyline(hex_pts, Color(core_glow_col.r, core_glow_col.g, core_glow_col.b, 0.55), 2.4, true)

	# Inner glowing core crystal
	var inner_r: float = CORE_RADIUS * (0.38 + sin(_time * 4.5) * 0.04)
	draw_circle(Vector2.ZERO, inner_r * 1.35, Color(core_glow_col.r, core_glow_col.g, core_glow_col.b, 0.32))
	draw_circle(Vector2.ZERO, inner_r, core_glow_col)
	draw_circle(Vector2.ZERO, inner_r * 0.48, Color(1.0, 1.0, 1.0, 0.92))

	# Embedded radial HP ring around Core perimeter
	draw_arc(Vector2.ZERO, CORE_RADIUS + 4.0, 0.0, TAU, 48, Color(0.12, 0.16, 0.28, 0.75), 5.5, true)
	if hp_ratio > 0.0:
		var start_a: float = -PI * 0.5
		draw_arc(Vector2.ZERO, CORE_RADIUS + 4.0, start_a, start_a + TAU * hp_ratio, 48, core_glow_col, 5.5, true)

	# Frost Nova recharge indicator ring
	if GameManager.frost_nova_level > 0 and GameManager.state == GameManager.GameState.PLAYING:
		var charge: float = clampf(1.0 - (_frost_timer / maxf(_frost_interval, 0.1)), 0.0, 1.0)
		draw_arc(Vector2.ZERO, CORE_RADIUS + 12.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 36, Color(0.45, 1.35, 1.65, 0.65), 2.5, true)

	# Thin Overdrive Energy Ring around Core
	if GameManager.state == GameManager.GameState.PLAYING:
		var od_r: float = CORE_RADIUS + 19.0
		draw_arc(Vector2.ZERO, od_r, 0.0, TAU, 48, Color(0.22, 0.12, 0.26, 0.35), 2.8, true)
		if GameManager.overdrive_active:
			var t_ratio: float = clampf(GameManager.overdrive_time_left / GameManager.OVERDRIVE_DURATION, 0.0, 1.0)
			var active_col: Color = Color(1.75, 0.42, 1.15, 0.98)
			draw_arc(Vector2.ZERO, od_r, -PI * 0.5, -PI * 0.5 + TAU * t_ratio, 48, active_col, 4.4, true)
		else:
			var od_ratio: float = clampf(GameManager.overdrive_charge / GameManager.OVERDRIVE_MAX_CHARGE, 0.0, 1.0)
			if od_ratio > 0.005:
				var ready_pulse: float = 1.0 + (0.35 * sin(_time * 12.0) if od_ratio >= 1.0 else 0.0)
				var od_col: Color = Color(1.65 * ready_pulse, 1.25 * ready_pulse, 0.35, 0.92) if od_ratio >= 1.0 else Color(1.45, 0.32, 0.82, 0.85)
				draw_arc(Vector2.ZERO, od_r, -PI * 0.5, -PI * 0.5 + TAU * od_ratio, 48, od_col, 3.6 if od_ratio >= 1.0 else 2.8, true)

	# Invulnerability shield ring (after Revive)
	if GameManager.invuln_timer > 0.0:
		var shield_alpha: float = 0.55 + sin(_time * 22.0) * 0.3
		draw_arc(Vector2.ZERO, CORE_RADIUS + 26.0, 0.0, TAU, 48, Color(primary_col.r, primary_col.g, primary_col.b, shield_alpha), 4.5, true)

	# Turret position & beam / aim line
	var forward: Vector2 = Vector2.RIGHT.rotated(turret_angle)
	var orbit_r: float = _get_ship_orbit_radius()
	var nose_off: float = _get_ship_nose_offset()
	var turret_pos: Vector2 = forward * (orbit_r - _recoil)

	if GameManager.state == GameManager.GameState.PLAYING:
		if GameManager.overdrive_active:
			_draw_overdrive_beam(turret_pos + forward * nose_off, forward, skin)
		else:
			var aim_start: Vector2 = turret_pos + forward * nose_off
			var segments: int = 12
			for s: int in range(segments):
				var t0: float = float(s) / float(segments)
				var t1: float = float(s + 1) / float(segments)
				var p0: Vector2 = aim_start + forward * (AIM_LINE_LENGTH * t0)
				var p1: Vector2 = aim_start + forward * (AIM_LINE_LENGTH * t1)
				var seg_alpha: float = (1.0 - t0) * 0.32
				draw_line(p0, p1, Color(aim_col.r, aim_col.g, aim_col.b, seg_alpha), 2.0, true)

	# Subtle neon under-glow & muzzle flash for orbiting pixel-art spacecraft
	var turret_col: Color = Color(1.75, 0.45, 1.15, 1.0) if GameManager.overdrive_active else primary_col
	_draw_turret(turret_pos, turret_angle, turret_col, muzzle_col, nose_off)

	# Orbital Drones (upgraded to Cryo Satellites when evolved!)
	if GameManager.orbital_drone_count > 0:
		_draw_orbital_drones(cryo_col if GameManager.has_cryo_satellites else drone_base, GameManager.has_cryo_satellites)


func _draw_overdrive_beam(origin: Vector2, forward: Vector2, skin: Dictionary) -> void:
	var end_pos: Vector2 = origin + forward * BEAM_LENGTH
	var pulse_w: float = 1.0 + sin(_time * 48.0) * 0.14
	var outer_col: Color = skin["beam_outer"] as Color
	var mid_col: Color = skin["beam_mid"] as Color
	var core_col: Color = skin["beam_core"] as Color
	var white_col: Color = Color(1.3, 1.3, 1.3, 0.98)

	# Layered neon plasma laser beam
	draw_line(origin, end_pos, outer_col, 86.0 * pulse_w, true)
	draw_line(origin, end_pos, mid_col, 48.0 * pulse_w, true)
	draw_line(origin, end_pos, core_col, 26.0 * pulse_w, true)
	draw_line(origin, end_pos, white_col, 12.0 * pulse_w, true)

	# Pulsing energy nodes streaming outward along beam
	for k: int in range(7):
		var flow: float = fmod(_time * 3.8 + float(k) / 7.0, 1.0)
		var node_pos: Vector2 = origin + forward * (flow * 1100.0)
		var r_node: float = (18.0 + sin(_time * 30.0 + float(k)) * 4.0) * (1.0 - flow * 0.35)
		draw_circle(node_pos, r_node, Color(core_col.r, core_col.g, core_col.b, 0.45 * (1.0 - flow * 0.5)))

	# Blazing muzzle vortex
	draw_circle(origin, 44.0 * pulse_w, Color(outer_col.r, outer_col.g, outer_col.b, 0.38))
	draw_circle(origin, 24.0 * pulse_w, Color(mid_col.r, mid_col.g, mid_col.b, 0.85))
	draw_circle(origin, 12.0 * pulse_w, Color(1.2, 1.2, 1.2, 1.0))


func _draw_turret(pos: Vector2, angle: float, color: Color, muzzle_col: Color, nose_off: float) -> void:
	# Soft neon thruster & aura beneath the pixel-art ShipSprite (fallback polygon if texture missing)
	if _ship_sprite != null and _ship_sprite.texture != null:
		var aura_r: float = 20.0 + float(_visual_ship_tier) * 3.8
		draw_circle(pos, aura_r, Color(color.r, color.g, color.b, 0.14))
		# Subtle animated rear thruster glow behind the ship
		var rear: Vector2 = pos - Vector2(nose_off * 0.84, 0.0).rotated(angle)
		var thr_pulse: float = 0.75 + 0.25 * sin(_time * 28.0)
		draw_circle(rear, (7.0 + float(_visual_ship_tier) * 1.4) * thr_pulse, Color(color.r, color.g, color.b, 0.34))
		draw_circle(rear, (3.2 + float(_visual_ship_tier) * 0.5) * thr_pulse, Color(1.0, 1.0, 1.0, 0.65))
		# Muzzle flash at front barrel tip
		if _muzzle_flash > 0.05 and not GameManager.overdrive_active:
			var muzzle: Vector2 = pos + Vector2(nose_off, 0.0).rotated(angle)
			draw_circle(muzzle, 16.0 * _muzzle_flash, Color(muzzle_col.r, muzzle_col.g, muzzle_col.b, 0.45 * _muzzle_flash))
			draw_circle(muzzle, 8.0 * _muzzle_flash, Color(1.2, 1.2, 1.2, 0.95 * _muzzle_flash))
		return

	var local_pts: PackedVector2Array = PackedVector2Array([
		Vector2(26.0, 0.0),
		Vector2(-14.0, -18.0),
		Vector2(-7.0, 0.0),
		Vector2(-14.0, 18.0),
	])
	var world_pts: PackedVector2Array = PackedVector2Array()
	var glow_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in local_pts:
		world_pts.append(pos + p.rotated(angle))
		glow_pts.append(pos + (p * 1.26).rotated(angle))

	draw_colored_polygon(glow_pts, Color(color.r, color.g, color.b, 0.28))
	draw_colored_polygon(world_pts, Color(0.06, 0.1, 0.2, 0.96))
	var closed: PackedVector2Array = world_pts.duplicate()
	closed.append(world_pts[0])
	draw_polyline(closed, color, 3.4, true)

	var center_core: Vector2 = pos + Vector2(2.0, 0.0).rotated(angle)
	draw_circle(center_core, 6.2, color)
	draw_circle(center_core, 3.0, Color(1.0, 1.0, 1.0, 0.95))

	if _muzzle_flash > 0.05 and not GameManager.overdrive_active:
		var muzzle: Vector2 = pos + Vector2(26.0, 0.0).rotated(angle)
		draw_circle(muzzle, 15.0 * _muzzle_flash, Color(muzzle_col.r, muzzle_col.g, muzzle_col.b, 0.45 * _muzzle_flash))
		draw_circle(muzzle, 7.5 * _muzzle_flash, Color(1.2, 1.2, 1.2, 0.95 * _muzzle_flash))


func _draw_orbital_drones(drone_col: Color, is_cryo: bool) -> void:
	var count: int = GameManager.orbital_drone_count
	draw_arc(Vector2.ZERO, DRONE_ORBIT_RADIUS, 0.0, TAU, 64, Color(drone_col.r, drone_col.g, drone_col.b, 0.14 if is_cryo else 0.09), 1.8, true)

	for i: int in range(count):
		var a: float = _drone_angle + (float(i) / float(count)) * TAU
		var dpos: Vector2 = Vector2(cos(a), sin(a)) * DRONE_ORBIT_RADIUS

		# Trailing arc behind drone
		draw_arc(Vector2.ZERO, DRONE_ORBIT_RADIUS, a - 0.42, a, 12, Color(drone_col.r, drone_col.g, drone_col.b, 0.42), 4.5 if is_cryo else 4.0, true)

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
