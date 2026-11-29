class_name Enemy
extends Area2D

enum EnemyType {
	SWARM,
	TANK,
	SPLITTER,
	ORBITER,
	BOSS,
	MINI_SPLITTER,
}

signal died(enemy: Enemy)
signal damaged(enemy: Enemy, amount: float, is_crit: bool, hit_pos: Vector2)
signal boss_hp_changed(current_hp: float, max_hp: float)
signal boss_minion_requested(spawn_pos: Vector2)
signal armor_shattered(world_pos: Vector2, color: Color)

const CORE_COLLISION_RADIUS: float = 34.0

var enemy_type: EnemyType = EnemyType.SWARM
var max_hp: float = 20.0
var hp: float = 20.0
var move_speed: float = 160.0
var contact_damage: float = 10.0
var crystal_drop: int = 1
var score_value: int = 25
var radius: float = 22.0
var base_color: Color = Color("#FF2E88")
var wave_level: int = 1

var _alive: bool = true
var _age: float = 0.0
var _hit_flash_timer: float = 0.0
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _visual_angle: float = 0.0
var _spin_dir: float = 1.0
var _weave_phase: float = 0.0
var _weave_freq: float = 4.2
var _boss_orbit_dir: float = 1.0
var _boss_armor_angle: float = 0.0
var _boss_armor_segments: int = 4
var _boss_minion_timer: float = 3.2
var _boss_hit_cooldown: float = 0.0
var _scale_pop: float = 0.25

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("enemies")
	_weave_phase = randf() * TAU
	_spin_dir = 1.0 if randf() > 0.5 else -1.0
	_boss_orbit_dir = 1.0 if randf() > 0.5 else -1.0


func setup(type: EnemyType, wave: int, spawn_pos: Vector2, initial_impulse: Vector2 = Vector2.ZERO) -> void:
	enemy_type = type
	wave_level = maxi(1, wave)
	global_position = spawn_pos
	_knockback_vel = initial_impulse
	_alive = true
	_age = 0.0
	_scale_pop = 0.2

	var hp_scale: float = 1.0 + float(wave_level - 1) * 0.26 + pow(maxf(0.0, float(wave_level - 1)), 1.32) * 0.045
	var spd_scale: float = minf(1.62, 1.0 + float(wave_level - 1) * 0.032) * GameManager.get_mutator_enemy_speed_mult()

	match enemy_type:
		EnemyType.SWARM:
			radius = 22.0
			max_hp = 18.0 * hp_scale
			move_speed = 178.0 * spd_scale
			contact_damage = 10.0
			crystal_drop = 1
			score_value = 25
			base_color = Color("#FF2E88")
		EnemyType.TANK:
			radius = 39.0
			max_hp = 92.0 * hp_scale
			move_speed = 76.0 * spd_scale
			contact_damage = 22.0
			crystal_drop = 5
			score_value = 90
			base_color = Color("#FF8A1E")
		EnemyType.SPLITTER:
			radius = 29.0
			max_hp = 42.0 * hp_scale
			move_speed = 126.0 * spd_scale
			contact_damage = 14.0
			crystal_drop = 2
			score_value = 55
			base_color = Color("#B84DFF")
		EnemyType.MINI_SPLITTER:
			radius = 16.0
			max_hp = 14.0 * hp_scale
			move_speed = 216.0 * spd_scale
			contact_damage = 8.0
			crystal_drop = 1
			score_value = 20
			base_color = Color("#E187FF")
		EnemyType.ORBITER:
			radius = 26.0
			max_hp = 36.0 * hp_scale
			move_speed = 142.0 * spd_scale
			contact_damage = 13.0
			crystal_drop = 2
			score_value = 65
			base_color = Color("#FFE14D")
		EnemyType.BOSS:
			radius = 74.0
			var boss_interval: float = float(maxi(2, GameManager.get_mutator_boss_interval()))
			var boss_tier: int = maxi(1, int(ceil(float(wave_level) / boss_interval)))
			max_hp = (440.0 + float(boss_tier - 1) * 320.0) * (1.0 + float(wave_level - 1) * 0.14)
			move_speed = 62.0 * minf(1.35, spd_scale)
			contact_damage = 24.0
			crystal_drop = 24 + boss_tier * 8
			score_value = 550 * boss_tier
			base_color = Color("#FF2E63")
			_boss_armor_segments = 4
			_boss_minion_timer = 3.0

	hp = max_hp

	# Duplicate shape so each enemy has its own exact radius
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius + 4.0
	_collision_shape.shape = circle

	_visual_angle = PI * 0.5
	if enemy_type == EnemyType.BOSS:
		boss_hp_changed.emit(hp, max_hp)
	queue_redraw()


func is_alive() -> bool:
	return _alive


func is_boss() -> bool:
	return enemy_type == EnemyType.BOSS


func _physics_process(delta: float) -> void:
	if not _alive:
		return

	_age += delta
	_scale_pop = lerpf(_scale_pop, 1.0, 1.0 - exp(-14.0 * delta))

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)

	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_factor = 1.0

	if _boss_hit_cooldown > 0.0:
		_boss_hit_cooldown = maxf(0.0, _boss_hit_cooldown - delta)

	var vis_size: Vector2 = get_viewport().get_visible_rect().size
	if vis_size.x <= 10.0 or vis_size.y <= 10.0:
		vis_size = Vector2(1080.0, 1920.0)
	var half_w: float = vis_size.x * 0.5
	var half_h: float = vis_size.y * 0.5

	var player_pos: Vector2 = GameManager.player_position
	var effective_speed: float = move_speed * _slow_factor
	var desired_vel: Vector2 = Vector2.DOWN * effective_speed

	match enemy_type:
		EnemyType.SWARM, EnemyType.MINI_SPLITTER:
			var steer_x: float = clampf((player_pos.x - global_position.x) * 0.0022, -0.58, 0.58)
			desired_vel = Vector2(steer_x, 1.0).normalized() * effective_speed
			_visual_angle = desired_vel.angle()
		EnemyType.TANK:
			var drift_x: float = clampf((player_pos.x - global_position.x) * 0.00075, -0.22, 0.22)
			desired_vel = Vector2(drift_x, 1.0).normalized() * effective_speed
			_visual_angle += 0.65 * _spin_dir * delta
		EnemyType.SPLITTER:
			var sp_x: float = clampf((player_pos.x - global_position.x) * 0.0014, -0.38, 0.38)
			desired_vel = Vector2(sp_x, 1.0).normalized() * effective_speed
			_visual_angle += 1.65 * _spin_dir * delta
		EnemyType.ORBITER:
			var sway: float = cos(_age * _weave_freq + _weave_phase) * 1.12
			desired_vel = Vector2(sway, 0.90).normalized() * effective_speed
			_visual_angle += 2.3 * _spin_dir * delta
		EnemyType.BOSS:
			_boss_armor_angle += 1.45 * _boss_orbit_dir * delta
			_visual_angle -= 0.45 * _boss_orbit_dir * delta
			var patrol_y: float = -half_h * 0.44 + sin(_age * 1.4) * 36.0
			var patrol_limit_x: float = half_w * 0.62
			if global_position.y < patrol_y - 24.0:
				desired_vel = Vector2(0.0, 1.0) * (effective_speed * 2.15)
			else:
				if global_position.x > patrol_limit_x:
					_boss_orbit_dir = -1.0
				elif global_position.x < -patrol_limit_x:
					_boss_orbit_dir = 1.0
				var dy: float = clampf((patrol_y - global_position.y) * 2.0, -90.0, 90.0)
				desired_vel = Vector2(_boss_orbit_dir * (effective_speed * 2.25), dy)

			_boss_minion_timer -= delta
			if _boss_minion_timer <= 0.0:
				_boss_minion_timer = maxf(3.2, 4.8 - float(wave_level) * 0.06)
				_spawn_boss_minions()

	_knockback_vel *= exp(-9.5 * delta)
	global_position += (desired_vel + _knockback_vel) * delta

	# Keep enemies cleanly inside horizontal screen margins
	var side_pad: float = radius + 22.0
	if global_position.x < -half_w + side_pad:
		global_position.x = -half_w + side_pad
		if _knockback_vel.x < 0.0:
			_knockback_vel.x = 0.0
	elif global_position.x > half_w - side_pad:
		global_position.x = half_w - side_pad
		if _knockback_vel.x > 0.0:
			_knockback_vel.x = 0.0

	# Player spacecraft collision check
	var impact_dist: float = CORE_COLLISION_RADIUS + radius * 0.78
	if global_position.distance_to(player_pos) <= impact_dist:
		_on_hit_core()
		return

	# Bottom defense-line breach check (non-boss enemies flying past bottom edge)
	if enemy_type != EnemyType.BOSS and global_position.y > half_h + radius + 64.0:
		GameManager.damage_core(contact_damage * 0.5)
		_alive = false
		died.emit(self)
		queue_free()
		return

	queue_redraw()


func _spawn_boss_minions() -> void:
	for side: float in [-1.0, 1.0]:
		var spawn_pos: Vector2 = global_position + Vector2(side * (radius + 32.0), radius * 0.45)
		boss_minion_requested.emit(spawn_pos)


func _on_hit_core() -> void:
	if not _alive:
		return
	if enemy_type == EnemyType.BOSS:
		if _boss_hit_cooldown <= 0.0:
			GameManager.damage_core(contact_damage)
			_boss_hit_cooldown = 1.05
			var push_dir: Vector2 = (global_position - GameManager.player_position).normalized()
			if push_dir == Vector2.ZERO:
				push_dir = Vector2.UP
			_knockback_vel = push_dir * 380.0
		return

	GameManager.damage_core(contact_damage)
	_alive = false
	died.emit(self)
	queue_free()


func take_damage(amount: float, knockback_dir: Vector2, is_crit: bool, knockback_mult: float = 1.0) -> void:
	if not _alive:
		return

	var prev_ratio: float = hp / maxf(max_hp, 1.0)
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = 0.06

	var kb_resistance: float = 1.0
	match enemy_type:
		EnemyType.TANK:
			kb_resistance = 0.35
		EnemyType.BOSS:
			kb_resistance = 0.08
		EnemyType.SPLITTER:
			kb_resistance = 0.72
		_:
			kb_resistance = 1.0

	var kb_force: float = (210.0 if is_crit else 135.0) * kb_resistance * knockback_mult
	_knockback_vel += knockback_dir.normalized() * kb_force

	damaged.emit(self, amount, is_crit, global_position)

	if enemy_type == EnemyType.BOSS:
		boss_hp_changed.emit(hp, max_hp)
		var new_ratio: float = hp / maxf(max_hp, 1.0)
		var new_segments: int = int(ceil(new_ratio * 4.0))
		if new_segments < _boss_armor_segments and new_segments >= 0 and prev_ratio > new_ratio:
			_boss_armor_segments = new_segments
			armor_shattered.emit(global_position, Color("#FFD166"))
			AudioManager.play_explosion(false)
			GameManager.request_shake(12.0, 0.22)

	if hp <= 0.0:
		_die()


func apply_slow(slow_multiplier: float, duration: float) -> void:
	if not _alive:
		return
	var resist: float = 0.7 if enemy_type == EnemyType.BOSS else 1.0
	var target_factor: float = lerpf(1.0, slow_multiplier, resist)
	_slow_factor = minf(_slow_factor, target_factor)
	_slow_timer = maxf(_slow_timer, duration * resist)


func apply_pushback(impulse: Vector2) -> void:
	if not _alive:
		return
	var scale_factor: float = 0.55 if enemy_type == EnemyType.BOSS else 1.0
	_knockback_vel += impulse * scale_factor


func _die() -> void:
	if not _alive:
		return
	_alive = false
	GameManager.register_enemy_kill(score_value)
	died.emit(self)
	queue_free()


func _draw() -> void:
	var r: float = radius * _scale_pop
	var is_flashing: bool = _hit_flash_timer > 0.0
	var is_slowed: bool = _slow_timer > 0.0

	var main_col: Color = Color(2.3, 2.3, 2.3, 1.0) if is_flashing else Color(base_color.r * 1.35, base_color.g * 1.35, base_color.b * 1.35, 1.0)
	if is_slowed and not is_flashing:
		main_col = main_col.lerp(Color(0.45, 1.35, 1.65, 1.0), 0.55)

	# Rich enemy-tinted dark body fill so hostile silhouettes pop sharply off dark space
	var tinted_fill: Color = Color(
		lerpf(0.07, base_color.r, 0.24),
		lerpf(0.07, base_color.g, 0.24),
		lerpf(0.13, base_color.b, 0.24),
		0.96
	)
	var fill_col: Color = Color(2.2, 2.2, 2.2, 1.0) if is_flashing else tinted_fill
	var pts: PackedVector2Array = _build_shape_points(r)

	# Layered outer threat halo + soft silhouette separation
	var wide_aura_pts: PackedVector2Array = PackedVector2Array()
	var aura_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		wide_aura_pts.append(p * 1.38)
		aura_pts.append(p * 1.18)
	draw_colored_polygon(wide_aura_pts, Color(main_col.r, main_col.g, main_col.b, 0.14))
	draw_colored_polygon(aura_pts, Color(main_col.r, main_col.g, main_col.b, 0.28))

	# Body fill + high-visibility neon border
	draw_colored_polygon(pts, fill_col)
	var closed_pts: PackedVector2Array = pts.duplicate()
	closed_pts.append(pts[0])
	draw_polyline(closed_pts, main_col, 4.8 if enemy_type == EnemyType.BOSS else 3.8, true)

	# Inner glowing geometric core + hot center glint for instant threat readability
	var inner_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		inner_pts.append(p * 0.48)
	draw_colored_polygon(inner_pts, Color(main_col.r, main_col.g, main_col.b, 0.92))
	draw_circle(Vector2.ZERO, maxf(2.6, r * 0.16), Color(1.0, 1.0, 1.0, 0.85))

	# Frost ring overlay when slowed
	if is_slowed and not is_flashing:
		draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 24, Color(0.45, 0.96, 1.0, 0.72), 2.5, true)

	# Boss rotating orbital armor plates & minion summon telegraph
	if enemy_type == EnemyType.BOSS:
		_draw_boss_details(r, is_flashing)

	# Compact HP bar under damaged regular enemies with crisp contrast border
	if enemy_type != EnemyType.BOSS and hp < max_hp and hp > 0.0:
		var bar_w: float = maxf(34.0, r * 1.72)
		var bar_h: float = 5.5
		var y_off: float = r + 11.0
		var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		var bg_rect: Rect2 = Rect2(-bar_w * 0.5, y_off, bar_w, bar_h)
		draw_rect(bg_rect.grow(1.2), Color(0.02, 0.03, 0.07, 0.92), true)
		draw_rect(bg_rect, Color(0.10, 0.13, 0.22, 0.90), true)
		draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w * ratio, bar_h), main_col, true)


func _draw_boss_details(r: float, is_flashing: bool) -> void:
	var armor_col: Color = Color(2.2, 2.2, 2.2, 1.0) if is_flashing else Color(1.55, 1.25, 0.42, 1.0)
	var orbit_r: float = r + 20.0
	var arc_span: float = 0.82
	for i: int in range(_boss_armor_segments):
		var start_a: float = _boss_armor_angle + float(i) * (TAU * 0.25)
		draw_arc(Vector2.ZERO, orbit_r, start_a, start_a + arc_span, 12, Color(armor_col.r, armor_col.g, armor_col.b, 0.28), 11.0, true)
		draw_arc(Vector2.ZERO, orbit_r, start_a, start_a + arc_span, 12, armor_col, 4.5, true)

	# Summon charge pulse right before spawning minions
	if _boss_minion_timer < 0.85:
		var t: float = 1.0 - (_boss_minion_timer / 0.85)
		draw_arc(Vector2.ZERO, r * (1.0 + t * 0.65), 0.0, TAU, 36, Color(1.4, 0.25, 0.65, 0.85 * (1.0 - t * 0.4)), 3.2, true)


func _build_shape_points(r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	match enemy_type:
		EnemyType.SWARM:
			# Sleek arrowhead triangle pointing toward Core
			pts.append(Vector2(r * 1.25, 0.0).rotated(_visual_angle))
			pts.append(Vector2(-r * 0.9, -r * 0.88).rotated(_visual_angle))
			pts.append(Vector2(-r * 0.52, 0.0).rotated(_visual_angle))
			pts.append(Vector2(-r * 0.9, r * 0.88).rotated(_visual_angle))
		EnemyType.TANK:
			pts = _regular_polygon(6, r, _visual_angle)
		EnemyType.SPLITTER, EnemyType.MINI_SPLITTER:
			pts.append(Vector2(0.0, -r * 1.25).rotated(_visual_angle))
			pts.append(Vector2(r * 0.85, 0.0).rotated(_visual_angle))
			pts.append(Vector2(0.0, r * 1.25).rotated(_visual_angle))
			pts.append(Vector2(-r * 0.85, 0.0).rotated(_visual_angle))
		EnemyType.ORBITER:
			pts = _regular_polygon(5, r, _visual_angle)
		EnemyType.BOSS:
			pts = _regular_polygon(8, r, _visual_angle)
	return pts


func _regular_polygon(sides: int, r: float, angle_offset: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var a: float = angle_offset + (float(i) / float(sides)) * TAU
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
