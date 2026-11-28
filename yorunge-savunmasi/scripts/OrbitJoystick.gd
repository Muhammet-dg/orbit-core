class_name OrbitJoystick
extends Control

signal aim_direction_changed(direction: Vector2)

const BASE_RADIUS: float = 104.0
const KNOB_RADIUS: float = 42.0
const MAX_TRAVEL: float = 76.0
const DEADZONE_RATIO: float = 0.14
const HOME_CAPTURE_RADIUS: float = 156.0
const EDGE_MARGIN_X: float = 132.0
const EDGE_MARGIN_TOP: float = 240.0
const EDGE_MARGIN_BOTTOM: float = 156.0

var _home_anchor: Control
var _home_center: Vector2 = Vector2(540.0, 1620.0)
var _base_pos: Vector2 = Vector2(540.0, 1620.0)
var _knob_offset: Vector2 = Vector2.ZERO
var _aim_dir: Vector2 = Vector2.UP
var _has_aim_dir: bool = false

var _is_active: bool = false
var _active_touch_index: int = -1
var _mouse_active: bool = false
var _use_mouse_fallback: bool = false

var _time: float = 0.0
var _orbit_phase: float = 0.0
var _active_blend: float = 0.0
var _grip_scale: float = 1.0
var _deflection_ratio: float = 0.0
var _initialized_pos: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_use_mouse_fallback = (not OS.has_feature("mobile")) and (not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false)))


func set_home_anchor(anchor: Control) -> void:
	_home_anchor = anchor
	_sync_home_center(true)


func reset_input() -> void:
	_is_active = false
	_active_touch_index = -1
	_mouse_active = false
	_has_aim_dir = false
	_deflection_ratio = 0.0


func is_tracking_event(event: InputEvent) -> bool:
	if not _is_active:
		return false
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).index == _active_touch_index
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).index == _active_touch_index
	if _use_mouse_fallback:
		if event is InputEventMouseButton:
			return _mouse_active and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if event is InputEventMouseMotion:
			return _mouse_active
	return false


func try_begin_input(event: InputEvent) -> bool:
	if _is_active:
		return false
	if event is InputEventScreenTouch:
		var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_ev.pressed:
			_active_touch_index = touch_ev.index
			_mouse_active = false
			_begin_at_screen_pos(touch_ev.position)
			return true
	elif _use_mouse_fallback and event is InputEventMouseButton:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if mb_ev.button_index == MOUSE_BUTTON_LEFT and mb_ev.pressed:
			_active_touch_index = -1
			_mouse_active = true
			_begin_at_screen_pos(mb_ev.position)
			return true
	return false


func update_tracked_input(event: InputEvent) -> bool:
	if not is_tracking_event(event):
		return false
	if event is InputEventScreenTouch:
		var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
		if not touch_ev.pressed:
			_end_input()
		else:
			_drag_to_screen_pos(touch_ev.position)
		return true
	if event is InputEventScreenDrag:
		var drag_ev: InputEventScreenDrag = event as InputEventScreenDrag
		_drag_to_screen_pos(drag_ev.position)
		return true
	if _use_mouse_fallback:
		if event is InputEventMouseButton:
			var mb_ev: InputEventMouseButton = event as InputEventMouseButton
			if not mb_ev.pressed:
				_end_input()
			else:
				_drag_to_screen_pos(mb_ev.position)
			return true
		if event is InputEventMouseMotion:
			var mm_ev: InputEventMouseMotion = event as InputEventMouseMotion
			_drag_to_screen_pos(mm_ev.position)
			return true
	return false


func _to_local_screen_pos(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _clamp_base_to_screen(pos: Vector2) -> Vector2:
	var vis: Vector2 = size
	if vis.x < 10.0 or vis.y < 10.0:
		vis = get_viewport_rect().size
	var min_x: float = EDGE_MARGIN_X
	var max_x: float = maxf(min_x, vis.x - EDGE_MARGIN_X)
	var min_y: float = EDGE_MARGIN_TOP
	var max_y: float = maxf(min_y, vis.y - EDGE_MARGIN_BOTTOM)
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))


func _begin_at_screen_pos(screen_pos: Vector2) -> void:
	_sync_home_center(false)
	var local_pos: Vector2 = _to_local_screen_pos(screen_pos)
	_is_active = true

	var dist_to_home: float = local_pos.distance_to(_home_center)
	if dist_to_home <= HOME_CAPTURE_RADIUS:
		# Anchored on the resting home ring — immediately aims toward touched point
		_base_pos = _home_center
		_update_stick_from_local_pos(local_pos)
	else:
		# Dynamic floating base right under the player's thumb (great for one-handed play!)
		_base_pos = _clamp_base_to_screen(local_pos)
		_knob_offset = Vector2.ZERO
		_deflection_ratio = 0.0
		_has_aim_dir = false
	queue_redraw()


func _drag_to_screen_pos(screen_pos: Vector2) -> void:
	var local_pos: Vector2 = _to_local_screen_pos(screen_pos)
	_update_stick_from_local_pos(local_pos)
	queue_redraw()


func _update_stick_from_local_pos(local_pos: Vector2) -> void:
	var diff: Vector2 = local_pos - _base_pos
	var dist: float = diff.length()
	if dist > MAX_TRAVEL:
		_knob_offset = (diff / dist) * MAX_TRAVEL
		_deflection_ratio = 1.0
	else:
		_knob_offset = diff
		_deflection_ratio = clampf(dist / MAX_TRAVEL, 0.0, 1.0)

	if _deflection_ratio >= DEADZONE_RATIO and dist > 0.001:
		_aim_dir = diff / dist
		_has_aim_dir = true
		aim_direction_changed.emit(_aim_dir)
	else:
		_has_aim_dir = false


func _end_input() -> void:
	_is_active = false
	_active_touch_index = -1
	_mouse_active = false
	_has_aim_dir = false
	_deflection_ratio = 0.0


func _sync_home_center(snap: bool) -> void:
	if _home_anchor != null and is_instance_valid(_home_anchor):
		var rect: Rect2 = _home_anchor.get_global_rect()
		if rect.size.x > 10.0 and rect.size.y > 10.0:
			var center_local: Vector2 = get_global_transform_with_canvas().affine_inverse() * rect.get_center()
			_home_center = center_local
			if snap or not _initialized_pos:
				_base_pos = _home_center
				_initialized_pos = true
			return
	var vis: Vector2 = size if size.x > 10.0 else get_viewport_rect().size
	_home_center = Vector2(vis.x * 0.5, vis.y - 268.0)
	if snap or not _initialized_pos:
		_base_pos = _home_center
		_initialized_pos = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_sync_home_center(false)

	var spin_speed: float = 0.42
	if GameManager.overdrive_active:
		spin_speed = 2.6
	elif _is_active:
		spin_speed = 1.35
	_orbit_phase = fmod(_orbit_phase + spin_speed * delta, TAU)

	var target_blend: float = 1.0 if _is_active else 0.0
	_active_blend = lerpf(_active_blend, target_blend, 1.0 - exp(-14.0 * delta))

	var target_grip: float = 1.09 if _is_active else 1.0
	_grip_scale = lerpf(_grip_scale, target_grip, 1.0 - exp(-18.0 * delta))

	if not _is_active:
		var spring: float = 1.0 - exp(-18.0 * delta)
		_knob_offset = _knob_offset.lerp(Vector2.ZERO, spring)
		_base_pos = _base_pos.lerp(_home_center, 1.0 - exp(-12.0 * delta))
		if _knob_offset.length_squared() < 0.25:
			_knob_offset = Vector2.ZERO

	queue_redraw()


func _get_theme_accent() -> Color:
	if GameManager.overdrive_active:
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)
		return Color("#FF2E88").lerp(Color("#FFD166"), pulse * 0.45)
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	return skin["accent"] as Color


func _draw() -> void:
	var accent: Color = _get_theme_accent()
	var alpha_mult: float = lerpf(0.72, 1.0, _active_blend)
	var c: Vector2 = _base_pos
	var knob_pos: Vector2 = c + _knob_offset

	# 1. Outer soft neon halo
	draw_arc(c, BASE_RADIUS + 4.0, 0.0, TAU, 64, Color(accent.r, accent.g, accent.b, (0.10 + _active_blend * 0.14) * alpha_mult), 14.0, true)

	# 2. Dark orbital recessed well
	var well_alpha: float = lerpf(0.46, 0.64, _active_blend)
	draw_circle(c, BASE_RADIUS, Color(0.025, 0.042, 0.105, well_alpha))

	# Subtle inner radial ring fill
	draw_circle(c, BASE_RADIUS * 0.64, Color(accent.r * 0.12, accent.g * 0.12, accent.b * 0.16, 0.24 * alpha_mult))

	# 3. Inner concentric guide orbit ring
	draw_arc(c, BASE_RADIUS * 0.64, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.20 * alpha_mult), 1.8, true)

	# 4. Main outer orbital ring
	draw_arc(c, BASE_RADIUS, 0.0, TAU, 64, Color(accent.r, accent.g, accent.b, (0.58 + _active_blend * 0.34) * alpha_mult), 2.8, true)

	# 5. Rotating orbital arc ticks (matches Core.gd's 6 orbital ring ticks)
	for t_idx: int in range(6):
		var a: float = _orbit_phase + float(t_idx) * (TAU / 6.0)
		draw_arc(c, BASE_RADIUS, a, a + 0.18, 8, Color(accent.r, accent.g, accent.b, (0.72 + _active_blend * 0.26) * alpha_mult), 4.4, true)

	# 6. Cardinal N/E/S/W compass ticks + diagonal micro-ticks
	for i: int in range(8):
		var ang: float = float(i) * (PI * 0.25)
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var is_cardinal: bool = (i % 2) == 0
		var r_in: float = BASE_RADIUS - (15.0 if is_cardinal else 8.0)
		var r_out: float = BASE_RADIUS - 3.0
		var tick_w: float = 2.6 if is_cardinal else 1.5
		var tick_a: float = (0.48 if is_cardinal else 0.24) * alpha_mult
		draw_line(c + dir * r_in, c + dir * r_out, Color(accent.r, accent.g, accent.b, tick_a), tick_w, true)

	# 7. Active directional aim sector + outer chevron pointer + tether beam
	if _has_aim_dir and _deflection_ratio >= DEADZONE_RATIO:
		var aim_angle: float = _aim_dir.angle()
		var strength: float = clampf((_deflection_ratio - DEADZONE_RATIO) / (1.0 - DEADZONE_RATIO), 0.25, 1.0)

		# Glowing sector arc on outer rim
		draw_arc(c, BASE_RADIUS, aim_angle - 0.44, aim_angle + 0.44, 18, Color(accent.r, accent.g, accent.b, 0.34 * strength), 12.0, true)
		draw_arc(c, BASE_RADIUS, aim_angle - 0.38, aim_angle + 0.38, 16, Color(1.0, 1.0, 1.0, 0.85 * strength), 3.4, true)

		# Convex 3-point chevron pointer outside the rim
		var fwd: Vector2 = _aim_dir
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var tip: Vector2 = c + fwd * (BASE_RADIUS + 20.0)
		var base_l: Vector2 = c + fwd * (BASE_RADIUS + 6.0) - right * 11.0
		var base_r: Vector2 = c + fwd * (BASE_RADIUS + 6.0) + right * 11.0
		var chev_pts: PackedVector2Array = PackedVector2Array([tip, base_r, base_l])
		draw_colored_polygon(chev_pts, Color(accent.r, accent.g, accent.b, 0.95 * strength))

		# Tether energy line from center to knob
		draw_line(c, knob_pos, Color(accent.r, accent.g, accent.b, 0.24 * strength), 12.0, true)
		draw_line(c, knob_pos, Color(accent.r, accent.g, accent.b, 0.72 * strength), 3.4, true)
		draw_line(c, knob_pos, Color(1.0, 1.0, 1.0, 0.65 * strength), 1.4, true)

	# Center anchor pip
	draw_circle(c, 5.5, Color(accent.r, accent.g, accent.b, 0.38 * alpha_mult))

	# 8. Thumb Knob (Neon Orbital Core Puck)
	var kr: float = KNOB_RADIUS * _grip_scale
	var idle_pulse: float = 0.5 + 0.5 * sin(_time * 3.4)

	# Knob outer glow
	draw_circle(knob_pos, kr + 8.0, Color(accent.r, accent.g, accent.b, (0.14 + _active_blend * 0.18) * alpha_mult))
	# Knob body
	draw_circle(knob_pos, kr, Color(0.055, 0.088, 0.19, 0.94))
	# Knob colored inner energy fill
	draw_circle(knob_pos, kr * 0.76, Color(accent.r, accent.g, accent.b, (0.20 + _active_blend * 0.22 + idle_pulse * 0.06) * alpha_mult))
	# Knob crisp neon bezel
	draw_arc(knob_pos, kr, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, (0.85 + _active_blend * 0.15) * alpha_mult), 3.4, true)
	draw_arc(knob_pos, kr * 0.64, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, (0.34 + _active_blend * 0.36) * alpha_mult), 1.8, true)

	# 4 tiny reticle notches on the knob
	for r_idx: int in range(4):
		var ra: float = float(r_idx) * (PI * 0.5)
		var rdir: Vector2 = Vector2(cos(ra), sin(ra))
		draw_line(knob_pos + rdir * (kr * 0.42), knob_pos + rdir * (kr * 0.62), Color(1.0, 1.0, 1.0, 0.65 * alpha_mult), 2.0, true)

	# Center glowing core crystal dot
	var dot_r: float = (8.5 + idle_pulse * 2.0) * _grip_scale
	draw_circle(knob_pos, dot_r, Color(accent.r, accent.g, accent.b, 0.92 * alpha_mult))
	draw_circle(knob_pos, dot_r * 0.52, Color(1.0, 1.0, 1.0, 0.95 * alpha_mult))
