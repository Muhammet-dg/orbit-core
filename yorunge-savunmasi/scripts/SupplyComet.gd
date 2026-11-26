class_name SupplyComet
extends Area2D

signal destroyed(world_pos: Vector2, wave: int)
signal damaged(amount: float, is_crit: bool, hit_pos: Vector2)

const BASE_SPEED: float = 235.0
const RADIUS: float = 34.0
const TRAIL_POINTS: int = 16

var max_hp: float = 70.0
var hp: float = 70.0
var radius: float = RADIUS
var wave_level: int = 3

var _velocity: Vector2 = Vector2.RIGHT
var _alive: bool = true
var _age: float = 0.0
var _spin: float = 0.0
var _hit_flash: float = 0.0
var _trail: Array[Vector2] = []
var _exit_limit_sq: float = 1850.0 * 1850.0


func _ready() -> void:
	add_to_group("comets")


func setup(wave: int, viewport_size: Vector2) -> void:
	wave_level = maxi(1, wave)
	var hp_scale: float = 1.0 + float(wave_level - 1) * 0.24
	max_hp = 52.0 * hp_scale
	hp = max_hp
	_alive = true
	_age = 0.0

	# Compute tangent flyby path that cleanly crosses the visible screen without hitting Core
	var half_w: float = viewport_size.x * 0.5
	var half_h: float = viewport_size.y * 0.5
	var tangent_dist: float = randf_range(330.0, minf(430.0, half_w - 75.0))
	var normal_angle: float = randf() * TAU
	var normal_dir: Vector2 = Vector2(cos(normal_angle), sin(normal_angle))
	var tangent_sign: float = 1.0 if randf() > 0.5 else -1.0
	var travel_dir: Vector2 = Vector2(-normal_dir.y, normal_dir.x) * tangent_sign

	var start_dist: float = maxf(half_w, half_h) + 180.0
	var closest_point: Vector2 = normal_dir * tangent_dist
	global_position = closest_point - travel_dir * start_dist
	_velocity = travel_dir * BASE_SPEED
	_exit_limit_sq = (start_dist + 260.0) * (start_dist + 260.0)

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
		GameManager.add_score(250 * maxi(1, int(wave_level / 3)))
		destroyed.emit(global_position, wave_level)
		queue_free()


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_age += delta
	_spin += 2.8 * delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)

	global_position += _velocity * delta
	_trail.push_front(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.pop_back()

	if _age > 2.0 and global_position.length_squared() > _exit_limit_sq:
		_alive = false
		queue_free()
		return

	queue_redraw()


func _draw() -> void:
	var gold: Color = Color(1.65, 1.32, 0.35, 1.0)
	var is_flashing: bool = _hit_flash > 0.0
	var body_col: Color = Color(2.3, 2.3, 2.3, 1.0) if is_flashing else gold

	# Glowing stardust comet tail
	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			draw_line(p1, p2, Color(1.5, 1.12, 0.28, t * 0.48), RADIUS * 1.15 * t, true)
			draw_line(p1, p2, Color(1.0, 0.96, 0.78, t * 0.65), RADIUS * 0.42 * t, true)

	# Outer pulsing golden halo
	var pulse: float = 1.0 + sin(_age * 10.0) * 0.1
	draw_circle(Vector2.ZERO, RADIUS * 1.55 * pulse, Color(1.5, 1.15, 0.3, 0.18))
	draw_circle(Vector2.ZERO, RADIUS * 1.18 * pulse, Color(1.5, 1.2, 0.35, 0.28))

	# Faceted octagonal golden comet head (convex)
	var oct: PackedVector2Array = PackedVector2Array()
	for i: int in range(8):
		var a: float = _spin + float(i) * (TAU / 8.0)
		oct.append(Vector2(cos(a), sin(a)) * RADIUS)
	draw_colored_polygon(oct, Color(2.2, 2.2, 2.2, 1.0) if is_flashing else Color(0.14, 0.10, 0.04, 0.95))
	var closed: PackedVector2Array = oct.duplicate()
	closed.append(oct[0])
	draw_polyline(closed, body_col, 4.0, true)

	# Inner rotating diamond core
	var inner: PackedVector2Array = PackedVector2Array()
	for i: int in range(4):
		var a: float = -_spin * 1.6 + float(i) * (TAU * 0.25)
		inner.append(Vector2(cos(a), sin(a)) * (RADIUS * 0.56))
	draw_colored_polygon(inner, body_col)
	draw_circle(Vector2.ZERO, RADIUS * 0.24, Color(1.0, 1.0, 1.0, 0.96))

	# Golden HP bar underneath comet
	var bar_w: float = 76.0
	var bar_h: float = 6.0
	var y_off: float = RADIUS + 12.0
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w, bar_h), Color(0.08, 0.10, 0.18, 0.88), true)
	draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w * ratio, bar_h), gold, true)
