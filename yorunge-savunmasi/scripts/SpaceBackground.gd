extends Node2D

const STAR_COUNT: int = 105
const SPACE_BG: Color = Color("#070913")

var _stars: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 202607
	for _i: int in range(STAR_COUNT):
		var tint_roll: float = rng.randf()
		var col: Color = Color(0.82, 0.92, 1.0, 1.0)
		if tint_roll < 0.22:
			col = Color(0.25, 0.92, 1.0, 1.0)
		elif tint_roll < 0.34:
			col = Color(1.0, 0.45, 0.78, 1.0)
		elif tint_roll < 0.44:
			col = Color(1.0, 0.88, 0.55, 1.0)

		_stars.append({
			"pos": Vector2(rng.randf_range(-1150.0, 1150.0), rng.randf_range(-1350.0, 1350.0)),
			"radius": rng.randf_range(1.1, 2.9),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(1.2, 3.4),
			"drift": Vector2(rng.randf_range(-4.5, 4.5), rng.randf_range(3.0, 11.0)),
			"color": col,
		})


func _process(delta: float) -> void:
	_time += delta
	for star: Dictionary in _stars:
		var pos: Vector2 = star["pos"] as Vector2
		var drift: Vector2 = star["drift"] as Vector2
		pos += drift * delta
		if pos.y > 1360.0:
			pos.y = -1360.0
		if pos.x > 1160.0:
			pos.x = -1160.0
		elif pos.x < -1160.0:
			pos.x = 1160.0
		star["pos"] = pos
	queue_redraw()


func _draw() -> void:
	# Oversized deep-space fill
	draw_rect(Rect2(-2400.0, -2400.0, 4800.0, 4800.0), SPACE_BG, true)

	# Subtle atmospheric nebula glows
	draw_circle(Vector2(-340.0, -480.0), 540.0, Color(0.04, 0.14, 0.28, 0.16))
	draw_circle(Vector2(380.0, 320.0), 490.0, Color(0.22, 0.05, 0.22, 0.14))
	draw_circle(Vector2(0.0, 0.0), 340.0, Color(0.0, 0.22, 0.32, 0.12))

	# Subtle tactical polar radar rings centered on the Core
	var rings: Array[float] = [260.0, 430.0, 620.0, 840.0]
	for r: float in rings:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(0.18, 0.42, 0.65, 0.065), 1.4, true)

	# Faint radial tactical crosshairs
	for i: int in range(8):
		var angle: float = float(i) * (PI * 0.25)
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		draw_line(dir * 160.0, dir * 1050.0, Color(0.16, 0.38, 0.60, 0.045), 1.2, true)

	# Twinkling drifting stars
	for star: Dictionary in _stars:
		var pos: Vector2 = star["pos"] as Vector2
		var r: float = float(star["radius"])
		var phase: float = float(star["phase"])
		var spd: float = float(star["speed"])
		var col: Color = star["color"] as Color
		var alpha: float = 0.25 + 0.62 * (0.5 + 0.5 * sin(_time * spd + phase))
		draw_circle(pos, r, Color(col.r, col.g, col.b, alpha))
		if r > 2.2:
			draw_circle(pos, r * 2.2, Color(col.r, col.g, col.b, alpha * 0.16))
