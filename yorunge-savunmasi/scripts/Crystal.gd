class_name Crystal
extends Node2D

signal collected(world_pos: Vector2, color: Color, amount: int)

var value: int = 1
var is_large: bool = false
var force_collect: bool = false

var _velocity: Vector2 = Vector2.ZERO
var _magnetized: bool = false
var _pull_speed: float = 420.0
var _spin_angle: float = 0.0
var _spin_speed: float = 3.2
var _age: float = 0.0
var _color: Color = Color(0.0, 1.35, 1.55, 1.0)
var _base_radius: float = 10.0


func _ready() -> void:
	add_to_group("crystals")
	_spin_angle = randf() * TAU
	_spin_speed = randf_range(2.5, 4.5) * (1.0 if randf() > 0.5 else -1.0)


func setup(spawn_pos: Vector2, crystal_val: int, large: bool = false) -> void:
	global_position = spawn_pos
	value = maxi(1, crystal_val)
	is_large = large
	_base_radius = 14.0 if is_large else 9.5
	_color = Color(1.45, 1.15, 0.35, 1.0) if is_large else Color(0.0, 1.35, 1.55, 1.0)
	var burst_angle: float = randf() * TAU
	var burst_speed: float = randf_range(95.0, 220.0)
	_velocity = Vector2.RIGHT.rotated(burst_angle) * burst_speed
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	_spin_angle += _spin_speed * delta

	var player_pos: Vector2 = GameManager.player_position
	var to_ship: Vector2 = player_pos - global_position
	var dist_to_ship: float = to_ship.length()
	var vis_half_h: float = maxf(800.0, get_viewport().get_visible_rect().size.y * 0.5)

	if not _magnetized and (force_collect or global_position.y > vis_half_h - 60.0 or (_age > 0.16 and dist_to_ship <= GameManager.get_effective_magnet_range())):
		_magnetized = true

	if _magnetized:
		_pull_speed = minf(1550.0, _pull_speed + 1950.0 * delta)
		var pull_dir: Vector2 = to_ship / maxf(dist_to_ship, 0.001)
		_velocity = _velocity.lerp(pull_dir * _pull_speed, 1.0 - exp(-15.0 * delta))
		global_position += _velocity * delta
		if global_position.distance_to(player_pos) <= 46.0:
			var gained: int = GameManager.add_run_crystals(value)
			AudioManager.play_crystal()
			collected.emit(global_position, _color, gained)
			queue_free()
			return
	else:
		_velocity *= exp(-5.2 * delta)
		global_position += _velocity * delta
		# Gentle downward space drift toward the player's lower flight zone
		global_position.y += 95.0 * delta

	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(_age * 7.5 + _spin_angle) * 0.12
	var r: float = (_base_radius + 1.5) * pulse
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, -r * 1.38).rotated(_spin_angle),
		Vector2(r * 0.88, 0.0).rotated(_spin_angle),
		Vector2(0.0, r * 1.38).rotated(_spin_angle),
		Vector2(-r * 0.88, 0.0).rotated(_spin_angle),
	])
	var outer_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		outer_pts.append(p * 1.58)

	# Subtle speed streak when pulled by magnet
	if _magnetized and _velocity.length_squared() > 4000.0:
		var back_dir: Vector2 = -_velocity.normalized()
		draw_line(Vector2.ZERO, back_dir * (r * 2.6), Color(_color.r, _color.g, _color.b, 0.34), r * 0.72, true)
		draw_line(Vector2.ZERO, back_dir * (r * 1.5), Color(1.0, 1.0, 1.0, 0.45), r * 0.28, true)

	# Soft radial pickup halo so crystals pop distinctly from tiny background stars
	draw_circle(Vector2.ZERO, r * 1.85, Color(_color.r, _color.g, _color.b, 0.14))
	draw_circle(Vector2.ZERO, r * 1.25, Color(0.03, 0.05, 0.11, 0.65))
	draw_colored_polygon(outer_pts, Color(_color.r, _color.g, _color.b, 0.30))

	# Vibrant faceted gem body + crisp bright rim
	var bright_col: Color = Color(_color.r * 1.12, _color.g * 1.12, _color.b * 1.12, 1.0)
	draw_colored_polygon(pts, bright_col)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(1.0, 1.0, 1.0, 0.82), 1.8, true)

	# Bright sparkling white-hot core facet
	var inner_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		inner_pts.append(p * 0.50)
	draw_colored_polygon(inner_pts, Color(1.0, 1.0, 1.0, 0.96))
