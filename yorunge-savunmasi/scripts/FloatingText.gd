extends Node2D

@onready var _label: Label = $Label


func setup(text_value: String, world_pos: Vector2, color: Color, is_crit: bool = false) -> void:
	global_position = world_pos + Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 6.0))
	_label.text = text_value
	_label.add_theme_font_size_override("font_size", 42 if is_crit else 28)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.95))
	_label.add_theme_constant_override("outline_size", 6 if is_crit else 4)

	scale = Vector2(0.45, 0.45) if is_crit else Vector2(0.7, 0.7)
	var peak_scale: Vector2 = Vector2(1.38, 1.38) if is_crit else Vector2(1.08, 1.08)
	var rise_dist: float = 96.0 if is_crit else 68.0
	var drift_x: float = randf_range(-24.0, 24.0)
	var duration: float = 0.72 if is_crit else 0.56

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", global_position + Vector2(drift_x, -rise_dist), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", peak_scale, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(self, "scale", Vector2.ONE, 0.12)

	var fade_tween: Tween = create_tween()
	fade_tween.tween_interval(duration * 0.45)
	fade_tween.tween_property(self, "modulate:a", 0.0, duration * 0.55)
	fade_tween.tween_callback(queue_free)
