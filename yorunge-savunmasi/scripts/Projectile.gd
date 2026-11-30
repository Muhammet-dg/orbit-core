class_name Projectile
extends Area2D

signal impact_fx_requested(world_pos: Vector2, color: Color, is_crit: bool)
signal ricochet_fx_requested(world_pos: Vector2, color: Color)
signal splash_explosion_requested(world_pos: Vector2, radius: float, color: Color)

const SPEED: float = 1520.0
const MAX_LIFETIME: float = 2.6
const MAX_DISTANCE: float = 2200.0
const RICOCHET_RADIUS: float = 560.0
const MORTAR_SPLASH_RADIUS: float = 132.0
const TRAIL_POINTS: int = 7

var damage: float = 16.0
var is_crit: bool = false
var pierce_left: int = 0
var ricochet_left: int = 0
var is_prismatic: bool = false
var weapon_style: int = CoreSkinDatabase.WeaponStyle.PULSE_BLASTER

var _direction: Vector2 = Vector2.UP
var _spawn_origin: Vector2 = Vector2.ZERO
var _speed: float = SPEED
var _max_lifetime: float = MAX_LIFETIME
var _max_distance: float = MAX_DISTANCE
var _knockback_mult: float = 1.0
var _lifetime: float = 0.0
var _destroyed: bool = false
var _hit_target_ids: Array[int] = []
var _trail: Array[Vector2] = []
var _color: Color = Color(0.0, 1.45, 1.65, 1.0)
var _mastered_trail: bool = false

# Void Glaive boomerang state
var _glaive_returning: bool = false
var _glaive_spin: float = 0.0
var _glaive_curve_sign: float = 1.0
var _glaive_outbound_time: float = 0.52
var _glaive_speed_mult: float = 1.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(spawn_pos: Vector2, dir: Vector2, dmg: float, crit: bool, pierce: int, ricochet: int, style: int = CoreSkinDatabase.WeaponStyle.PULSE_BLASTER) -> void:
	global_position = spawn_pos
	_spawn_origin = spawn_pos
	_direction = dir.normalized()
	rotation = _direction.angle()
	damage = dmg
	is_crit = crit
	pierce_left = pierce
	ricochet_left = ricochet
	weapon_style = style
	is_prismatic = GameManager.has_prism_lance
	_mastered_trail = SaveManager.is_skin_mastered(SaveManager.equipped_skin)

	# Configure per-weapon physics & feel
	_speed = SPEED
	_max_lifetime = MAX_LIFETIME
	_max_distance = MAX_DISTANCE
	_knockback_mult = 1.0
	_glaive_returning = false
	_glaive_spin = 0.0
	_glaive_curve_sign = 1.0 if (randf() > 0.5) else -1.0

	match weapon_style:
		CoreSkinDatabase.WeaponStyle.SOLAR_SCATTER:
			_speed = 1320.0
			_max_lifetime = 0.85
			_max_distance = 920.0
			_knockback_mult = 1.85
		CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
			_speed = 980.0
			_max_lifetime = 2.6
			_max_distance = 1650.0
			_knockback_mult = 0.75
			pierce_left = 8 + pierce
		CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			_speed = 960.0
			_max_lifetime = 2.6
			_max_distance = 2150.0
			_knockback_mult = 1.35

	_glaive_speed_mult = GameManager.get_anomaly_projectile_speed_mult()
	_speed *= _glaive_speed_mult

	if is_prismatic:
		_color = Color(1.55, 0.55, 1.55, 1.0) if not is_crit else Color(1.75, 1.38, 0.45, 1.0)
	else:
		var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
		_color = Color(1.85, 1.48, 0.48, 1.0) if is_crit else (skin["projectile_hdr"] as Color)

	_trail.clear()
	for _i: int in range(TRAIL_POINTS):
		_trail.append(spawn_pos)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	_lifetime += delta

	match weapon_style:
		CoreSkinDatabase.WeaponStyle.SOLAR_SCATTER:
			# Fiery shotgun pellets decelerate slightly over range
			_speed = maxf(540.0, _speed - 620.0 * delta)
			global_position += _direction * _speed * delta
		CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
			_glaive_spin += 20.0 * delta * _glaive_curve_sign
			if not _glaive_returning:
				var out_t: float = clampf(_lifetime / maxf(_glaive_outbound_time, 0.05), 0.0, 1.0)
				var cur_spd: float = lerpf(960.0, 180.0, out_t) * _glaive_speed_mult
				var lateral: Vector2 = Vector2(-_direction.y, _direction.x) * _glaive_curve_sign
				global_position += (_direction * cur_spd + lateral * (120.0 * sin(out_t * PI))) * delta
				if _lifetime >= _glaive_outbound_time:
					_glaive_returning = true
					_hit_target_ids.clear()  # Slice enemies a second time on return sweep!
			else:
				var to_ship: Vector2 = GameManager.player_position - global_position
				var dist_ship: float = to_ship.length()
				if dist_ship <= 48.0:
					_destroyed = true
					queue_free()
					return
				var ret_dir: Vector2 = to_ship / maxf(dist_ship, 0.001)
				var ret_time: float = maxf(0.0, _lifetime - _glaive_outbound_time)
				var ret_spd: float = minf(1320.0 * _glaive_speed_mult, (460.0 + ret_time * 1350.0) * _glaive_speed_mult)
				var curve_side: Vector2 = Vector2(-ret_dir.y, ret_dir.x) * (-_glaive_curve_sign)
				var curve_fade: float = clampf(1.0 - ret_time * 1.4, 0.0, 1.0)
				_direction = (ret_dir + curve_side * (0.34 * curve_fade)).normalized()
				global_position += _direction * ret_spd * delta
				rotation = _direction.angle()
		_:
			global_position += _direction * _speed * delta

	if is_prismatic:
		var hue: float = fmod(_lifetime * 2.4 + global_position.length() * 0.0008, 1.0)
		var prism: Color = Color.from_hsv(hue, 0.82, 1.0)
		_color = Color(prism.r * 1.55, prism.g * 1.55, prism.b * 1.55, 1.0)

	_trail.push_front(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.pop_back()

	if _lifetime >= _max_lifetime or global_position.distance_to(_spawn_origin) > _max_distance or absf(global_position.y) > 1450.0 or absf(global_position.x) > 1050.0:
		_destroyed = true
		queue_free()
		return

	queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	if _destroyed:
		return

	if area is SupplyComet:
		var comet: SupplyComet = area as SupplyComet
		if not comet.is_alive():
			return
		var comet_id: int = comet.get_instance_id()
		if _hit_target_ids.has(comet_id):
			return
		_hit_target_ids.append(comet_id)
		comet.take_damage(damage, is_crit)
		if weapon_style == CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			_trigger_mortar_splash(comet_id)
		impact_fx_requested.emit(global_position, Color(1.65, 1.32, 0.35, 1.0), is_crit)
		if is_crit:
			AudioManager.play_crit()
		else:
			AudioManager.play_hit()
		_handle_post_hit()
		return

	if area is CrystalMeteor:
		var meteor: CrystalMeteor = area as CrystalMeteor
		if not meteor.is_alive():
			return
		var meteor_id: int = meteor.get_instance_id()
		if _hit_target_ids.has(meteor_id):
			return
		_hit_target_ids.append(meteor_id)
		meteor.take_damage(damage, is_crit)
		if weapon_style == CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			_trigger_mortar_splash(meteor_id)
		impact_fx_requested.emit(global_position, Color(0.25, 1.52, 1.75, 1.0), is_crit)
		if is_crit:
			AudioManager.play_crit()
		else:
			AudioManager.play_hit()
		_handle_post_hit()
		return

	if not (area is Enemy):
		return

	var enemy: Enemy = area as Enemy
	if not enemy.is_alive():
		return
	var enemy_id: int = enemy.get_instance_id()
	if _hit_target_ids.has(enemy_id):
		return
	_hit_target_ids.append(enemy_id)

	enemy.take_damage(damage, _direction, is_crit, _knockback_mult)
	if weapon_style == CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
		_trigger_mortar_splash(enemy_id)
	impact_fx_requested.emit(global_position, _color, is_crit)

	if is_crit:
		AudioManager.play_crit()
		GameManager.request_hitstop(0.38, 0.028)
		GameManager.request_shake(5.5, 0.09)
	else:
		AudioManager.play_hit()

	_handle_post_hit()


func _trigger_mortar_splash(direct_target_id: int) -> void:
	var splash_dmg: float = damage * 0.65
	var splash_r_sq: float = MORTAR_SPLASH_RADIUS * MORTAR_SPLASH_RADIUS
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Enemy):
			continue
		var other: Enemy = node as Enemy
		if not other.is_alive() or other.get_instance_id() == direct_target_id:
			continue
		if global_position.distance_squared_to(other.global_position) <= splash_r_sq:
			var push_dir: Vector2 = (other.global_position - global_position).normalized()
			if push_dir == Vector2.ZERO:
				push_dir = _direction
			other.take_damage(splash_dmg, push_dir, false, 0.9)
	for m_node: Node in get_tree().get_nodes_in_group("meteors"):
		if not (m_node is CrystalMeteor):
			continue
		var meteor: CrystalMeteor = m_node as CrystalMeteor
		if not meteor.is_alive() or meteor.get_instance_id() == direct_target_id:
			continue
		if global_position.distance_squared_to(meteor.global_position) <= splash_r_sq:
			meteor.take_damage(splash_dmg, false)
	splash_explosion_requested.emit(global_position, MORTAR_SPLASH_RADIUS, _color)
	AudioManager.play_sfx("explosion", -9.5, 1.15, 1.35, 65)


func _handle_post_hit() -> void:
	if weapon_style == CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
		# Redirect toward a nearby enemy when Ricochet / Storm Chain is active on outbound throw
		if ricochet_left > 0 and not _glaive_returning:
			var next_glaive_target: Enemy = _find_ricochet_target()
			if next_glaive_target != null:
				ricochet_left -= 1
				_direction = (next_glaive_target.global_position - global_position).normalized()
				rotation = _direction.angle()
				_glaive_outbound_time = minf(_max_lifetime - 0.55, maxf(_glaive_outbound_time, _lifetime + 0.34))
				if GameManager.has_storm_chain:
					if not is_crit:
						is_crit = true
						damage *= GameManager.crit_multiplier
					else:
						damage *= 1.20
					_color = Color(1.85, 1.45, 0.45, 1.0)
				ricochet_fx_requested.emit(global_position, _color)
				AudioManager.play_sfx("ui_click", -8.0, 1.25, 1.45, 35)
				return
		# Glaive naturally slices through enemies on outbound & return sweeps!
		if pierce_left > 0:
			pierce_left -= 1
			return
		# If out of pierce, start returning early if still outbound
		if not _glaive_returning:
			_glaive_returning = true
			_glaive_outbound_time = _lifetime
			_hit_target_ids.clear()
			return
		_destroyed = true
		queue_free()
		return

	if pierce_left > 0:
		pierce_left -= 1
		return

	if ricochet_left > 0:
		var next_target: Enemy = _find_ricochet_target()
		if next_target != null:
			ricochet_left -= 1
			_direction = (next_target.global_position - global_position).normalized()
			rotation = _direction.angle()
			_lifetime = maxf(0.0, _lifetime - 0.6)
			if GameManager.has_storm_chain:
				if not is_crit:
					is_crit = true
					damage *= GameManager.crit_multiplier
				else:
					damage *= 1.20
				_color = Color(1.85, 1.45, 0.45, 1.0)
			else:
				_color = Color(1.45, 0.65, 1.75, 1.0) if not is_crit else Color(1.8, 1.4, 0.45, 1.0)
			ricochet_fx_requested.emit(global_position, _color)
			AudioManager.play_sfx("ui_click", -8.0, 1.25, 1.45, 35)
			return

	_destroyed = true
	queue_free()


func _find_ricochet_target() -> Enemy:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var best_enemy: Enemy = null
	var best_dist_sq: float = RICOCHET_RADIUS * RICOCHET_RADIUS

	for node: Node in enemies:
		if not (node is Enemy):
			continue
		var candidate: Enemy = node as Enemy
		if not candidate.is_alive():
			continue
		if _hit_target_ids.has(candidate.get_instance_id()):
			continue
		var dist_sq: float = global_position.distance_squared_to(candidate.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best_enemy = candidate

	return best_enemy


func _draw() -> void:
	match weapon_style:
		CoreSkinDatabase.WeaponStyle.SOLAR_SCATTER:
			_draw_solar_pellet()
		CoreSkinDatabase.WeaponStyle.VOID_GLAIVE:
			_draw_void_glaive()
		CoreSkinDatabase.WeaponStyle.BIO_MORTAR:
			_draw_bio_mortar()
		_:
			_draw_pulse_laser()


func _draw_pulse_laser() -> void:
	var core_len: float = 29.0 if is_prismatic else (24.0 if is_crit else 19.0)
	var core_w: float = 7.4 if is_prismatic else (6.5 if is_crit else 4.8)

	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			draw_line(p1, p2, Color(_color.r, _color.g, _color.b, t * 0.58), core_w * 1.45 * t, true)
			if _mastered_trail:
				draw_line(p1, p2, Color(1.65, 1.38, 0.55, t * 0.42), core_w * 0.65 * t, true)

	draw_line(Vector2(-core_len * 0.7, 0.0), Vector2(core_len * 0.6, 0.0), Color(_color.r, _color.g, _color.b, 0.34), core_w * 3.1, true)
	draw_line(Vector2(-core_len * 0.55, 0.0), Vector2(core_len * 0.55, 0.0), _color, core_w * 1.35, true)
	draw_line(Vector2(-core_len * 0.35, 0.0), Vector2(core_len * 0.45, 0.0), Color(1.0, 1.0, 1.0, 0.98), core_w * 0.55, true)
	draw_circle(Vector2(core_len * 0.45, 0.0), core_w * 0.65, Color(1.0, 1.0, 1.0, 0.95))


func _draw_solar_pellet() -> void:
	var fade: float = clampf(1.0 - (_lifetime / maxf(_max_lifetime, 0.1)) * 0.35, 0.45, 1.0)
	var r: float = (9.5 if is_crit else 7.6) * fade

	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = (1.0 - float(i) / float(_trail.size())) * fade
			draw_line(p1, p2, Color(_color.r, _color.g * 0.75, _color.b * 0.5, t * 0.62), r * 1.35 * t, true)
			if _mastered_trail:
				draw_line(p1, p2, Color(1.78, 1.48, 0.56, t * 0.54), r * 0.62 * t, true)

	# Fiery teardrop shotgun plasma shard
	draw_circle(Vector2.ZERO, r * 1.85, Color(_color.r, _color.g * 0.65, _color.b * 0.3, 0.28 * fade))
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(r * 1.55, 0.0),
		Vector2(0.0, -r * 0.95),
		Vector2(-r * 1.65, 0.0),
		Vector2(0.0, r * 0.95),
	])
	draw_colored_polygon(pts, _color)
	draw_circle(Vector2(r * 0.2, 0.0), r * 0.52, Color(1.0, 0.96, 0.82, 0.96))


func _draw_void_glaive() -> void:
	var r: float = 22.0 if is_crit else 18.5

	# Curved ribbon trail
	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			draw_line(p1, p2, Color(_color.r, _color.g, _color.b, t * 0.48), r * 0.95 * t, true)
			if _mastered_trail:
				draw_line(p1, p2, Color(1.74, 1.44, 0.54, t * 0.48), r * 0.42 * t, true)

	# Outer spinning crescent energy halo
	draw_circle(Vector2.ZERO, r * 1.38, Color(_color.r, _color.g, _color.b, 0.22))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(_color.r, _color.g, _color.b, 0.72), 3.4, true)

	# 4-blade rotating void chakram
	for k: int in range(4):
		var a: float = _glaive_spin + float(k) * (PI * 0.5)
		var blade: PackedVector2Array = PackedVector2Array([
			Vector2(cos(a), sin(a)) * (r * 0.35),
			Vector2(cos(a + 0.35), sin(a + 0.35)) * (r * 1.18),
			Vector2(cos(a + 0.72), sin(a + 0.72)) * (r * 0.82),
		])
		draw_colored_polygon(blade, _color)
		draw_arc(Vector2.ZERO, r * 1.06, a + 0.15, a + 0.78, 6, Color(1.0, 0.85, 1.0, 0.92), 2.4, true)

	# Dark singularity eye + white core ring
	draw_circle(Vector2.ZERO, r * 0.36, Color(0.05, 0.02, 0.12, 0.98))
	draw_arc(Vector2.ZERO, r * 0.38, 0.0, TAU, 16, Color(1.0, 0.92, 1.0, 0.96), 2.2, true)


func _draw_bio_mortar() -> void:
	var pulse: float = 1.0 + sin(_lifetime * 22.0) * 0.14
	var r: float = (14.5 if is_crit else 12.0) * pulse

	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			draw_line(p1, p2, Color(_color.r, _color.g, _color.b, t * 0.55), r * 1.25 * t, true)
			if _mastered_trail:
				draw_line(p1, p2, Color(1.74, 1.45, 0.54, t * 0.52), r * 0.56 * t, true)

	# Pulsing emerald bio-plasma sphere
	draw_circle(Vector2.ZERO, r * 1.75, Color(_color.r, _color.g, _color.b, 0.24))
	draw_circle(Vector2.ZERO, r, _color)
	draw_arc(Vector2.ZERO, r * 1.18, _lifetime * 8.0, _lifetime * 8.0 + PI * 1.2, 14, Color(0.85, 1.0, 0.92, 0.88), 2.4, true)
	draw_circle(Vector2.ZERO, r * 0.46, Color(1.0, 1.0, 1.0, 0.96))
