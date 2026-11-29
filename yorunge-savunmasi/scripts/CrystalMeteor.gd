class_name CrystalMeteor
extends Area2D

signal destroyed(world_pos: Vector2, wave: int)
signal damaged(amount: float, is_crit: bool, hit_pos: Vector2)

const RADIUS: float = 26.0
const TRAIL_POINTS: int = 12

var max_hp: float = 30.0
var hp: float = 30.0
var radius: float = RADIUS
var wave_level: int = 4

var _velocity: Vector2 = Vector2.RIGHT
var _alive: bool = true
var _age: float = 0.0
var _spin: float = 0.0
var _spin_speed: float = 3.2
var _hit_flash: float = 0.0
var _trail: Array[Vector2] = []
var _exit_limit_sq: float = 1850.0 * 1850.0
var _shape_radii: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	add_to_group("meteors")


func setup(wave: int, viewport_size: Vector2, lane_seed: int = 0) -> void:
	wave_level = maxi(1, wave)
	var hp_scale: float = 1.0 + float(wave_level - 1) * 0.22
	max_hp = 24.0 * hp_scale
	hp = max_hp
	_alive = true
	_age = 0.0
	_spin = randf() * TAU
	_spin_speed = randf_range(2.6, 4.4) * (1.0 if randf() > 0.5 else -1.0)

	# Generate convex 7-sided rocky crystal asteroid profile
	_shape_radii.clear()
	for i: int in range(7):
		_shape_radii.append(RADIUS * randf_range(0.84, 1.12))

	# Diagonal tangent flyby across the arena (never collides with Core)
	var half_w: float = maxf(480.0, viewport_size.x * 0.5)
	var half_h: float = maxf(800.0, viewport_size.y * 0.5)
	var tangent_dist: float = randf_range(240.0, minf(440.0, half_w - 65.0))
	var base_angle: float = float(lane_seed) * 1.18 + randf_range(-0.35, 0.35)
	var normal_dir: Vector2 = Vector2(cos(base_angle), sin(base_angle))
	var tangent_sign: float = 1.0 if (lane_seed % 2 == 0) else -1.0
	var travel_dir: Vector2 = Vector2(-normal_dir.y, normal_dir.x) * tangent_sign

	var start_dist: float = maxf(half_w, half_h) + 150.0
	var closest_point: Vector2 = normal_dir * tangent_dist
	global_position = closest_point - travel_dir * start_dist
	_velocity = travel_dir * randf_range(285.0, 355.0)
	_exit_limit_sq = (start_dist + 240.0) * (start_dist + 240.0)

	_trail.clear()
	for _i: int in range(TRAIL_POINTS):
		_trail.append(global_position)
	queue_redraw()


func is_alive() -> bool:
	return _alive


func take_damage(amount: float, is_crit: bool) -> void:
	if not _alive:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.06
	damaged.emit(amount, is_crit, global_position)
	if hp <= 0.0:
		_alive = false
		GameManager.add_score(90 * maxi(1, int(wave_level / 2)))
		destroyed.emit(global_position, wave_level)
		queue_free()


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_age += delta
	_spin += _spin_speed * delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)

	global_position += _velocity * delta
	_trail.push_front(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.pop_back()

	if _age > 1.5 and global_position.length_squared() > _exit_limit_sq:
		_alive = false
		queue_free()
		return

	queue_redraw()


func _draw() -> void:
	var is_flashing: bool = _hit_flash > 0.0
	var crystal_col: Color = Color(0.25, 1.52, 1.75, 1.0)
	var amber_col: Color = Color(1.65, 1.18, 0.35, 1.0)
	var rim_col: Color = Color(2.3, 2.3, 2.3, 1.0) if is_flashing else crystal_col

	# Fiery stardust meteor tail
	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			draw_line(p1, p2, Color(amber_col.r, amber_col.g * 0.72, amber_col.b * 0.4, t * 0.44), RADIUS * 1.1 * t, true)
			draw_line(p1, p2, Color(crystal_col.r, crystal_col.g, crystal_col.b, t * 0.56), RADIUS * 0.48 * t, true)

	# Outer atmospheric glow
	draw_circle(Vector2.ZERO, RADIUS * 1.48, Color(crystal_col.r, crystal_col.g, crystal_col.b, 0.16))
	draw_circle(Vector2.ZERO, RADIUS * 1.15, Color(amber_col.r, amber_col.g, amber_col.b, 0.18))

	# Convex 7-sided rocky asteroid shell
	var poly: PackedVector2Array = PackedVector2Array()
	var sides: int = maxi(6, _shape_radii.size())
	for i: int in range(sides):
		var a: float = _spin + (float(i) / float(sides)) * TAU
		var rr: float = _shape_radii[i] if i < _shape_radii.size() else RADIUS
		poly.append(Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(poly, Color(2.2, 2.2, 2.2, 1.0) if is_flashing else Color(0.08, 0.11, 0.20, 0.96))
	var closed: PackedVector2Array = poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, rim_col, 3.4, true)

	# Glowing embedded crystal core diamond
	var gem: PackedVector2Array = PackedVector2Array()
	for i: int in range(4):
		var ga: float = -_spin * 1.4 + float(i) * (PI * 0.5)
		gem.append(Vector2(cos(ga), sin(ga)) * (RADIUS * 0.54))
	draw_colored_polygon(gem, amber_col if is_flashing else crystal_col)
	draw_circle(Vector2.ZERO, RADIUS * 0.22, Color(1.0, 1.0, 1.0, 0.96))

	# Compact HP bar when damaged
	if hp < max_hp and hp > 0.0:
		var bar_w: float = 54.0
		var bar_h: float = 5.0
		var y_off: float = RADIUS + 10.0
		var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w, bar_h), Color(0.06, 0.08, 0.15, 0.88), true)
		draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w * ratio, bar_h), crystal_col, true)
