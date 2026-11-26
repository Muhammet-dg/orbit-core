extends Node

signal ad_started(ad_type: String)
signal ad_finished(ad_type: String, rewarded: bool)

const MOCK_AD_DURATION: float = 1.0

var _is_showing: bool = false
var _layer: CanvasLayer
var _root_panel: ColorRect
var _card: PanelContainer
var _title_label: Label
var _placement_label: Label
var _status_label: Label
var _progress_bar: ProgressBar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_mock_ad_overlay()


func is_ad_showing() -> bool:
	return _is_showing


func show_rewarded(placement: String, on_reward: Callable) -> void:
	if _is_showing:
		return
	if SaveManager.ads_removed:
		AudioManager.play_upgrade_buy()
		if on_reward.is_valid():
			on_reward.call()
		ad_finished.emit("rewarded", true)
		return
	_run_mock_ad("REWARDED AD", placement.to_upper(), MOCK_AD_DURATION, on_reward)


func show_interstitial(on_closed: Callable = Callable()) -> void:
	if _is_showing:
		return
	if SaveManager.ads_removed:
		if on_closed.is_valid():
			on_closed.call()
		ad_finished.emit("interstitial", false)
		return
	_run_mock_ad("INTERSTITIAL AD", "POST-RUN BREAK", MOCK_AD_DURATION, on_closed)


func purchase_remove_ads() -> void:
	SaveManager.set_ads_removed(true)
	AudioManager.play_wave_clear()


func _run_mock_ad(ad_title: String, placement_text: String, duration: float, callback: Callable) -> void:
	_is_showing = true
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	ad_started.emit(ad_title)

	_title_label.text = ad_title
	_placement_label.text = "MOCK SDK  •  %s" % placement_text
	_status_label.text = "Simulating AdMob response..."
	_progress_bar.value = 0.0
	_layer.visible = true

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.86, 0.86)
	_root_panel.modulate.a = 0.0

	var open_tween: Tween = create_tween()
	open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	open_tween.set_parallel(true)
	open_tween.tween_property(_root_panel, "modulate:a", 1.0, 0.15)
	open_tween.tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var bar_tween: Tween = create_tween()
	bar_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bar_tween.tween_property(_progress_bar, "value", 100.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await bar_tween.finished

	_status_label.text = "REWARD READY!"
	var close_tween: Tween = create_tween()
	close_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	close_tween.tween_property(_root_panel, "modulate:a", 0.0, 0.14)
	await close_tween.finished

	_layer.visible = false
	_is_showing = false
	get_tree().paused = was_paused

	if callback.is_valid():
		callback.call()
	ad_finished.emit(ad_title, true)


func _build_mock_ad_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.visible = false
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_root_panel = ColorRect.new()
	_root_panel.color = Color(0.02, 0.03, 0.07, 0.92)
	_root_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_root_panel)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_panel.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(720.0, 400.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.16, 0.98)
	style.border_color = Color(1.0, 0.82, 0.4, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(26)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 36
	style.content_margin_bottom = 36
	_card.add_theme_stylebox_override("panel", style)
	center.add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 22)
	_card.add_child(vbox)

	var badge: Label = Label.new()
	badge.text = "TEST AD PREVIEW"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 24)
	badge.add_theme_color_override("font_color", Color(1.0, 0.82, 0.4, 1.0))
	vbox.add_child(badge)

	_title_label = Label.new()
	_title_label.text = "REWARDED AD"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 46)
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	vbox.add_child(_title_label)

	_placement_label = Label.new()
	_placement_label.text = "MOCK SDK"
	_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placement_label.add_theme_font_size_override("font_size", 24)
	_placement_label.add_theme_color_override("font_color", Color(0.0, 0.94, 1.0, 0.9))
	vbox.add_child(_placement_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(560.0, 26.0)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.11, 0.14, 0.25, 1.0)
	bar_bg.set_corner_radius_all(13)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.0, 0.94, 1.0, 1.0)
	bar_fill.set_corner_radius_all(13)
	_progress_bar.add_theme_stylebox_override("background", bar_bg)
	_progress_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.text = "Simulating AdMob..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 24)
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.9))
	vbox.add_child(_status_label)
