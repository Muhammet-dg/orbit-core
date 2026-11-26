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

	var dist_to_core: float = global_position.length()
	if not _magnetized and (force_collect or (_age > 0.16 and dist_to_core <= GameManager.magnet_range)):
		_magnetized = true

	if _magnetized:
		_pull_speed = minf(1450.0, _pull_speed + 1850.0 * delta)
		var to_core: Vector2 = -global_position.normalized()
		_velocity = _velocity.lerp(to_core * _pull_speed, 1.0 - exp(-14.0 * delta))
		global_position += _velocity * delta
		if global_position.length() <= 50.0:
			var gained: int = GameManager.add_run_crystals(value)
			AudioManager.play_crystal()
			collected.emit(global_position, _color, gained)
			queue_free()
			return
	else:
		_velocity *= exp(-5.2 * delta)
		global_position += _velocity * delta
		# Gentle drift inward if far out so crystals never stay stuck forever
		if dist_to_core > 90.0:
			global_position += -global_position.normalized() * 14.0 * delta

	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(_age * 7.5 + _spin_angle) * 0.12
	var r: float = _base_radius * pulse
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, -r * 1.35).rotated(_spin_angle),
		Vector2(r * 0.85, 0.0).rotated(_spin_angle),
		Vector2(0.0, r * 1.35).rotated(_spin_angle),
		Vector2(-r * 0.85, 0.0).rotated(_spin_angle),
	])
	var outer_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		outer_pts.append(p * 1.55)

	draw_colored_polygon(outer_pts, Color(_color.r, _color.g, _color.b, 0.22))
	draw_colored_polygon(pts, _color)

	var inner_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		inner_pts.append(p * 0.48)
	draw_colored_polygon(inner_pts, Color(1.0, 1.0, 1.0, 0.9))
