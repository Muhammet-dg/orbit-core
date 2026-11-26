extends Node2D

const BG_TEX: Texture2D = preload("res://assets/bg/arkaplan.jpg")
const SPACE_BG: Color = Color("#070913")
const SHAKE_MARGIN: float = 80.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	# Oversized deep-space fallback fill
	draw_rect(Rect2(-2400.0, -2400.0, 4800.0, 4800.0), SPACE_BG, true)

	if BG_TEX == null:
		return

	var vis_size: Vector2 = get_viewport_rect().size
	if vis_size.x <= 1.0 or vis_size.y <= 1.0:
		vis_size = Vector2(1080.0, 1920.0)

	# Cover full viewport + camera shake margin while preserving exact aspect ratio (no stretching)
	var target_w: float = vis_size.x + SHAKE_MARGIN * 2.0
	var target_h: float = vis_size.y + SHAKE_MARGIN * 2.0
	var tex_size: Vector2 = BG_TEX.get_size()
	var scale_factor: float = maxf(target_w / maxf(tex_size.x, 1.0), target_h / maxf(tex_size.y, 1.0))
	var draw_size: Vector2 = tex_size * scale_factor
	var draw_rect_centered: Rect2 = Rect2(-draw_size * 0.5, draw_size)

	draw_texture_rect(BG_TEX, draw_rect_centered, false)
