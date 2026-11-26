class_name ShockwaveRing
extends Node2D

var _radius: float = 10.0
var _start_radius: float = 10.0
var _end_radius: float = 120.0
var _line_width: float = 6.0
var _color: Color = Color(0.0, 1.35, 1.55, 1.0)
var _duration: float = 0.35
var _elapsed: float = 0.0
var _fill_alpha: float = 0.0


func setup(world_pos: Vector2, start_r: float, end_r: float, color: Color, duration: float = 0.35, width: float = 6.0, fill_a: float = 0.0) -> void:
	global_position = world_pos
	_start_radius = start_r
	_end_radius = end_r
	_radius = start_r
	_color = color
	_duration = maxf(0.05, duration)
	_line_width = width
	_fill_alpha = fill_a
	_elapsed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if t >= 1.0:
		queue_free()
		return
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	_radius = lerpf(_start_radius, _end_radius, eased)
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var alpha: float = pow(1.0 - t, 1.6)
	var current_w: float = maxf(1.2, _line_width * (1.0 - t * 0.65))

	if _fill_alpha > 0.0:
		draw_circle(Vector2.ZERO, _radius, Color(_color.r, _color.g, _color.b, _fill_alpha * alpha))

	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 56, Color(_color.r, _color.g, _color.b, alpha * 0.32), current_w * 2.6, true)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 56, Color(_color.r, _color.g, _color.b, alpha), current_w, true)
