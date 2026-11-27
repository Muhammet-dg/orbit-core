extends Node2D

const BG_TEX: Texture2D = preload("res://assets/bg/arkaplan.jpg")
const SPACE_BG: Color = Color("#070913")
const SHAKE_MARGIN: float = 96.0
const STAR_COUNT_FAR: int = 48
const STAR_COUNT_MID: int = 28
const SPARKLE_COUNT: int = 10

var _time: float = 0.0
var _stars: Array[Dictionary] = []
var _field_half: Vector2 = Vector2(720.0, 1280.0)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(_on_viewport_resized)
	GameManager.state_changed.connect(_on_game_state_changed)
	_update_field_bounds()
	_init_stars()
	queue_redraw()


func _on_game_state_changed(_new_state: GameManager.GameState) -> void:
	queue_redraw()


func _on_viewport_resized() -> void:
	_update_field_bounds()
	queue_redraw()


func _update_field_bounds() -> void:
	var vis_size: Vector2 = get_viewport_rect().size
	if vis_size.x <= 1.0 or vis_size.y <= 1.0:
		vis_size = Vector2(1080.0, 1920.0)
	_field_half = vis_size * 0.5 + Vector2(120.0, 140.0)


func _init_stars() -> void:
	_stars.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261126

	# Far slow drifting pixel specks
	for _i: int in range(STAR_COUNT_FAR):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-5.0, 4.0), rng.randf_range(5.0, 12.0)),
			"size": rng.randi_range(2, 4),
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(1.1, 2.4),
			"base_alpha": rng.randf_range(0.28, 0.62),
			"color": _pick_star_color(rng),
			"cross": false,
		})

	# Mid gentle parallax pixel stars
	for _i: int in range(STAR_COUNT_MID):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-8.0, 6.0), rng.randf_range(13.0, 24.0)),
			"size": rng.randi_range(3, 5),
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(1.6, 3.2),
			"base_alpha": rng.randf_range(0.45, 0.82),
			"color": _pick_star_color(rng),
			"cross": false,
		})

	# Subtle 4-point pixel sparkle stars matching arkaplan.jpg's pixel-art stars
	for _i: int in range(SPARKLE_COUNT):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-6.0, 5.0), rng.randf_range(9.0, 18.0)),
			"size": rng.randi_range(3, 4),
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(1.4, 2.8),
			"base_alpha": rng.randf_range(0.55, 0.88),
			"color": _pick_star_color(rng),
			"cross": true,
		})


func _pick_star_color(rng: RandomNumberGenerator) -> Color:
	var roll: float = rng.randf()
	if roll < 0.52:
		return Color("#E8F4FF")
	elif roll < 0.78:
		return Color("#5CF0FF")
	elif roll < 0.94:
		return Color("#C78CFF")
	return Color("#FFE49C")


func _process(delta: float) -> void:
	_time += delta
	var hx: float = _field_half.x
	var hy: float = _field_half.y

	for star: Dictionary in _stars:
		var pos: Vector2 = star["pos"] as Vector2
		var vel: Vector2 = star["vel"] as Vector2
		pos += vel * delta
		if pos.y > hy:
			pos.y = -hy
		elif pos.y < -hy:
			pos.y = hy
		if pos.x > hx:
			pos.x = -hx
		elif pos.x < -hx:
			pos.x = hx
		star["pos"] = pos

	queue_redraw()


func _draw() -> void:
	# Oversized deep-space fill
	draw_rect(Rect2(-2400.0, -2400.0, 4800.0, 4800.0), SPACE_BG, true)

	# Show pixel nebula photo on Main Menu only; gameplay uses pure clean starry space
	if BG_TEX != null and GameManager.state == GameManager.GameState.MENU:
		var vis_size: Vector2 = get_viewport_rect().size
		if vis_size.x <= 1.0 or vis_size.y <= 1.0:
			vis_size = Vector2(1080.0, 1920.0)

		# Gentle slow orbital float & subtle breathing zoom on the pixel nebula photo
		var drift_offset: Vector2 = Vector2(
			sin(_time * 0.24) * 14.0,
			cos(_time * 0.18) * 18.0
		)
		var breath_zoom: float = 1.03 + sin(_time * 0.16) * 0.014
		var target_w: float = vis_size.x + SHAKE_MARGIN * 2.0
		var target_h: float = vis_size.y + SHAKE_MARGIN * 2.0
		var tex_size: Vector2 = BG_TEX.get_size()
		var scale_factor: float = maxf(target_w / maxf(tex_size.x, 1.0), target_h / maxf(tex_size.y, 1.0)) * breath_zoom
		var draw_size: Vector2 = tex_size * scale_factor
		var draw_rect_centered: Rect2 = Rect2(-draw_size * 0.5 + drift_offset, draw_size)

		var pulse_bright: float = 0.96 + 0.05 * sin(_time * 0.42)
		draw_texture_rect(BG_TEX, draw_rect_centered, false, Color(pulse_bright, pulse_bright, minf(1.06, pulse_bright * 1.02), 1.0))

	# Gently drifting & twinkling pixel-art stars
	for star: Dictionary in _stars:
		var pos: Vector2 = star["pos"] as Vector2
		var sz: float = float(int(star["size"]))
		var phase: float = float(star["phase"])
		var spd: float = float(star["twinkle_spd"])
		var base_a: float = float(star["base_alpha"])
		var col: Color = star["color"] as Color
		var is_cross: bool = bool(star["cross"])

		var twinkle: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * spd + phase))
		var alpha: float = clampf(base_a * twinkle, 0.12, 0.95)
		var px: float = floor(pos.x)
		var py: float = floor(pos.y)

		if is_cross:
			var arm: float = sz * 2.2 * (0.75 + 0.25 * twinkle)
			var halo_col: Color = Color(col.r, col.g, col.b, alpha * 0.22)
			var arm_col: Color = Color(col.r, col.g, col.b, alpha * 0.78)
			var core_col: Color = Color(1.0, 1.0, 1.0, alpha)
			# Soft pixel glow + 4-point crisp pixel sparkle cross
			draw_rect(Rect2(px - sz, py - sz, sz * 2.0, sz * 2.0), halo_col, true)
			draw_rect(Rect2(px - arm, py - sz * 0.35, arm * 2.0, maxf(2.0, sz * 0.7)), arm_col, true)
			draw_rect(Rect2(px - sz * 0.35, py - arm, maxf(2.0, sz * 0.7), arm * 2.0), arm_col, true)
			draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), core_col, true)
		else:
			if sz >= 4.0:
				draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz * 2.0, sz * 2.0), Color(col.r, col.g, col.b, alpha * 0.16), true)
			draw_rect(Rect2(px, py, sz, sz), Color(col.r, col.g, col.b, alpha), true)
