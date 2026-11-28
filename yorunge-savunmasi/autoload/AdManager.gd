extends Node

signal ad_started(ad_type: String)
signal ad_finished(ad_type: String, rewarded: bool)

const MOCK_AD_DURATION: float = 1.0

var _is_showing: bool = false
var _layer: CanvasLayer
var _root_panel: ColorRect
var _card: PanelContainer
var _title_label: Label
var _badge_label: Label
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
	var place_key: String = "ad_place_%s" % placement.to_lower()
	var place_label: String = Localization.t(place_key)
	if place_label == place_key:
		place_label = placement.replace("_", " ").to_upper()
	_run_mock_ad(Localization.t("ad_rewarded"), place_label, MOCK_AD_DURATION, on_reward)


func show_interstitial(on_closed: Callable = Callable()) -> void:
	if _is_showing:
		return
	if SaveManager.ads_removed:
		if on_closed.is_valid():
			on_closed.call()
		ad_finished.emit("interstitial", false)
		return
	_run_mock_ad(Localization.t("ad_interstitial"), Localization.t("ad_post_run"), MOCK_AD_DURATION, on_closed)


func purchase_remove_ads() -> void:
	SaveManager.set_ads_removed(true)
	AudioManager.play_wave_clear()


func _run_mock_ad(ad_title: String, placement_text: String, duration: float, callback: Callable) -> void:
	_is_showing = true
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	ad_started.emit(ad_title)

	if _badge_label != null:
		_badge_label.text = Localization.t("ad_badge")
	_title_label.text = ad_title
	_placement_label.text = "MOCK SDK  •  %s" % placement_text
	_status_label.text = Localization.t("ad_simulating")
	_progress_bar.value = 0.0
	if _progress_bar is UIStyle.NeonBar:
		(_progress_bar as UIStyle.NeonBar).snap_trail_to_value()
	_layer.visible = true

	_sync_card_pivot()
	_sync_card_pivot.call_deferred()
	_card.scale = Vector2(0.88, 0.88)
	_root_panel.modulate.a = 0.0

	var open_tween: Tween = create_tween()
	open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	open_tween.set_parallel(true)
	open_tween.tween_property(_root_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	open_tween.tween_property(_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var bar_tween: Tween = create_tween()
	bar_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bar_tween.tween_property(_progress_bar, "value", 100.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await bar_tween.finished

	_status_label.text = Localization.t("ad_ready")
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


func _sync_card_pivot() -> void:
	if _card == null or not is_instance_valid(_card):
		return
	var target_size: Vector2 = _card.size
	if target_size.x <= 1.0 or target_size.y <= 1.0:
		target_size = _card.get_combined_minimum_size()
	_card.pivot_offset = target_size * 0.5


func _build_mock_ad_overlay() -> void:
	UIStyle.init_fonts()

	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.visible = false
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_root_panel = ColorRect.new()
	_root_panel.color = Color(0.02, 0.03, 0.08, 0.88)
	_root_panel.material = UIStyle.make_modal_blur_material()
	_root_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_root_panel)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_panel.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.custom_minimum_size = Vector2(740.0, 420.0)
	panel.configure_pixel("panel_popup_gold", 48, 46, Color(1.0, 0.82, 0.40, 0.34), 28)
	panel.resized.connect(_sync_card_pivot)
	_card = panel
	center.add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	_card.add_child(vbox)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 10)
	vbox.add_child(badge_row)

	badge_row.add_child(UIIcons.make_icon_rect("crystal", 28, Color.WHITE))

	var badge: Label = Label.new()
	badge.text = Localization.t("ad_badge")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(badge, 22, Color("#FFD166"), true)
	_badge_label = badge
	badge_row.add_child(badge)

	_title_label = Label.new()
	_title_label.text = "REWARDED AD"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_title_label, 44, UIStyle.COL_TEXT_BRIGHT, true)
	_title_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.82, 0.35, 0.36))
	_title_label.add_theme_constant_override("shadow_offset_x", 0)
	_title_label.add_theme_constant_override("shadow_offset_y", 0)
	_title_label.add_theme_constant_override("shadow_outline_size", 18)
	vbox.add_child(_title_label)

	var rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	rule.setup(Color("#FFD166"), true)
	vbox.add_child(rule)

	_placement_label = Label.new()
	_placement_label.text = "MOCK SDK"
	_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(_placement_label, 23, Color("#00F0FF"), true)
	vbox.add_child(_placement_label)

	var bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	bar.setup_bar(Color("#00A8E8"), Color("#00F0FF"), 26.0, false, false, "bar_fill_cyan")
	bar.custom_minimum_size = Vector2(580.0, 26.0)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	_progress_bar = bar
	vbox.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.text = "Simulating AdMob..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(_status_label, 24, UIStyle.COL_TEXT_SUB, true)
	vbox.add_child(_status_label)
