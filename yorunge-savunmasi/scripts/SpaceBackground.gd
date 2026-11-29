extends Node2D

const BG_TEX: Texture2D = preload("res://assets/bg/arkaplan.jpg")
const SPACE_BG: Color = Color("#020308")
const SHAKE_MARGIN: float = 96.0
const STAR_COUNT_FAR: int = 44
const STAR_COUNT_MID: int = 24
const SPARKLE_COUNT: int = 8

var _time: float = 0.0
var _stars: Array[Dictionary] = []
var _field_half: Vector2 = Vector2(720.0, 1280.0)


func _ready() -> void:
	RenderingServer.set_default_clear_color(SPACE_BG)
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

	# Far very subtle cool-slate pixel specks (low contrast so gameplay objects pop)
	for _i: int in range(STAR_COUNT_FAR):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-2.5, 2.0), rng.randf_range(3.0, 7.0)),
			"size": 2,
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(0.8, 1.6),
			"base_alpha": rng.randf_range(0.14, 0.28),
			"color": _pick_star_color(rng),
			"cross": false,
		})

	# Mid calm parallax specks (desaturated cool silver/indigo — never neon cyan/gold/pink)
	for _i: int in range(STAR_COUNT_MID):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-4.0, 3.0), rng.randf_range(7.0, 13.0)),
			"size": rng.randi_range(2, 3),
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(1.0, 2.0),
			"base_alpha": rng.randf_range(0.22, 0.36),
			"color": _pick_star_color(rng),
			"cross": false,
		})

	# Subtle 4-point sparkles shown on Main Menu only (hidden during gameplay to avoid loot/enemy confusion)
	for _i: int in range(SPARKLE_COUNT):
		_stars.append({
			"pos": Vector2(rng.randf_range(-_field_half.x, _field_half.x), rng.randf_range(-_field_half.y, _field_half.y)),
			"vel": Vector2(rng.randf_range(-4.0, 3.0), rng.randf_range(6.0, 12.0)),
			"size": 3,
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_spd": rng.randf_range(1.2, 2.2),
			"base_alpha": rng.randf_range(0.36, 0.56),
			"color": _pick_star_color(rng),
			"cross": true,
		})


func _pick_star_color(rng: RandomNumberGenerator) -> Color:
	# Strictly desaturated cool deep-space star tones so saturated neon colors belong ONLY to gameplay entities
	var roll: float = rng.randf()
	if roll < 0.45:
		return Color("#7E92B8")
	elif roll < 0.78:
		return Color("#647AA6")
	return Color("#9BAED4")


func _process(delta: float) -> void:
	_time += delta
	var hx: float = _field_half.x
	var hy: float = _field_half.y
	var is_playing: bool = GameManager.state == GameManager.GameState.PLAYING

	for star: Dictionary in _stars:
		var pos: Vector2 = star["pos"] as Vector2
		var vel: Vector2 = star["vel"] as Vector2
		if is_playing:
			# Crisp downward vertical spaceflight parallax during gameplay
			var sz_i: int = int(star["size"])
			var scroll_y: float = (150.0 if sz_i >= 3 else 78.0) * (1.45 if GameManager.overdrive_active else 1.0)
			pos.y += scroll_y * delta
			pos.x += vel.x * 0.25 * delta
		else:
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

	var is_menu: bool = GameManager.state == GameManager.GameState.MENU

	# Show pixel nebula photo on Main Menu only; gameplay uses pure clean starry space
	if BG_TEX != null and is_menu:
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

		var pulse_bright: float = 0.90 + 0.04 * sin(_time * 0.42)
		draw_texture_rect(BG_TEX, draw_rect_centered, false, Color(pulse_bright, pulse_bright, pulse_bright, 1.0))

		# Subtle dark space veil to blend seamlessly with #020308 deep-space void
		draw_rect(Rect2(-2400.0, -2400.0, 4800.0, 4800.0), Color(0.008, 0.012, 0.032, 0.08), true)

	# Quiet, recessed drifting stars (extra subdued during gameplay for crisp figure-ground readability)
	var gameplay_dim: float = 0.88 if is_menu else 0.64
	for star: Dictionary in _stars:
		var is_cross: bool = bool(star["cross"])
		if is_cross and not is_menu:
			continue

		var pos: Vector2 = star["pos"] as Vector2
		var sz: float = float(int(star["size"]))
		var phase: float = float(star["phase"])
		var spd: float = float(star["twinkle_spd"])
		var base_a: float = float(star["base_alpha"])
		var col: Color = star["color"] as Color

		# Subtle steady twinkle (never flashes sharply like pickups or bullets)
		var twinkle: float = 0.72 + 0.28 * (0.5 + 0.5 * sin(_time * spd + phase))
		var alpha: float = clampf(base_a * twinkle * gameplay_dim, 0.08, 0.58 if is_menu else 0.30)
		var px: float = floor(pos.x)
		var py: float = floor(pos.y)

		if is_cross:
			var arm: float = sz * 2.0 * (0.80 + 0.20 * twinkle)
			var arm_col: Color = Color(col.r, col.g, col.b, alpha * 0.65)
			var core_col: Color = Color(0.92, 0.96, 1.0, alpha * 0.90)
			draw_rect(Rect2(px - arm, py - 1.0, arm * 2.0, 2.0), arm_col, true)
			draw_rect(Rect2(px - 1.0, py - arm, 2.0, arm * 2.0), arm_col, true)
			draw_rect(Rect2(px - 1.5, py - 1.5, 3.0, 3.0), core_col, true)
		else:
			draw_rect(Rect2(px, py, sz, sz), Color(col.r, col.g, col.b, alpha), true)
