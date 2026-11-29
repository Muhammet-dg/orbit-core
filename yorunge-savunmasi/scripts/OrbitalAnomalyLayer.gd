class_name OrbitalAnomalyLayer
extends Node2D

# Lightweight procedural atmospheric & arena visuals for active Orbital Anomalies:
# - METEOR_SHOWER: Diagonal cosmic dust streaks & warning sheen
# - SOLAR_STORM: Sweeping golden-orange solar wind ribbons & perimeter heat flares
# - EMP_FIELD: Pulsing electric cyan rings & jagged lightning arcs across the arena

var _time: float = 0.0
var _blend: float = 0.0
var _display_type: int = GameManager.OrbitalAnomaly.NONE
var _emp_pulse_wave: float = 0.0
var _emp_arcs: Array[Dictionary] = []


func _ready() -> void:
	z_index = -8
	process_mode = Node.PROCESS_MODE_PAUSABLE


func reset_visuals() -> void:
	_blend = 0.0
	_display_type = GameManager.OrbitalAnomaly.NONE
	_emp_pulse_wave = 0.0
	_emp_arcs.clear()
	queue_redraw()


func trigger_emp_pulse(zap_positions: Array[Vector2]) -> void:
	_emp_pulse_wave = 1.0
	_emp_arcs.clear()
	var origin: Vector2 = GameManager.player_position
	var count: int = mini(zap_positions.size(), 8)
	for i: int in range(count):
		var target_pos: Vector2 = zap_positions[i]
		var pts: PackedVector2Array = _build_jagged_arc(origin, target_pos, 5)
		_emp_arcs.append({
			"pts": pts,
			"age": 0.0,
			"duration": 0.26,
		})
	queue_redraw()


func _build_jagged_arc(start_p: Vector2, end_p: Vector2, segs: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var diff: Vector2 = end_p - start_p
	var dist: float = maxf(1.0, diff.length())
	var dir: Vector2 = diff / dist
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	pts.append(start_p)
	for s: int in range(1, segs):
		var t: float = float(s) / float(segs)
		pts.append(start_p.lerp(end_p, t) + perp * randf_range(-24.0, 24.0))
	pts.append(end_p)
	return pts


func _process(delta: float) -> void:
	_time += delta
	var cur_type: int = GameManager.active_anomaly
	if cur_type != GameManager.OrbitalAnomaly.NONE:
		_display_type = cur_type
		_blend = minf(1.0, _blend + delta * 2.4)
	else:
		_blend = maxf(0.0, _blend - delta * 2.2)
		if _blend <= 0.005:
			_display_type = GameManager.OrbitalAnomaly.NONE

	if _emp_pulse_wave > 0.0:
		_emp_pulse_wave = maxf(0.0, _emp_pulse_wave - delta * 1.9)

	if not _emp_arcs.is_empty():
		var kept: Array[Dictionary] = []
		for arc: Dictionary in _emp_arcs:
			var next_age: float = float(arc["age"]) + delta
			if next_age < float(arc["duration"]):
				arc["age"] = next_age
				kept.append(arc)
		_emp_arcs = kept

	if _blend > 0.005 or _emp_pulse_wave > 0.005 or not _emp_arcs.is_empty():
		queue_redraw()


func _draw() -> void:
	if _blend <= 0.005 and _emp_pulse_wave <= 0.005 and _emp_arcs.is_empty():
		return

	var vis_size: Vector2 = get_viewport_rect().size
	if vis_size.x <= 1.0 or vis_size.y <= 1.0:
		vis_size = Vector2(1080.0, 1920.0)
	var half_w: float = vis_size.x * 0.5
	var half_h: float = vis_size.y * 0.5

	match _display_type:
		GameManager.OrbitalAnomaly.SOLAR_STORM:
			_draw_solar_storm(half_w, half_h)
		GameManager.OrbitalAnomaly.EMP_FIELD:
			_draw_emp_field(half_w, half_h)
		GameManager.OrbitalAnomaly.METEOR_SHOWER:
			_draw_meteor_shower(half_w, half_h)


func _draw_solar_storm(half_w: float, half_h: float) -> void:
	var a: float = _blend
	# Warm solar perimeter glow bands
	draw_rect(Rect2(-half_w - 80.0, -half_h - 80.0, (half_w + 80.0) * 2.0, (half_h + 80.0) * 2.0), Color(1.0, 0.42, 0.08, 0.045 * a), true)

	# Sweeping diagonal golden-orange solar wind ribbons
	for i: int in range(8):
		var phase: float = fmod(_time * (0.42 + float(i % 3) * 0.14) + float(i) * 0.27, 1.0)
		var y_base: float = lerpf(-half_h - 140.0, half_h + 140.0, float(i) / 7.0)
		var x_center: float = lerpf(-half_w - 280.0, half_w + 280.0, phase)
		var p0: Vector2 = Vector2(x_center - 190.0, y_base - 48.0)
		var p1: Vector2 = Vector2(x_center + 190.0, y_base + 48.0)
		var fade: float = sin(phase * PI) * a
		draw_line(p0, p1, Color(1.55, 0.68, 0.14, 0.18 * fade), 10.0, true)
		draw_line(p0, p1, Color(1.75, 1.32, 0.42, 0.34 * fade), 2.6, true)

	# Expanding solar overdrive rings around the arena
	for k: int in range(2):
		var p: float = fmod(_time * 0.52 + float(k) * 0.5, 1.0)
		var r: float = lerpf(160.0, maxf(half_w, half_h) * 0.92, p)
		var ring_a: float = sin(p * PI) * 0.24 * a
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(1.65, 0.74, 0.18, ring_a), 4.0, true)


func _draw_emp_field(half_w: float, half_h: float) -> void:
	var a: float = _blend
	draw_rect(Rect2(-half_w - 80.0, -half_h - 80.0, (half_w + 80.0) * 2.0, (half_h + 80.0) * 2.0), Color(0.06, 0.56, 0.92, 0.042 * a), true)

	# Rotating dashed electric field perimeter rings
	var field_r: float = minf(half_w, half_h) * 0.84
	for seg: int in range(8):
		var ang: float = _time * 0.65 + float(seg) * (TAU / 8.0)
		draw_arc(Vector2.ZERO, field_r, ang, ang + 0.42, 12, Color(0.30, 1.48, 1.75, 0.26 * a), 3.4, true)
	draw_arc(Vector2.ZERO, field_r * 0.58, 0.0, TAU, 56, Color(0.45, 1.32, 1.75, 0.14 * a), 2.2, true)

	# Expanding EMP pulse ring centered on moving spacecraft
	if _emp_pulse_wave > 0.01:
		var origin: Vector2 = GameManager.player_position
		var prog: float = 1.0 - _emp_pulse_wave
		var pr: float = lerpf(70.0, maxf(half_w, half_h) * 0.98, prog)
		draw_arc(origin, pr, 0.0, TAU, 64, Color(0.45, 1.62, 1.85, _emp_pulse_wave * 0.42), 8.0, true)
		draw_arc(origin, pr, 0.0, TAU, 64, Color(0.95, 1.0, 1.0, _emp_pulse_wave * 0.55), 2.4, true)

	# Jagged EMP lightning arcs to zapped enemies
	for arc: Dictionary in _emp_arcs:
		var age: float = float(arc["age"])
		var dur: float = maxf(0.01, float(arc["duration"]))
		var arc_a: float = clampf(1.0 - (age / dur), 0.0, 1.0)
		var pts: PackedVector2Array = arc["pts"] as PackedVector2Array
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.25, 1.45, 1.80, arc_a * 0.45), 7.0, true)
			draw_polyline(pts, Color(0.92, 0.98, 1.0, arc_a * 0.88), 2.2, true)


func _draw_meteor_shower(half_w: float, half_h: float) -> void:
	var a: float = _blend
	# Fast diagonal starlight dust streaks signaling incoming crystal meteors
	for i: int in range(10):
		var phase: float = fmod(_time * (0.75 + float(i % 4) * 0.18) + float(i) * 0.19, 1.0)
		var lane_off: float = lerpf(-half_w * 0.95, half_w * 0.95, float(i) / 9.0)
		var p_head: Vector2 = Vector2(lane_off + lerpf(-220.0, 220.0, phase), lerpf(-half_h - 140.0, half_h + 140.0, phase))
		var p_tail: Vector2 = p_head - Vector2(64.0, 118.0)
		var fade: float = sin(phase * PI) * a
		draw_line(p_tail, p_head, Color(0.25, 1.45, 1.70, 0.20 * fade), 3.0, true)
		draw_circle(p_head, 2.8, Color(1.0, 0.92, 0.65, 0.45 * fade))
