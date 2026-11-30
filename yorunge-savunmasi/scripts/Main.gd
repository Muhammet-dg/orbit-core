extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/Projectile.tscn")
const CRYSTAL_SCENE: PackedScene = preload("res://scenes/Crystal.tscn")
const FLOATING_TEXT_SCENE: PackedScene = preload("res://scenes/FloatingText.tscn")
const SUPPLY_COMET_SCENE: PackedScene = preload("res://scenes/SupplyComet.tscn")
const CRYSTAL_METEOR_SCENE: PackedScene = preload("res://scenes/CrystalMeteor.tscn")

const COL_BG_DARK: Color = Color("#020308")
const COL_PANEL: Color = Color(0.055, 0.075, 0.15, 0.94)
const COL_PANEL_LIGHT: Color = Color(0.085, 0.115, 0.22, 0.96)
const COL_CYAN: Color = Color("#00F0FF")
const COL_MAGENTA: Color = Color("#FF2E88")
const COL_GOLD: Color = Color("#FFD166")
const COL_PURPLE: Color = Color("#B95CFF")
const COL_TEXT: Color = Color("#F2F7FF")
const COL_MUTED: Color = Color("#8D9EC2")

const DANGER_VIGNETTE_SHADER: String = """
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(1.0, 0.10, 0.28, 1.0);
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * vec2(1.22, 0.96));
	float outer_edge = smoothstep(0.28, 0.74, dist);
	float rim_flash = smoothstep(0.52, 0.78, dist) * 0.42;
	float alpha = clamp((outer_edge * 0.78 + rim_flash) * intensity, 0.0, 0.88);
	vec3 col = mix(vignette_color.rgb, vec3(1.0, 0.34, 0.44), rim_flash * intensity);
	COLOR = vec4(col, alpha);
}
"""

@onready var _world: Node2D = $World
@onready var _camera: Camera2D = $World/Camera2D
@onready var _core: Core = $World/Core
@onready var _effects: EffectsManager = $World/EffectsManager
@onready var _wave_manager: WaveManager = $World/WaveManager
@onready var _enemy_container: Node2D = $World/EnemyContainer
@onready var _projectile_container: Node2D = $World/ProjectileContainer
@onready var _crystal_container: Node2D = $World/CrystalContainer
@onready var _text_container: Node2D = $World/TextContainer
@onready var _ui_layer: CanvasLayer = $UI

var _danger_flash: float = 0.0
var _vignette_mat: ShaderMaterial
var _vignette_rect: ColorRect
var _virtual_joystick: OrbitJoystick
var _hud_joystick_anchor: Control
var _drag_active: bool = false
var _drag_touch_index: int = -1
var _drag_mouse_active: bool = false
var _drag_last_screen_pos: Vector2 = Vector2.ZERO
var _use_mouse_drag_fallback: bool = false

# Main Menu UI refs
var _menu_root: Control
var _menu_outer_margin: MarginContainer
var _menu_crystals_label: Label
var _menu_title_label: Label
var _menu_title_rule: UIStyle.AccentDivider
var _menu_subtitle_label: Label
var _menu_best_label: Label
var _menu_settings_btn: UIStyle.GlowButton
var _menu_sound_btn: Button
var _menu_music_btn: Button
var _menu_haptics_btn: Button
var _menu_remove_ads_btn: Button
var _menu_upgrades_btn: UIStyle.GlowButton
var _menu_upgrades_dot: Panel
var _menu_missions_btn: UIStyle.GlowButton
var _menu_missions_dot: Panel
var _menu_skins_btn: UIStyle.GlowButton
var _menu_skins_dot: Panel
var _play_button: Button
var _play_pulse_tween: Tween
var _meta_cards: Dictionary = {}

var _settings_overlay: Control
var _settings_title_label: Label
var _settings_lang_label: Label
var _settings_lang_en_btn: UIStyle.GlowButton
var _settings_lang_tr_btn: UIStyle.GlowButton
var _settings_close_btn: UIStyle.GlowButton
var _upgrades_sheet_overlay: Control
var _upgrades_sheet_margin: MarginContainer
var _upgrades_sheet_panel: UIStyle.GlassPanel
var _upgrades_sheet_fade_tween: Tween
var _upgrades_sheet_slide_tween: Tween
var _upgrades_title_label: Label
var _upgrades_wallet_label: Label
var _upgrades_close_btn: UIStyle.GlowButton

# HUD refs
var _hud_root: Control
var _hud_top_margin: MarginContainer
var _hud_bottom_margin: MarginContainer
var _hud_wave_label: Label
var _hud_wave_bar: ProgressBar
var _hud_score_title_label: Label
var _hud_score_label: Label
var _hud_streak_badge: PanelContainer
var _hud_streak_label: Label
var _hud_streak_tween: Tween
var _hud_streak_ft: Node2D
var _ship_tier_ft: Node2D
var _hud_crystals_label: Label
var _hud_hp_tag_label: Label
var _hud_aegis_badge: PanelContainer
var _hud_aegis_label: Label
var _hud_hp_bar: ProgressBar
var _hud_hp_label: Label
var _hud_od_charge_row: HBoxContainer
var _hud_od_charge_bar: UIStyle.NeonBar
var _hud_od_charge_label: Label
var _modal_safe_margins: Array[MarginContainer] = []
var _hud_boss_box: PanelContainer
var _hud_boss_title_label: Label
var _hud_boss_bar: ProgressBar
var _hud_weekly_badge: PanelContainer
var _hud_weekly_label: Label
var _hud_2x_wave_badge: PanelContainer
var _hud_2x_wave_label: Label
var _hud_anomaly_box: UIStyle.GlassPanel
var _hud_anomaly_label: Label
var _hud_anomaly_bar: UIStyle.NeonBar
var _anomaly_layer: OrbitalAnomalyLayer
var _anomaly_tick_timer: float = 0.0
var _anomaly_meteor_index: int = 0
var _hud_upgrades_bar: HFlowContainer
var _starter_drop_btn: UIStyle.GlowButton
var _overdrive_btn: Button
var _boss_overdrive_ad_btn: Button
var _overdrive_active_box: PanelContainer
var _overdrive_active_label: Label
var _overdrive_active_bar: ProgressBar
var _overdrive_pulse_tween: Tween
var _boss_active: bool = false

# Banners
var _boss_banner: PanelContainer
var _wave_banner: Label

# Overlays
var _supply_pod_overlay: Control
var _pod_badge_label: Label
var _pod_title_label: Label
var _pod_sub_label: Label
var _pod_wallet_label: Label
var _pod_cards_box: VBoxContainer
var _pod_skip_btn: UIStyle.GlowButton

var _upgrade_overlay: Control
var _upg_badge_label: Label
var _upg_title_label: Label
var _upgrade_cards_box: VBoxContainer
var _reroll_button: Button
var _current_rolled_ids: Array[String] = []

var _pause_overlay: Control
var _pause_title_label: Label
var _pause_resume_btn: UIStyle.GlowButton
var _pause_sound_btn: Button
var _pause_restart_btn: UIStyle.GlowButton
var _pause_menu_btn: UIStyle.GlowButton

var _revive_overlay: Control
var _revive_title_label: Label
var _revive_sub_label: Label
var _revive_countdown_label: Label
var _revive_countdown_bar: ProgressBar
var _revive_btn: Button
var _revive_skip_btn: UIStyle.GlowButton
var _revive_time_left: float = 5.0
var _revive_active: bool = false

var _gameover_overlay: Control
var _go_title_label: Label
var _go_best_badge: Label
var _go_stat_labels: Dictionary = {}
var _go_wave_value: Label
var _go_score_value: Label
var _go_kills_value: Label
var _go_crystals_value: Label
var _go_build_panel: PanelContainer
var _go_build_title: Label
var _go_build_flow: HFlowContainer
var _go_cache_btn: Button
var _go_double_btn: Button
var _go_play_again_btn: UIStyle.GlowButton
var _go_menu_btn: UIStyle.GlowButton

var _missions_overlay: Control
var _missions_title_label: Label
var _missions_tab_missions_btn: UIStyle.GlowButton
var _missions_tab_codex_btn: UIStyle.GlowButton
var _missions_tab_page: VBoxContainer
var _codex_tab_page: VBoxContainer
var _missions_active_tab: int = 0
var _missions_weekly_box: VBoxContainer
var _missions_list_box: VBoxContainer
var _missions_streak_label: Label
var _missions_streak_btn: UIStyle.GlowButton
var _missions_wallet_label: Label
var _missions_close_btn: UIStyle.GlowButton

var _skins_overlay: Control
var _skins_title_label: Label
var _skins_sub_label: Label
var _skins_grid: GridContainer
var _skins_featured_box: VBoxContainer
var _skins_wallet_label: Label
var _skins_tier_buttons: Array[UIStyle.GlowButton] = []
var _skins_close_btn: UIStyle.GlowButton
var _skins_preview_tier: int = 1

var _death_sequence_running: bool = false
var _run_session_id: int = 0

# Purely visual UI animation/style helpers
var _menu_layout_box: VBoxContainer
var _menu_entrance_tween: Tween
var _menu_crystal_display: int = 0
var _menu_crystal_initialized: bool = false
var _menu_crystal_tween: Tween
var _hud_crystal_display: int = 0
var _hud_crystal_tween: Tween
var _hud_hp_icon: TextureRect
var _hud_hp_panel: UIStyle.GlassPanel
var _hud_hp_panel_key: String = ""
var _hud_streak_style_key: String = ""
var _overlay_tweens: Dictionary = {}
var _wave_banner_box: PanelContainer
var _wave_banner_top_rule: UIStyle.AccentDivider
var _wave_banner_bot_rule: UIStyle.AccentDivider
var _wave_banner_tween: Tween
var _boss_banner_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	_effects.camera = _camera
	_use_mouse_drag_fallback = (not OS.has_feature("mobile")) and (not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false)))

	_anomaly_layer = OrbitalAnomalyLayer.new()
	_world.add_child(_anomaly_layer)

	_connect_signals()
	_build_ui()
	_apply_localization()
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)
	_show_main_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_navigation()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not is_node_ready():
			return
		_reset_ship_drag()
		SaveManager.save_data()
		if GameManager.state == GameManager.GameState.PLAYING and not _death_sequence_running and not AdManager.is_ad_showing():
			_open_pause_menu()


func _connect_signals() -> void:
	_core.projectile_fired.connect(_on_core_projectile_fired)
	_core.frost_nova_emitted.connect(_on_core_frost_nova)
	_core.drone_impact.connect(_on_drone_impact)
	_core.beam_impact.connect(_on_beam_impact)
	_core.passive_fx_requested.connect(_on_core_passive_fx)

	_wave_manager.spawn_enemy_requested.connect(_on_spawn_enemy_requested)
	_wave_manager.boss_warning_started.connect(_on_boss_warning_started)
	_wave_manager.supply_comet_requested.connect(_on_supply_comet_requested)
	_wave_manager.orbital_anomaly_requested.connect(_on_orbital_anomaly_requested)
	_wave_manager.wave_progress_changed.connect(_on_wave_progress_changed)
	_wave_manager.wave_cleared.connect(_on_wave_cleared)

	GameManager.state_changed.connect(_on_game_state_changed)
	GameManager.hp_changed.connect(_on_hp_changed)
	GameManager.wave_changed.connect(_on_wave_changed)
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.run_crystals_changed.connect(_on_run_crystals_changed)
	GameManager.core_damaged_fx.connect(_on_core_damaged_fx)
	GameManager.core_destroyed.connect(_on_core_destroyed)
	GameManager.revive_triggered.connect(_on_revive_triggered)
	GameManager.upgrade_applied.connect(_on_upgrade_applied)
	GameManager.overdrive_changed.connect(_on_overdrive_changed)
	GameManager.overdrive_activated.connect(_on_overdrive_activated)
	GameManager.overdrive_ended.connect(_on_overdrive_ended)
	GameManager.streak_changed.connect(_on_streak_changed)
	GameManager.ship_tier_changed.connect(_on_ship_tier_changed)
	GameManager.aegis_shield_changed.connect(_on_aegis_shield_changed)
	GameManager.aegis_shield_broken.connect(_on_aegis_shield_broken)
	GameManager.anomaly_started.connect(_on_anomaly_started)
	GameManager.anomaly_updated.connect(_on_anomaly_updated)
	GameManager.anomaly_ended.connect(_on_anomaly_ended)
	GameManager.supply_pod_boost_changed.connect(_on_supply_pod_boost_changed)

	SaveManager.crystals_changed.connect(_on_saved_crystals_changed)
	SaveManager.meta_upgraded.connect(_on_meta_upgraded)
	SaveManager.settings_changed.connect(_refresh_settings_ui)
	SaveManager.missions_updated.connect(_on_missions_updated)
	SaveManager.skin_changed.connect(_on_skin_changed)
	SaveManager.mastery_updated.connect(_on_mastery_updated)
	SaveManager.weekly_updated.connect(_on_weekly_updated)
	SaveManager.codex_updated.connect(_on_codex_updated)


func _process(delta: float) -> void:
	# Update danger vignette (hit flash + low HP heartbeat)
	if _vignette_mat != null:
		_danger_flash = maxf(0.0, _danger_flash - delta * 2.6)
		var low_hp_pulse: float = 0.0
		if GameManager.state == GameManager.GameState.PLAYING:
			var hp_ratio: float = GameManager.current_hp / maxf(GameManager.max_hp, 1.0)
			if hp_ratio < 0.28 and hp_ratio > 0.0:
				low_hp_pulse = (0.28 - hp_ratio) * 1.4 * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008))
		_vignette_mat.set_shader_parameter("intensity", clampf(maxf(_danger_flash, low_hp_pulse), 0.0, 1.0))

	if _starter_drop_btn != null:
		var show_sd: bool = GameManager.can_use_starter_drop()
		if _starter_drop_btn.visible != show_sd:
			_starter_drop_btn.visible = show_sd

	if GameManager.state == GameManager.GameState.PLAYING and not _death_sequence_running and not get_tree().paused and GameManager.active_anomaly != GameManager.OrbitalAnomaly.NONE:
		_update_active_anomaly_effects(delta)

	# Revive 5-second countdown (paused cleanly while Mock Ad is showing)
	if _revive_active and GameManager.state == GameManager.GameState.REVIVE_PROMPT and not AdManager.is_ad_showing():
		_revive_time_left = maxf(0.0, _revive_time_left - delta)
		_revive_countdown_label.text = "%d" % maxi(1, int(ceil(_revive_time_left)))
		_revive_countdown_bar.value = (_revive_time_left / 5.0) * 100.0
		if _revive_time_left <= 0.0:
			_revive_active = false
			_hide_overlay(_revive_overlay)
			_finalize_game_over()


func _reset_ship_drag() -> void:
	_drag_active = false
	_drag_touch_index = -1
	_drag_mouse_active = false
	if _virtual_joystick != null:
		_virtual_joystick.reset_input()


func _screen_delta_to_world_delta(screen_delta: Vector2) -> Vector2:
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	return inv.basis_xform(screen_delta)


func _input(event: InputEvent) -> void:
	if not _drag_active:
		return
	if AdManager.is_ad_showing() or GameManager.state != GameManager.GameState.PLAYING or _death_sequence_running:
		_reset_ship_drag()
		return

	if event is InputEventScreenTouch:
		var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_ev.index == _drag_touch_index and not touch_ev.pressed:
			_reset_ship_drag()
	elif event is InputEventScreenDrag:
		var drag_ev: InputEventScreenDrag = event as InputEventScreenDrag
		if drag_ev.index == _drag_touch_index:
			var s_delta: Vector2 = drag_ev.position - _drag_last_screen_pos
			_drag_last_screen_pos = drag_ev.position
			_core.move_by_world_delta(_screen_delta_to_world_delta(s_delta) * 1.18)
	elif _use_mouse_drag_fallback and _drag_mouse_active:
		if event is InputEventMouseButton:
			var mb_ev: InputEventMouseButton = event as InputEventMouseButton
			if mb_ev.button_index == MOUSE_BUTTON_LEFT and not mb_ev.pressed:
				_reset_ship_drag()
		elif event is InputEventMouseMotion:
			var mm_ev: InputEventMouseMotion = event as InputEventMouseMotion
			var s_delta: Vector2 = mm_ev.position - _drag_last_screen_pos
			_drag_last_screen_pos = mm_ev.position
			_core.move_by_world_delta(_screen_delta_to_world_delta(s_delta) * 1.18)


func _unhandled_input(event: InputEvent) -> void:
	if AdManager.is_ad_showing():
		return

	if event.is_action_pressed("ui_cancel"):
		if _death_sequence_running:
			return
		if GameManager.state == GameManager.GameState.MENU:
			if _settings_overlay != null and _settings_overlay.visible:
				_hide_overlay(_settings_overlay)
				return
			if _upgrades_sheet_overlay != null and _upgrades_sheet_overlay.visible:
				_hide_overlay(_upgrades_sheet_overlay)
				return
			if _missions_overlay != null and _missions_overlay.visible:
				_hide_overlay(_missions_overlay)
				return
			if _skins_overlay != null and _skins_overlay.visible:
				_hide_overlay(_skins_overlay)
				return
		if GameManager.state == GameManager.GameState.PLAYING:
			_open_pause_menu()
			return
		elif GameManager.state == GameManager.GameState.PAUSED:
			_close_pause_menu()
			return
		elif _supply_pod_overlay != null and _supply_pod_overlay.visible:
			_close_supply_pod_to_upgrades()
			return

	if GameManager.state != GameManager.GameState.PLAYING or _death_sequence_running:
		return

	if not _drag_active:
		if event is InputEventScreenTouch:
			var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
			if touch_ev.pressed:
				_drag_active = true
				_drag_touch_index = touch_ev.index
				_drag_mouse_active = false
				_drag_last_screen_pos = touch_ev.position
		elif _use_mouse_drag_fallback and event is InputEventMouseButton:
			var mb_ev: InputEventMouseButton = event as InputEventMouseButton
			if mb_ev.button_index == MOUSE_BUTTON_LEFT and mb_ev.pressed:
				_drag_active = true
				_drag_touch_index = -1
				_drag_mouse_active = true
				_drag_last_screen_pos = mb_ev.position


func _on_joystick_aim_direction(_dir: Vector2) -> void:
	pass


# ---------------------------------------------------------------------------
# GAME FLOW & WORLD LIFECYCLE
# ---------------------------------------------------------------------------

func _clear_world_entities() -> void:
	for container: Node2D in [_enemy_container, _projectile_container, _crystal_container, _text_container]:
		for child: Node in container.get_children():
			child.queue_free()
	_effects.reset_effects()
	GameManager.clear_anomaly()
	if _anomaly_layer != null:
		_anomaly_layer.reset_visuals()
	if _hud_anomaly_box != null:
		_hud_anomaly_box.visible = false
	_anomaly_tick_timer = 0.0
	_boss_active = false
	AudioManager.set_boss_pulse_active(false)
	_hud_boss_box.visible = false
	if _boss_banner_tween != null and _boss_banner_tween.is_valid():
		_boss_banner_tween.kill()
	if _wave_banner_tween != null and _wave_banner_tween.is_valid():
		_wave_banner_tween.kill()
	if _hud_streak_tween != null and _hud_streak_tween.is_valid():
		_hud_streak_tween.kill()
	if _hud_streak_badge != null:
		_hud_streak_badge.visible = false
		_hud_streak_badge.modulate.a = 1.0
		_hud_streak_badge.scale = Vector2.ONE
	_boss_banner.visible = false
	_boss_banner.modulate.a = 1.0
	_boss_banner.scale = Vector2.ONE
	_wave_banner.visible = false
	if _wave_banner_box != null:
		_wave_banner_box.visible = false
	_stop_overdrive_btn_pulse()


func _handle_back_navigation() -> void:
	if AdManager.is_ad_showing() or _death_sequence_running:
		return
	match GameManager.state:
		GameManager.GameState.PLAYING:
			_open_pause_menu()
		GameManager.GameState.PAUSED:
			_close_pause_menu()
		GameManager.GameState.UPGRADE_SELECT:
			if _supply_pod_overlay != null and _supply_pod_overlay.visible:
				_close_supply_pod_to_upgrades()
		GameManager.GameState.REVIVE_PROMPT:
			_on_revive_skip_pressed()
		GameManager.GameState.GAME_OVER:
			_run_post_game_transition(_show_main_menu)
		GameManager.GameState.MENU:
			if _settings_overlay != null and _settings_overlay.visible:
				_hide_overlay(_settings_overlay)
			elif _upgrades_sheet_overlay != null and _upgrades_sheet_overlay.visible:
				_hide_overlay(_upgrades_sheet_overlay)
			elif _missions_overlay != null and _missions_overlay.visible:
				_hide_overlay(_missions_overlay)
			elif _skins_overlay != null and _skins_overlay.visible:
				_hide_overlay(_skins_overlay)
			else:
				get_tree().quit()


func _apply_safe_area_margins() -> void:
	var win_size: Vector2i = DisplayServer.window_get_size()
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var vis_size: Vector2 = get_viewport().get_visible_rect().size

	var top_inset: float = 0.0
	var bottom_inset: float = 0.0
	if win_size.y > 0 and safe_rect.size.y > 0:
		var scale_y: float = vis_size.y / float(win_size.y)
		top_inset = maxf(0.0, float(safe_rect.position.y) * scale_y)
		var raw_bottom: int = win_size.y - (safe_rect.position.y + safe_rect.size.y)
		bottom_inset = maxf(0.0, float(raw_bottom) * scale_y)

	var top_pad: int = maxi(48, int(ceil((top_inset + 16.0) / 8.0)) * 8)
	var bottom_pad: int = maxi(48, int(ceil((bottom_inset + 16.0) / 8.0)) * 8)

	if _hud_top_margin != null:
		_hud_top_margin.add_theme_constant_override("margin_top", top_pad)
	if _hud_bottom_margin != null:
		_hud_bottom_margin.add_theme_constant_override("margin_bottom", bottom_pad)
	if _menu_outer_margin != null:
		_menu_outer_margin.add_theme_constant_override("margin_top", top_pad)
		_menu_outer_margin.add_theme_constant_override("margin_bottom", bottom_pad)
	if _upgrades_sheet_margin != null:
		_upgrades_sheet_margin.add_theme_constant_override("margin_bottom", bottom_pad)
	for modal_margin: MarginContainer in _modal_safe_margins:
		if is_instance_valid(modal_margin):
			modal_margin.add_theme_constant_override("margin_top", top_pad)
			modal_margin.add_theme_constant_override("margin_bottom", bottom_pad)
	if _virtual_joystick != null and _virtual_joystick.visible and _hud_joystick_anchor != null:
		_virtual_joystick.set_home_anchor.call_deferred(_hud_joystick_anchor)


func _show_main_menu() -> void:
	_run_session_id += 1
	_death_sequence_running = false
	_revive_active = false
	_reset_ship_drag()
	_wave_manager.reset()
	_clear_world_entities()
	GameManager.set_state(GameManager.GameState.MENU)

	_core.scale = Vector2(1.48, 1.48)
	_core.position = Vector2(0.0, 32.0)

	_hud_root.visible = false
	if _supply_pod_overlay != null:
		_supply_pod_overlay.visible = false
	_upgrade_overlay.visible = false
	_pause_overlay.visible = false
	_revive_overlay.visible = false
	_gameover_overlay.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _upgrades_sheet_overlay != null:
		_upgrades_sheet_overlay.visible = false
	if _missions_overlay != null:
		_missions_overlay.visible = false
	if _skins_overlay != null:
		_skins_overlay.visible = false
	_menu_root.visible = true

	SaveManager.ensure_daily_missions_current()
	SaveManager.ensure_weekly_challenge_current()
	SaveManager.save_data()
	_refresh_menu_stats()
	_refresh_menu_theme()
	_refresh_missions_badge()
	_refresh_skins_badge()
	_refresh_settings_ui()
	_animate_menu_entrance()
	_start_play_button_pulse()


func _start_new_run(weekly_mode: bool = false) -> void:
	AudioManager.play_ui_click()
	_stop_play_button_pulse()
	SaveManager.save_data()
	_run_session_id += 1
	_death_sequence_running = false
	_revive_active = false
	_reset_ship_drag()
	_clear_world_entities()

	_core.scale = Vector2.ONE

	_menu_root.visible = false
	if _supply_pod_overlay != null:
		_supply_pod_overlay.visible = false
	_upgrade_overlay.visible = false
	_pause_overlay.visible = false
	_revive_overlay.visible = false
	_gameover_overlay.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _upgrades_sheet_overlay != null:
		_upgrades_sheet_overlay.visible = false
	if _missions_overlay != null:
		_missions_overlay.visible = false
	if _skins_overlay != null:
		_skins_overlay.visible = false
	_hud_root.visible = true
	_hud_crystal_display = 0

	GameManager.start_new_run(weekly_mode)
	if _hud_weekly_badge != null:
		_hud_weekly_badge.visible = weekly_mode
		if weekly_mode and _hud_weekly_label != null:
			var mid: String = str(GameManager.active_mutator.get("id", ""))
			_hud_weekly_label.text = Localization.tf("weekly_hud_badge", [WeeklyMutatorDatabase.get_mutator_title(mid)])
	if _hud_hp_bar is UIStyle.NeonBar:
		(_hud_hp_bar as UIStyle.NeonBar).snap_trail_to_value()
	_on_aegis_shield_changed(GameManager.aegis_shield_charges)
	if _hud_od_charge_bar != null:
		_hud_od_charge_bar.value = 0.0
		_hud_od_charge_bar.snap_trail_to_value()
	if _hud_od_charge_label != null:
		_hud_od_charge_label.text = "0%"
		_hud_od_charge_label.add_theme_color_override("font_color", COL_MAGENTA.lightened(0.22))
	_core.reset_for_run()
	_refresh_active_upgrades_strip()
	_refresh_overdrive_ui()
	_wave_manager.start_wave(GameManager.current_wave)
	if weekly_mode:
		var mut_id: String = str(GameManager.active_mutator.get("id", ""))
		_show_wave_banner(WeeklyMutatorDatabase.get_mutator_title(mut_id), COL_GOLD)
	else:
		_show_wave_banner(Localization.tf("hud_wave_fmt", [1]), COL_CYAN)


func _on_core_projectile_fired(pos: Vector2, dir: Vector2, damage: float, is_crit: bool, pierce: int, ricochet: int, weapon_style: int = CoreSkinDatabase.WeaponStyle.PULSE_BLASTER) -> void:
	var proj: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	_projectile_container.add_child(proj)
	proj.setup(pos, dir, damage, is_crit, pierce, ricochet, weapon_style)
	proj.impact_fx_requested.connect(_on_projectile_impact)
	proj.ricochet_fx_requested.connect(_on_projectile_ricochet)
	proj.splash_explosion_requested.connect(_on_projectile_splash)


func _on_projectile_impact(world_pos: Vector2, color: Color, is_crit: bool) -> void:
	_effects.spawn_impact_sparks(world_pos, color, is_crit)


func _on_projectile_ricochet(world_pos: Vector2, color: Color) -> void:
	_effects.spawn_shockwave(world_pos, 8.0, 62.0, color, 0.22, 4.2, 0.10)
	_effects.spawn_explosion(world_pos, color, 10, 260.0, 0.65)


func _on_projectile_splash(world_pos: Vector2, radius: float, color: Color) -> void:
	_effects.spawn_shockwave(world_pos, 14.0, radius, color, 0.32, 6.5, 0.14)
	_effects.spawn_explosion(world_pos, color, 18, 280.0, 0.95)
	GameManager.request_shake(5.0, 0.10)


func _on_core_passive_fx(world_pos: Vector2, color: Color, kind: String) -> void:
	if kind == "burn":
		_effects.spawn_impact_sparks(world_pos, color, false)
	elif kind == "heal":
		_effects.spawn_shockwave(_core.global_position, 44.0, 118.0, color, 0.45, 4.2, 0.08)


func _on_aegis_shield_changed(charges: int) -> void:
	if _hud_aegis_badge == null or _hud_aegis_label == null:
		return
	var has_shield: bool = charges > 0
	var was_visible: bool = _hud_aegis_badge.visible
	_hud_aegis_badge.visible = has_shield
	if has_shield:
		_hud_aegis_label.text = "x%d" % charges
		if not was_visible or charges >= 1:
			_sync_center_pivot(_hud_aegis_badge)
			_sync_center_pivot.call_deferred(_hud_aegis_badge)
			_hud_aegis_badge.scale = Vector2(1.22, 1.22)
			var tw: Tween = _hud_aegis_badge.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_hud_aegis_badge, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_aegis_shield_broken() -> void:
	var ship_pos: Vector2 = _core.global_position
	_effects.spawn_shockwave(ship_pos, 48.0, 240.0, COL_CYAN, 0.42, 10.0, 0.16)
	_effects.spawn_explosion(ship_pos, COL_CYAN, 26, 360.0, 1.15)
	if _text_container != null:
		var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
		_text_container.add_child(ft)
		ft.call("setup", Localization.t("ft_aegis_block"), ship_pos + Vector2(0.0, -90.0), COL_CYAN, true)


func _on_drone_impact(world_pos: Vector2, color: Color, is_cryo: bool) -> void:
	_effects.spawn_impact_sparks(world_pos, color, false)
	if is_cryo:
		_effects.spawn_shockwave(world_pos, 8.0, 56.0, color, 0.22, 3.8, 0.12)


func _on_beam_impact(world_pos: Vector2, color: Color) -> void:
	_effects.spawn_explosion(world_pos, color, 6, 220.0, 0.55)


func _on_supply_comet_requested(wave: int) -> void:
	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		return
	var comet: SupplyComet = SUPPLY_COMET_SCENE.instantiate() as SupplyComet
	_enemy_container.add_child(comet)
	comet.setup(wave, get_viewport().get_visible_rect().size)
	comet.damaged.connect(_on_comet_damaged)
	comet.destroyed.connect(_on_comet_destroyed)
	AudioManager.play_comet_spawn()
	_show_wave_banner(Localization.t("banner_supply_comet"), COL_GOLD)


func _on_comet_damaged(amount: float, is_crit: bool, hit_pos: Vector2) -> void:
	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	_text_container.add_child(ft)
	var dmg_int: int = maxi(1, int(round(amount)))
	var label_str: String = "%d!" % dmg_int if is_crit else "%d" % dmg_int
	ft.call("setup", label_str, hit_pos, COL_GOLD, is_crit)


func _on_comet_destroyed(world_pos: Vector2, wave: int) -> void:
	GameManager.record_supply_comet_destroyed()
	SaveManager.discover_codex_entry("enemy_comet")
	GameManager.add_overdrive_charge(18.0)
	AudioManager.play_wave_clear()
	_effects.spawn_explosion(world_pos, COL_GOLD, 42, 460.0, 1.55)
	_effects.spawn_shockwave(world_pos, 18.0, 260.0, COL_GOLD, 0.45, 9.0, 0.14)
	_effects.spawn_shockwave(world_pos, 10.0, 165.0, COL_CYAN, 0.34, 5.0)
	GameManager.request_shake(14.0, 0.25)

	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	_text_container.add_child(ft)
	ft.call("setup", Localization.t("ft_bonus_cache"), world_pos + Vector2(0.0, -24.0), COL_GOLD, true)

	var crystal_val: int = maxi(2, 1 + int(wave / 3))
	for _i: int in range(8):
		var crystal: Crystal = CRYSTAL_SCENE.instantiate() as Crystal
		_crystal_container.add_child(crystal)
		crystal.setup(world_pos, crystal_val, true)
		crystal.collected.connect(_on_crystal_collected)


func _on_orbital_anomaly_requested(anomaly_type: int, _wave: int) -> void:
	if GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0 or _death_sequence_running:
		return
	var duration: float = 9.2 if anomaly_type == GameManager.OrbitalAnomaly.METEOR_SHOWER else 8.8
	GameManager.start_anomaly(anomaly_type, duration)


func _on_anomaly_started(anomaly_type: int, _duration: float) -> void:
	_anomaly_meteor_index = 0
	AudioManager.play_anomaly_start()
	GameManager.request_shake(10.0, 0.24)
	_refresh_anomaly_hud_style(anomaly_type)

	var ship_pos: Vector2 = _core.global_position
	match anomaly_type:
		GameManager.OrbitalAnomaly.METEOR_SHOWER:
			_anomaly_tick_timer = 0.25
			_show_wave_banner(Localization.t("anomaly_meteor_banner"), COL_CYAN)
			_effects.spawn_shockwave(ship_pos, 40.0, 480.0, COL_CYAN, 0.45, 7.0, 0.08)
		GameManager.OrbitalAnomaly.SOLAR_STORM:
			_anomaly_tick_timer = 0.85
			_show_wave_banner(Localization.t("anomaly_solar_banner"), Color("#FF8A1E"))
			_effects.spawn_shockwave(ship_pos, 40.0, 540.0, Color("#FF8A1E"), 0.48, 8.0, 0.12)
		GameManager.OrbitalAnomaly.EMP_FIELD:
			_anomaly_tick_timer = 0.12
			_show_wave_banner(Localization.t("anomaly_emp_banner"), Color("#7DF9FF"))
			_effects.spawn_shockwave(ship_pos, 40.0, 560.0, Color("#7DF9FF"), 0.50, 8.5, 0.12)


func _on_anomaly_updated(_anomaly_type: int, time_ratio: float) -> void:
	if _hud_anomaly_bar != null:
		_hud_anomaly_bar.value = clampf(time_ratio * 100.0, 0.0, 100.0)


func _on_anomaly_ended(_anomaly_type: int) -> void:
	if _hud_anomaly_box != null:
		_hud_anomaly_box.visible = false
	_anomaly_tick_timer = 0.0


func _refresh_anomaly_hud_style(anomaly_type: int) -> void:
	if _hud_anomaly_box == null or _hud_anomaly_label == null or _hud_anomaly_bar == null:
		return
	if anomaly_type == GameManager.OrbitalAnomaly.NONE:
		_hud_anomaly_box.visible = false
		return

	_hud_anomaly_box.visible = true
	match anomaly_type:
		GameManager.OrbitalAnomaly.METEOR_SHOWER:
			_hud_anomaly_box.configure_pixel("panel_topbar", 22, 10, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.28), 14)
			_hud_anomaly_label.text = Localization.t("anomaly_meteor_hud")
			UIStyle.apply_display_font(_hud_anomaly_label, 18, COL_CYAN.lightened(0.12), false)
			_hud_anomaly_bar.setup_bar(Color("#00A8E8"), COL_CYAN, 14.0, false, false, "bar_fill_cyan")
		GameManager.OrbitalAnomaly.SOLAR_STORM:
			var solar_col: Color = Color("#FF8A1E")
			_hud_anomaly_box.configure_pixel("panel_topbar_gold", 22, 10, Color(solar_col.r, solar_col.g, solar_col.b, 0.30), 14)
			_hud_anomaly_label.text = Localization.t("anomaly_solar_hud")
			UIStyle.apply_display_font(_hud_anomaly_label, 18, COL_GOLD, false)
			_hud_anomaly_bar.setup_bar(solar_col, COL_GOLD, 14.0, false, false, "bar_fill_gold")
		GameManager.OrbitalAnomaly.EMP_FIELD:
			var emp_col: Color = Color("#7DF9FF")
			_hud_anomaly_box.configure_pixel("panel_topbar", 22, 10, Color(emp_col.r, emp_col.g, emp_col.b, 0.30), 14)
			_hud_anomaly_label.text = Localization.t("anomaly_emp_hud")
			UIStyle.apply_display_font(_hud_anomaly_label, 18, emp_col, false)
			_hud_anomaly_bar.setup_bar(COL_CYAN, emp_col, 14.0, false, false, "bar_fill_cyan")
	_hud_anomaly_bar.value = clampf((GameManager.anomaly_time_left / maxf(GameManager.anomaly_duration, 0.1)) * 100.0, 0.0, 100.0)
	_hud_anomaly_bar.snap_trail_to_value()


func _update_active_anomaly_effects(delta: float) -> void:
	_anomaly_tick_timer -= delta
	if _anomaly_tick_timer > 0.0:
		return

	match GameManager.active_anomaly:
		GameManager.OrbitalAnomaly.METEOR_SHOWER:
			_anomaly_tick_timer = 1.65
			_spawn_crystal_meteor(GameManager.current_wave)
		GameManager.OrbitalAnomaly.EMP_FIELD:
			_anomaly_tick_timer = 0.72
			var emp_dmg: float = GameManager.get_damage() * 0.24
			var zap_positions: Array[Vector2] = []
			var ship_pos: Vector2 = GameManager.player_position
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				if not (node is Enemy):
					continue
				var enemy: Enemy = node as Enemy
				if not enemy.is_alive():
					continue
				enemy.apply_slow(0.62, 0.95)
				zap_positions.append(enemy.global_position)
				var away_dir: Vector2 = (enemy.global_position - ship_pos).normalized()
				if away_dir == Vector2.ZERO:
					away_dir = Vector2.UP
				var push_dir: Vector2 = (away_dir + Vector2.UP * 0.75).normalized()
				enemy.take_damage(emp_dmg, push_dir, false, 0.15)
			if _anomaly_layer != null:
				_anomaly_layer.trigger_emp_pulse(zap_positions)
			if not zap_positions.is_empty():
				AudioManager.play_sfx("beam_tick", -14.0, 1.35, 1.55, 180)
		GameManager.OrbitalAnomaly.SOLAR_STORM:
			_anomaly_tick_timer = 1.15
			var singe_dmg: float = GameManager.get_damage() * 0.18
			var ship_pos_s: Vector2 = GameManager.player_position
			var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
			var hit_cap: int = 0
			for node: Node in enemies:
				if hit_cap >= 3:
					break
				if not (node is Enemy):
					continue
				var enemy: Enemy = node as Enemy
				if not enemy.is_alive():
					continue
				var away_dir_s: Vector2 = (enemy.global_position - ship_pos_s).normalized()
				if away_dir_s == Vector2.ZERO:
					away_dir_s = Vector2.UP
				var push_dir: Vector2 = (away_dir_s + Vector2.UP * 0.75).normalized()
				enemy.take_damage(singe_dmg, push_dir, false, 0.20)
				_effects.spawn_impact_sparks(enemy.global_position, Color("#FF8A1E"), false)
				hit_cap += 1


func _spawn_crystal_meteor(wave: int) -> void:
	var meteor: CrystalMeteor = CRYSTAL_METEOR_SCENE.instantiate() as CrystalMeteor
	_enemy_container.add_child(meteor)
	_anomaly_meteor_index += 1
	meteor.setup(wave, get_viewport().get_visible_rect().size, _anomaly_meteor_index)
	meteor.damaged.connect(_on_meteor_damaged)
	meteor.destroyed.connect(_on_meteor_destroyed)


func _on_meteor_damaged(amount: float, is_crit: bool, hit_pos: Vector2) -> void:
	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	_text_container.add_child(ft)
	var dmg_int: int = maxi(1, int(round(amount)))
	var label_str: String = "%d!" % dmg_int if is_crit else "%d" % dmg_int
	ft.call("setup", label_str, hit_pos, COL_CYAN, is_crit)


func _on_meteor_destroyed(world_pos: Vector2, wave: int) -> void:
	GameManager.add_overdrive_charge(8.5)
	AudioManager.play_explosion(false)
	_effects.spawn_explosion(world_pos, COL_CYAN, 26, 360.0, 1.25)
	_effects.spawn_shockwave(world_pos, 12.0, 175.0, COL_GOLD, 0.36, 6.5, 0.10)
	GameManager.request_shake(8.5, 0.16)

	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	_text_container.add_child(ft)
	ft.call("setup", Localization.t("ft_meteor_shatter"), world_pos + Vector2(0.0, -20.0), COL_CYAN, true)

	var crystal_val: int = maxi(1, int(wave / 3))
	for i: int in range(3):
		var crystal: Crystal = CRYSTAL_SCENE.instantiate() as Crystal
		_crystal_container.add_child(crystal)
		crystal.setup(world_pos, crystal_val, i == 0)
		crystal.collected.connect(_on_crystal_collected)


func _on_core_frost_nova(radius: float, _slow_factor: float, _slow_duration: float, _damage: float) -> void:
	var ship_pos: Vector2 = _core.global_position
	_effects.spawn_shockwave(ship_pos, 42.0, radius, Color(0.45, 1.45, 1.7, 1.0), 0.55, 8.0, 0.14)
	_effects.spawn_shockwave(ship_pos, 26.0, radius * 0.72, Color(0.95, 1.0, 1.0, 0.9), 0.42, 4.0)


func _on_spawn_enemy_requested(enemy_type: Enemy.EnemyType, wave: int, spawn_pos: Vector2) -> void:
	_spawn_enemy_instance(enemy_type, wave, spawn_pos, Vector2.ZERO)


func _spawn_enemy_instance(enemy_type: Enemy.EnemyType, wave: int, spawn_pos: Vector2, impulse: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	_enemy_container.add_child(enemy)
	enemy.setup(enemy_type, wave, spawn_pos, impulse)
	enemy.died.connect(_on_enemy_died)
	enemy.damaged.connect(_on_enemy_damaged)

	if enemy_type == Enemy.EnemyType.BOSS:
		enemy.boss_hp_changed.connect(_on_boss_hp_changed)
		enemy.boss_minion_requested.connect(_on_boss_minion_requested)
		enemy.armor_shattered.connect(_on_boss_armor_shattered)
		_boss_active = true
		AudioManager.set_boss_pulse_active(true)
		_hud_boss_box.visible = true
		_hud_boss_bar.value = 100.0
		_refresh_overdrive_ui()
	return enemy


func _on_boss_minion_requested(spawn_pos: Vector2) -> void:
	if GameManager.state != GameManager.GameState.PLAYING:
		return
	_wave_manager.register_extra_enemy()
	var burst_dir: Vector2 = Vector2(randf_range(-0.65, 0.65), 1.0).normalized()
	_spawn_enemy_instance(Enemy.EnemyType.SWARM, GameManager.current_wave, spawn_pos, burst_dir * 180.0)
	_effects.spawn_shockwave(spawn_pos, 6.0, 44.0, COL_MAGENTA, 0.25, 3.5)


func _on_boss_armor_shattered(world_pos: Vector2, color: Color) -> void:
	_effects.spawn_explosion(world_pos, color, 26, 360.0, 1.25)
	_effects.spawn_shockwave(world_pos, 40.0, 160.0, color, 0.36, 7.0)


func _on_enemy_damaged(_enemy: Enemy, amount: float, is_crit: bool, hit_pos: Vector2) -> void:
	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	_text_container.add_child(ft)
	var dmg_int: int = maxi(1, int(round(amount)))
	var label_str: String = "%d!" % dmg_int if is_crit else "%d" % dmg_int
	var col: Color = COL_GOLD if is_crit else Color(0.95, 0.98, 1.0, 0.96)
	ft.call("setup", label_str, hit_pos, col, is_crit)


func _on_enemy_died(enemy: Enemy) -> void:
	_wave_manager.notify_enemy_removed()

	var pos: Vector2 = enemy.global_position
	var col: Color = enemy.base_color
	var killed_by_player: bool = enemy.hp <= 0.0

	if enemy.is_boss():
		_boss_active = false
		AudioManager.set_boss_pulse_active(false)
		_hud_boss_box.visible = false
		_refresh_overdrive_ui()
		AudioManager.play_explosion(true)
		_effects.spawn_explosion(pos, COL_GOLD, 52, 520.0, 1.85)
		_effects.spawn_explosion(pos, COL_MAGENTA, 38, 420.0, 1.5)
		_effects.spawn_shockwave(pos, 24.0, 340.0, COL_GOLD, 0.55, 11.0, 0.16)
		_effects.spawn_shockwave(pos, 18.0, 240.0, COL_MAGENTA, 0.42, 7.0)
		GameManager.request_hitstop(0.20, 0.085)
		GameManager.request_shake(26.0, 0.42)
	else:
		if killed_by_player:
			AudioManager.play_explosion(false)
		var p_count: int = 24 if enemy.enemy_type == Enemy.EnemyType.TANK else 14
		var p_scale: float = 1.25 if enemy.enemy_type == Enemy.EnemyType.TANK else 0.9
		_effects.spawn_explosion(pos, col, p_count, 310.0, p_scale)
		_effects.spawn_shockwave(pos, enemy.radius * 0.4, enemy.radius * 2.6, col, 0.28, 4.5)
		if enemy.enemy_type == Enemy.EnemyType.TANK:
			GameManager.request_shake(7.5, 0.14)

	if not killed_by_player:
		return

	if enemy.is_boss():
		SaveManager.record_mission_progress("boss_kills", 1)
		SaveManager.record_career_boss_kill()

	var codex_id: String = CodexDatabase.enemy_type_to_codex_id(enemy.enemy_type)
	if not codex_id.is_empty():
		SaveManager.discover_codex_entry(codex_id)

	# Charge Overdrive ring on kill
	var od_gain: float = 35.0 if enemy.is_boss() else (9.5 if enemy.enemy_type == Enemy.EnemyType.TANK else 4.8)
	GameManager.add_overdrive_charge(od_gain)

	# Spawn splitter children on death (burst sideways & downward in vertical shooter format)
	if enemy.enemy_type == Enemy.EnemyType.SPLITTER:
		var split_session_id: int = _run_session_id
		var split_wave: int = enemy.wave_level
		for side: float in [-1.0, 1.0]:
			_wave_manager.register_extra_enemy()
			var split_dir: Vector2 = Vector2(side * 0.92, 0.36).normalized()
			_spawn_splitter_child_deferred.call_deferred(split_session_id, split_wave, pos + split_dir * 18.0, split_dir * 250.0)

	# Drop glowing magnetic crystals
	_spawn_crystals_for_enemy(enemy)


func _spawn_splitter_child_deferred(session_id: int, wave: int, spawn_pos: Vector2, impulse: Vector2) -> void:
	if session_id != _run_session_id or GameManager.state == GameManager.GameState.MENU or GameManager.state == GameManager.GameState.GAME_OVER:
		return
	_spawn_enemy_instance(Enemy.EnemyType.MINI_SPLITTER, wave, spawn_pos, impulse)


func _spawn_crystals_for_enemy(enemy: Enemy) -> void:
	var total_val: int = enemy.crystal_drop
	var shards: int = 1
	var large: bool = false
	if enemy.is_boss():
		shards = 12
		large = true
	elif enemy.enemy_type == Enemy.EnemyType.TANK:
		shards = 4
		large = true
	elif total_val >= 2:
		shards = 2

	var val_per_shard: int = maxi(1, int(ceil(float(total_val) / float(shards))))
	for _i: int in range(shards):
		var crystal: Crystal = CRYSTAL_SCENE.instantiate() as Crystal
		_crystal_container.add_child(crystal)
		crystal.setup(enemy.global_position, val_per_shard, large)
		crystal.collected.connect(_on_crystal_collected)


func _on_crystal_collected(world_pos: Vector2, color: Color, _amount: int) -> void:
	_effects.spawn_crystal_collect_burst(world_pos, color)


func _on_boss_warning_started(wave: int) -> void:
	AudioManager.play_boss_warning()
	GameManager.request_shake(14.0, 0.45)
	_show_boss_warning(wave)


func _on_boss_hp_changed(current_hp: float, maximum_hp: float) -> void:
	_hud_boss_bar.value = clampf((current_hp / maxf(maximum_hp, 1.0)) * 100.0, 0.0, 100.0)


func _on_wave_progress_changed(progress: float) -> void:
	_hud_wave_bar.value = clampf(progress * 100.0, 0.0, 100.0)


func _on_wave_cleared(wave: int) -> void:
	if _death_sequence_running or GameManager.current_hp <= 0.0:
		return
	for node: Node in get_tree().get_nodes_in_group("meteors"):
		if is_instance_valid(node):
			node.queue_free()
	for node: Node in get_tree().get_nodes_in_group("comets"):
		if is_instance_valid(node):
			node.queue_free()
	var ship_pos: Vector2 = _core.global_position
	_effects.spawn_shockwave(ship_pos, 45.0, 620.0, COL_CYAN, 0.65, 9.0, 0.08)
	_effects.spawn_shockwave(ship_pos, 26.0, 440.0, COL_GOLD, 0.50, 5.0)
	_show_wave_banner(Localization.tf("banner_wave_cleared", [wave]), COL_GOLD)
	if GameManager.is_boss_wave(wave):
		_open_supply_pod(wave)
	else:
		_open_upgrade_selection()


func _on_supply_pod_boost_changed(active_2x_wave: bool) -> void:
	if _hud_2x_wave_badge != null:
		_hud_2x_wave_badge.visible = active_2x_wave
	if _hud_2x_wave_label != null:
		_hud_2x_wave_label.text = Localization.t("pod_hud_2x")


func _on_core_damaged_fx() -> void:
	_danger_flash = 0.95
	_effects.spawn_shockwave(_core.global_position, 40.0, 165.0, COL_MAGENTA, 0.30, 7.0)


func _on_core_destroyed() -> void:
	if _death_sequence_running:
		return
	_death_sequence_running = true
	_reset_ship_drag()
	var ship_pos: Vector2 = _core.global_position
	var death_session_id: int = _run_session_id
	AudioManager.play_explosion(true)
	_effects.spawn_explosion(ship_pos, COL_CYAN, 48, 480.0, 1.7)
	_effects.spawn_explosion(ship_pos, COL_MAGENTA, 36, 400.0, 1.5)
	_effects.spawn_shockwave(ship_pos, 30.0, 440.0, COL_MAGENTA, 0.55, 11.0, 0.18)
	GameManager.request_shake(30.0, 0.48)

	var timer: SceneTreeTimer = get_tree().create_timer(0.55, true, false, true)
	await timer.timeout
	if not _death_sequence_running or death_session_id != _run_session_id or GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp > 0.0:
		return
	_death_sequence_running = false

	if not GameManager.revive_used:
		_open_revive_prompt()
	else:
		_finalize_game_over()


func _on_revive_triggered() -> void:
	var ship_pos: Vector2 = _core.global_position
	# Blast all active enemies upward and away from the spacecraft
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node is Enemy:
			var enemy: Enemy = node as Enemy
			var out_dir: Vector2 = (enemy.global_position - ship_pos).normalized()
			if out_dir == Vector2.ZERO:
				out_dir = Vector2.UP
			out_dir = (out_dir + Vector2.UP * 0.65).normalized()
			enemy.apply_pushback(out_dir * 820.0)
			enemy.apply_slow(0.45, 2.5)

	_effects.spawn_shockwave(ship_pos, 45.0, 820.0, COL_CYAN, 0.65, 14.0, 0.20)
	_effects.spawn_shockwave(ship_pos, 20.0, 560.0, COL_GOLD, 0.48, 8.0)
	_effects.spawn_explosion(ship_pos, COL_CYAN, 38, 440.0, 1.45)
	_show_wave_banner(Localization.t("banner_core_revived"), COL_CYAN)


func _finalize_game_over() -> void:
	GameManager.finish_run()
	_open_game_over()


# ---------------------------------------------------------------------------
# HUD & OVERLAY UPDATES
# ---------------------------------------------------------------------------

func _on_hp_changed(current: float, maximum: float) -> void:
	var ratio: float = clampf(current / maxf(maximum, 1.0), 0.0, 1.0)
	_hud_hp_bar.value = ratio * 100.0
	_hud_hp_label.text = "%d / %d" % [int(ceil(current)), int(round(maximum))]
	var status_col: Color = COL_CYAN
	var panel_key: String = "panel_topbar"
	if ratio < 0.28:
		status_col = COL_MAGENTA
		panel_key = "panel_topbar_pink"
	elif ratio < 0.55:
		status_col = COL_GOLD
		panel_key = "panel_topbar_gold"
	if _hud_hp_icon != null:
		_hud_hp_icon.modulate = Color(1.15, 0.55, 0.65, 1.0) if ratio < 0.28 else Color.WHITE
	_hud_hp_label.add_theme_color_override("font_color", COL_MAGENTA.lightened(0.2) if ratio < 0.28 else UIStyle.COL_TEXT_BRIGHT)
	if _hud_hp_panel != null and panel_key != _hud_hp_panel_key:
		_hud_hp_panel_key = panel_key
		_hud_hp_panel.configure_pixel(panel_key, 24, 16, Color(status_col.r, status_col.g, status_col.b, 0.28 if ratio < 0.28 else 0.14), 16)


func _on_wave_changed(wave: int) -> void:
	_hud_wave_label.text = Localization.tf("hud_wave_fmt", [wave])


func _on_score_changed(new_score: int) -> void:
	_hud_score_label.text = "%05d" % new_score


func _on_streak_changed(streak_count: int, multiplier: float, tiered_up: bool, was_reset: bool) -> void:
	if _hud_streak_badge == null or _hud_streak_label == null:
		return
	if _hud_streak_tween != null and _hud_streak_tween.is_valid():
		_hud_streak_tween.kill()

	if multiplier <= 1.0:
		if was_reset and _hud_streak_badge.visible:
			_hud_streak_label.text = Localization.t("hud_streak_lost")
			_hud_streak_label.add_theme_color_override("font_color", COL_MAGENTA.lightened(0.22))
			if _hud_streak_style_key != "lost":
				_hud_streak_style_key = "lost"
				_hud_streak_badge.add_theme_stylebox_override("panel", UIStyle.make_glow_stylebox(Color(0.14, 0.03, 0.08, 0.94), COL_MAGENTA, 2, 6, 14, 3, Color(COL_MAGENTA.r, COL_MAGENTA.g, COL_MAGENTA.b, 0.45), 10))
			_hud_streak_badge.modulate.a = 1.0
			_hud_streak_tween = create_tween()
			_hud_streak_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_hud_streak_tween.tween_interval(0.35)
			_hud_streak_tween.tween_property(_hud_streak_badge, "modulate:a", 0.0, 0.25)
			_hud_streak_tween.tween_callback(func() -> void:
				_hud_streak_badge.visible = false
				_hud_streak_badge.modulate.a = 1.0
			)
		else:
			_hud_streak_badge.visible = false
		return

	var tier_col: Color = COL_CYAN
	var tier_key: String = "t1"
	if multiplier >= 3.0:
		tier_col = Color("#FF5CA8")
		tier_key = "t3"
	elif multiplier >= 2.0:
		tier_col = COL_GOLD
		tier_key = "t2"

	_hud_streak_badge.visible = true
	_hud_streak_badge.modulate.a = 1.0
	if _hud_streak_style_key != tier_key:
		_hud_streak_style_key = tier_key
		_hud_streak_badge.add_theme_stylebox_override("panel", UIStyle.make_glow_stylebox(Color(0.03, 0.05, 0.13, 0.94), tier_col, 2, 6, 14, 3, Color(tier_col.r, tier_col.g, tier_col.b, 0.48), 10))
	_hud_streak_label.text = "x%.1f  •  %d" % [multiplier, streak_count]
	_hud_streak_label.add_theme_color_override("font_color", tier_col)

	if tiered_up:
		_sync_center_pivot(_hud_streak_badge)
		_sync_center_pivot.call_deferred(_hud_streak_badge)
		_hud_streak_badge.scale = Vector2(1.36, 1.36)
		_hud_streak_tween = create_tween()
		_hud_streak_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_hud_streak_tween.tween_property(_hud_streak_badge, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		if GameManager.state == GameManager.GameState.PLAYING and _text_container != null:
			if _hud_streak_ft != null and is_instance_valid(_hud_streak_ft):
				_hud_streak_ft.queue_free()
			var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
			_hud_streak_ft = ft
			_text_container.add_child(ft)
			ft.call("setup", Localization.tf("hud_streak_up", [multiplier]), _core.global_position + Vector2(0.0, -96.0), tier_col, true)


func _on_run_crystals_changed(new_amount: int) -> void:
	_animate_hud_crystals(new_amount)
	if _gameover_overlay.visible:
		_go_crystals_value.text = "+%d" % new_amount


func _on_saved_crystals_changed(_new_total: int) -> void:
	_refresh_menu_stats()
	if _missions_overlay != null and _missions_overlay.visible:
		_refresh_missions_tab_buttons()
		_rebuild_missions_content()
		_rebuild_codex_content()
	if _skins_overlay != null and _skins_overlay.visible:
		_rebuild_skins_content()


func _on_missions_updated() -> void:
	_refresh_missions_badge()
	if _missions_overlay != null and _missions_overlay.visible:
		_rebuild_missions_content()


func _on_skin_changed(_skin_id: String) -> void:
	_refresh_menu_theme()
	if _skins_overlay != null and _skins_overlay.visible:
		_rebuild_skins_content()


func _refresh_menu_theme() -> void:
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	var skin_accent: Color = skin["accent"] as Color
	# Calm platinum-silver base gently harmonized (26%) with the equipped core skin
	var subtle_accent: Color = Color("#8FA8C8").lerp(skin_accent, 0.26)

	if _menu_title_rule != null:
		_menu_title_rule.setup(Color(subtle_accent.r, subtle_accent.g, subtle_accent.b, 0.70), true)

	if _play_button != null and _play_button is UIStyle.GlowButton:
		var pb: UIStyle.GlowButton = _play_button as UIStyle.GlowButton
		pb.setup_style(subtle_accent, false, 46, 20, 32, 16, 16.0, 0.34, "play", 34, "panel_topbar")
		pb.set_surface_tint(Color(0.92, 0.96, 1.0, 0.98))
		pb.set_custom_colors(Color("#F4F8FF"), Color("#F4F8FF").lerp(skin_accent, 0.22))
		pb.set_hero_trim(true, subtle_accent)


func _on_mastery_updated(_skin_id: String) -> void:
	_refresh_skins_badge()
	if _skins_overlay != null and _skins_overlay.visible:
		_rebuild_skins_content()


func _on_weekly_updated() -> void:
	_refresh_missions_badge()
	_refresh_run_restart_buttons()
	if _missions_overlay != null and _missions_overlay.visible:
		_rebuild_missions_content()


func _on_codex_updated() -> void:
	_refresh_missions_badge()
	if _missions_overlay != null and _missions_overlay.visible:
		_refresh_missions_tab_buttons()
		_rebuild_codex_content()


func _refresh_skins_badge() -> void:
	if _menu_skins_dot != null:
		_menu_skins_dot.visible = SaveManager.get_claimable_mastery_count() > 0


func _on_ship_tier_changed(new_tier: int) -> void:
	if new_tier <= 1 or GameManager.state == GameManager.GameState.MENU:
		return
	var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
	var accent: Color = skin["accent"] as Color
	var ship_pos: Vector2 = _core.global_position
	_effects.spawn_shockwave(ship_pos, 64.0, 240.0, accent, 0.44, 7.0, 0.10)
	if _text_container != null:
		if _ship_tier_ft != null and is_instance_valid(_ship_tier_ft):
			_ship_tier_ft.queue_free()
		var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
		_ship_tier_ft = ft
		_text_container.add_child(ft)
		ft.call("setup", Localization.tf("ft_ship_tier", [new_tier]), ship_pos + Vector2(0.0, -110.0), accent, true)


func _refresh_missions_badge() -> void:
	if _menu_missions_btn == null:
		return
	var claimable: int = SaveManager.get_claimable_mission_count()
	_menu_missions_btn.text = Localization.t("menu_missions")
	if _menu_missions_dot != null:
		_menu_missions_dot.visible = claimable > 0


func _on_meta_upgraded(_upgrade_id: String, _new_level: int) -> void:
	_refresh_menu_stats()


func _on_upgrade_applied(_upgrade_id: String) -> void:
	_refresh_active_upgrades_strip()


func _refresh_menu_stats() -> void:
	if _menu_crystals_label == null:
		return
	_animate_menu_crystals(SaveManager.crystals)
	if _upgrades_wallet_label != null:
		_upgrades_wallet_label.text = "%d" % SaveManager.crystals
	_menu_best_label.text = Localization.tf("menu_best_wave", [SaveManager.best_wave])

	var any_affordable: bool = false
	for key_var: Variant in _meta_cards.keys():
		var uid: String = str(key_var)
		var refs: Dictionary = _meta_cards[uid] as Dictionary
		var lv_label: Label = refs["level"] as Label
		var cost_btn: Button = refs["button"] as Button
		var tile: UIStyle.GlassPanel = refs["tile"] as UIStyle.GlassPanel
		var pips: UIStyle.LevelPips = refs["pips"] as UIStyle.LevelPips
		var icon_badge: PanelContainer = refs["icon_badge"] as PanelContainer
		var icon_rect: TextureRect = refs["icon_rect"] as TextureRect
		var name_lbl: Label = refs["name"] as Label
		var stat_lbl: Label = refs["stat"] as Label
		var accent: Color = refs["accent"] as Color
		var card_key: String = str(refs["card_key"])
		var slot_key: String = str(refs["slot_key"])

		name_lbl.text = Localization.t("meta_%s_title" % uid)
		stat_lbl.text = Localization.t("meta_%s_stat" % uid)

		var lv: int = SaveManager.get_meta_level(uid)
		var max_lv: int = SaveManager.get_meta_max_level(uid)
		var maxed: bool = SaveManager.is_meta_maxed(uid)
		var affordable: bool = SaveManager.can_afford_meta(uid)
		if affordable:
			any_affordable = true

		pips.set_state(lv, max_lv, accent, affordable, maxed)
		icon_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		if maxed:
			lv_label.text = Localization.t("lv_max")
			lv_label.add_theme_color_override("font_color", COL_GOLD)
			name_lbl.add_theme_color_override("font_color", COL_GOLD.lightened(0.25))
			stat_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 0.94))
			icon_rect.modulate = Color.WHITE
			icon_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("slot_gold", 10, 10))
			tile.configure_pixel("card_gold", 22, 18, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.24), 16)

			cost_btn.text = Localization.t("btn_maxed")
			cost_btn.disabled = true
			if cost_btn is UIStyle.GlowButton:
				var gb: UIStyle.GlowButton = cost_btn as UIStyle.GlowButton
				gb.setup_style(COL_GOLD, false, 24, 14, 16, 12, 12.0, 0.24, "check", 26)
				gb.set_disabled_accent(COL_GOLD, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.62), "panel_topbar_gold")
		elif affordable:
			var cost: int = SaveManager.get_meta_cost(uid)
			lv_label.text = Localization.tf("lv_short", [lv, max_lv])
			lv_label.add_theme_color_override("font_color", accent)
			name_lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT_BRIGHT)
			stat_lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT_SUB)
			icon_rect.modulate = Color.WHITE
			icon_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(slot_key, 10, 10))
			tile.configure_pixel(card_key, 22, 18, Color(accent.r, accent.g, accent.b, 0.28), 18)

			cost_btn.disabled = false
			cost_btn.text = "%d" % cost
			if cost_btn is UIStyle.GlowButton:
				(cost_btn as UIStyle.GlowButton).setup_style(accent, true, 26, 14, 16, 12, 16.0, 0.42, "crystal", 28)
		else:
			var cost: int = SaveManager.get_meta_cost(uid)
			lv_label.text = Localization.tf("lv_short", [lv, max_lv])
			lv_label.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.72))
			name_lbl.add_theme_color_override("font_color", Color(0.76, 0.83, 0.94, 0.90))
			stat_lbl.add_theme_color_override("font_color", Color(0.60, 0.69, 0.84, 0.88))
			icon_rect.modulate = Color(0.56, 0.60, 0.72, 0.74)
			icon_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("slot_dim", 10, 10))
			tile.configure_pixel("card_dim", 22, 18, Color(0.0, 0.0, 0.0, 0.0), 0, Color(0.84, 0.88, 0.96, 0.90))

			cost_btn.disabled = true
			cost_btn.text = "%d" % cost
			if cost_btn is UIStyle.GlowButton:
				(cost_btn as UIStyle.GlowButton).setup_style(accent, false, 26, 14, 16, 12, 8.0, 0.0, "crystal", 26)

	if _menu_upgrades_dot != null:
		_menu_upgrades_dot.visible = any_affordable


func _apply_localization() -> void:
	# Main Menu
	if _menu_subtitle_label != null:
		_menu_subtitle_label.text = Localization.t("menu_subtitle")
	if _play_button != null:
		_play_button.text = Localization.t("menu_play")
	if _menu_upgrades_btn != null:
		_menu_upgrades_btn.text = Localization.t("menu_upgrades")
	if _menu_missions_btn != null:
		_menu_missions_btn.text = Localization.t("menu_missions")
	if _menu_skins_btn != null:
		_menu_skins_btn.text = Localization.t("menu_skins")

	# Settings & Upgrades Sheet
	if _settings_title_label != null:
		_settings_title_label.text = Localization.t("settings_title")
	if _settings_lang_label != null:
		_settings_lang_label.text = Localization.t("settings_language_label")
	if _settings_close_btn != null:
		_settings_close_btn.text = Localization.t("btn_close")
	if _upgrades_title_label != null:
		_upgrades_title_label.text = Localization.t("upgrades_title")
	if _upgrades_close_btn != null:
		_upgrades_close_btn.text = Localization.t("btn_close")

	# Missions & Skins Overlays
	if _missions_title_label != null:
		_missions_title_label.text = Localization.t("missions_title")
	if _missions_close_btn != null:
		_missions_close_btn.text = Localization.t("btn_close")
	if _skins_title_label != null:
		_skins_title_label.text = Localization.t("skins_title")
	if _skins_sub_label != null:
		_skins_sub_label.text = Localization.t("skins_subtitle")
	for idx_t: int in range(_skins_tier_buttons.size()):
		_skins_tier_buttons[idx_t].text = Localization.tf("lv_single", [idx_t + 1])
	if _skins_close_btn != null:
		_skins_close_btn.text = Localization.t("btn_close")

	# HUD
	if _hud_wave_label != null:
		_hud_wave_label.text = Localization.tf("hud_wave_fmt", [maxi(1, GameManager.current_wave)])
	if _hud_score_title_label != null:
		_hud_score_title_label.text = Localization.t("hud_score")
	if _hud_boss_title_label != null:
		_hud_boss_title_label.text = Localization.t("hud_boss_bar")
	if _overdrive_btn != null:
		_overdrive_btn.text = Localization.t("hud_overdrive_btn")
	if _hud_hp_tag_label != null:
		_hud_hp_tag_label.text = Localization.t("hud_core_hp")
	if _hud_2x_wave_label != null:
		_hud_2x_wave_label.text = Localization.t("pod_hud_2x")

	# Post-Boss Supply Pod
	if _pod_badge_label != null:
		_pod_badge_label.text = Localization.t("pod_badge")
	if _pod_title_label != null:
		_pod_title_label.text = Localization.t("pod_title")
	if _pod_sub_label != null:
		_pod_sub_label.text = Localization.t("pod_subtitle")
	if _pod_skip_btn != null:
		_pod_skip_btn.text = Localization.t("pod_skip")

	# Upgrade Selection
	if _upg_badge_label != null:
		_upg_badge_label.text = Localization.t("upg_badge")
	if _upg_title_label != null:
		_upg_title_label.text = Localization.t("upg_title")

	# Pause
	if _pause_title_label != null:
		_pause_title_label.text = Localization.t("pause_title")
	if _pause_resume_btn != null:
		_pause_resume_btn.text = Localization.t("pause_resume")
	if _pause_restart_btn != null:
		_pause_restart_btn.text = Localization.t("pause_restart")
	if _pause_menu_btn != null:
		_pause_menu_btn.text = Localization.t("pause_main_menu")

	# Revive
	if _revive_title_label != null:
		_revive_title_label.text = Localization.t("revive_title")
	if _revive_sub_label != null:
		_revive_sub_label.text = Localization.t("revive_subtitle")
	if _revive_skip_btn != null:
		_revive_skip_btn.text = Localization.t("revive_skip")

	# Game Over
	if _go_title_label != null:
		_go_title_label.text = Localization.t("go_title")
	if _go_best_badge != null:
		_go_best_badge.text = Localization.t("go_new_best")
	if _go_stat_labels.has("reached"):
		(_go_stat_labels["reached"] as Label).text = Localization.t("go_stat_reached")
	if _go_stat_labels.has("score"):
		(_go_stat_labels["score"] as Label).text = Localization.t("go_stat_score")
	if _go_stat_labels.has("destroyed"):
		(_go_stat_labels["destroyed"] as Label).text = Localization.t("go_stat_destroyed")
	if _go_stat_labels.has("crystals"):
		(_go_stat_labels["crystals"] as Label).text = Localization.t("go_stat_crystals")
	if _go_play_again_btn != null:
		_go_play_again_btn.text = Localization.t("go_play_again")
	if _go_menu_btn != null:
		_go_menu_btn.text = Localization.t("go_main_menu")
	if _go_build_title != null:
		_go_build_title.text = Localization.t("go_run_build")

	# Dynamic panels & buttons
	_refresh_menu_stats()
	_refresh_menu_theme()
	_refresh_missions_badge()
	_refresh_overdrive_ui()
	_refresh_run_restart_buttons()
	if _hud_anomaly_box != null and _hud_anomaly_box.visible:
		_refresh_anomaly_hud_style(GameManager.active_anomaly)
	if _missions_overlay != null and _missions_overlay.visible:
		_refresh_missions_tab_buttons()
		_rebuild_missions_content()
		_rebuild_codex_content()
	if _skins_overlay != null and _skins_overlay.visible:
		_rebuild_skins_content()


func _refresh_settings_ui() -> void:
	Localization.set_language(SaveManager.language)

	var sfx_on: bool = SaveManager.sound_enabled
	var sfx_txt: String = Localization.t("settings_sfx_on") if sfx_on else Localization.t("settings_sfx_off")
	var sfx_icon: String = "sound_on" if sfx_on else "sound_off"
	var sfx_col: Color = COL_CYAN if sfx_on else Color("#6C7D9C")

	if _menu_sound_btn != null:
		_menu_sound_btn.text = sfx_txt
		if _menu_sound_btn is UIStyle.GlowButton:
			(_menu_sound_btn as UIStyle.GlowButton).setup_style(sfx_col, false, 26, 16, 22, 14, 12.0, 0.24 if sfx_on else 0.0, sfx_icon, 32, "panel_topbar" if sfx_on else "btn_gray")
	if _pause_sound_btn != null:
		_pause_sound_btn.text = Localization.t("pause_sound_on") if sfx_on else Localization.t("pause_sound_off")
		if _pause_sound_btn is UIStyle.GlowButton:
			(_pause_sound_btn as UIStyle.GlowButton).setup_style(COL_GOLD if sfx_on else Color("#6C7D9C"), false, 28, 18, 24, 14, 14.0, 0.24 if sfx_on else 0.0, sfx_icon, 32, "panel_topbar_gold" if sfx_on else "btn_gray")

	var music_on: bool = SaveManager.music_enabled
	if _menu_music_btn != null:
		_menu_music_btn.text = Localization.t("settings_music_on") if music_on else Localization.t("settings_music_off")
		if _menu_music_btn is UIStyle.GlowButton:
			(_menu_music_btn as UIStyle.GlowButton).setup_style(COL_CYAN if music_on else Color("#6C7D9C"), false, 24, 16, 20, 14, 10.0, 0.20 if music_on else 0.0, "music", 30, "panel_topbar" if music_on else "btn_gray")

	var haptics_on: bool = SaveManager.haptics_enabled
	if _menu_haptics_btn != null:
		_menu_haptics_btn.text = Localization.t("settings_haptics_on") if haptics_on else Localization.t("settings_haptics_off")
		if _menu_haptics_btn is UIStyle.GlowButton:
			(_menu_haptics_btn as UIStyle.GlowButton).setup_style(COL_CYAN if haptics_on else Color("#6C7D9C"), false, 24, 16, 20, 14, 10.0, 0.20 if haptics_on else 0.0, "haptics", 30, "panel_topbar" if haptics_on else "btn_gray")

	var is_tr: bool = SaveManager.language == Localization.LANG_TR
	if _settings_lang_en_btn != null:
		_settings_lang_en_btn.setup_style(COL_CYAN, not is_tr, 25, 16, 18, 12, 14.0 if not is_tr else 8.0, 0.36 if not is_tr else 0.14, "", 0, "btn_cyan" if not is_tr else "panel_topbar")
	if _settings_lang_tr_btn != null:
		_settings_lang_tr_btn.setup_style(COL_CYAN, is_tr, 25, 16, 18, 12, 14.0 if is_tr else 8.0, 0.36 if is_tr else 0.14, "", 0, "btn_cyan" if is_tr else "panel_topbar")

	if _menu_remove_ads_btn != null:
		if SaveManager.ads_removed:
			_menu_remove_ads_btn.text = Localization.t("settings_no_ads")
			_menu_remove_ads_btn.disabled = true
			if _menu_remove_ads_btn is UIStyle.GlowButton:
				var ab: UIStyle.GlowButton = _menu_remove_ads_btn as UIStyle.GlowButton
				ab.setup_style(UIStyle.COL_EMERALD, false, 26, 16, 22, 14, 10.0, 0.16, "check", 30)
				ab.set_disabled_accent(UIStyle.COL_EMERALD, Color(UIStyle.COL_EMERALD.r, UIStyle.COL_EMERALD.g, UIStyle.COL_EMERALD.b, 0.48), "panel_topbar")
		else:
			_menu_remove_ads_btn.text = Localization.t("settings_remove_ads")
			_menu_remove_ads_btn.disabled = false
			if _menu_remove_ads_btn is UIStyle.GlowButton:
				(_menu_remove_ads_btn as UIStyle.GlowButton).setup_style(COL_GOLD, false, 26, 16, 22, 14, 14.0, 0.28, "no_ads", 32, "panel_topbar_gold")

	_apply_localization()


func _refresh_active_upgrades_strip() -> void:
	for child: Node in _hud_upgrades_bar.get_children():
		child.queue_free()

	for item: Dictionary in UpgradeDatabase.get_all_upgrade_entries():
		var uid: String = str(item["id"])
		var stacks: int = int(GameManager.acquired_upgrades.get(uid, 0))
		if stacks <= 0:
			continue
		var is_evo: bool = int(item["rarity"]) == UpgradeDatabase.Rarity.EVOLUTION
		var rarity: int = int(item["rarity"])
		var col: Color = UpgradeDatabase.get_rarity_color(rarity)
		var chip_key: String = "panel_topbar_pink" if is_evo else ("panel_topbar_gold" if rarity == UpgradeDatabase.Rarity.EPIC else "panel_topbar")
		var pill: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		pill.configure_pixel(chip_key, 12, 8, Color(col.r, col.g, col.b, 0.24 if is_evo else 0.14), 10 if is_evo else 6)
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 8)
		pill.add_child(hbox)

		var icon: UpgradeIcon = UpgradeIcon.new()
		icon.custom_minimum_size = Vector2(28.0, 28.0)
		icon.setup(uid, col)
		hbox.add_child(icon)

		var lbl: Label = Label.new()
		lbl.text = "★" if is_evo else "x%d" % stacks
		UIStyle.apply_display_font(lbl, 18, COL_GOLD if is_evo else col.lightened(0.12), is_evo)
		hbox.add_child(lbl)

		_hud_upgrades_bar.add_child(pill)


func _on_game_state_changed(new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.PLAYING:
		_reset_ship_drag()
	_refresh_overdrive_ui()


func _on_overdrive_changed(charge_ratio: float, is_active: bool, time_ratio: float) -> void:
	if is_active:
		_overdrive_active_bar.value = time_ratio * 100.0
		_overdrive_active_label.text = Localization.tf("hud_overdrive_beam", [GameManager.overdrive_time_left])
	elif _hud_od_charge_bar != null:
		var pct: float = clampf(charge_ratio * 100.0, 0.0, 100.0)
		_hud_od_charge_bar.value = pct
		if _hud_od_charge_label != null:
			_hud_od_charge_label.text = "%d%%" % int(round(pct))
			_hud_od_charge_label.add_theme_color_override("font_color", COL_GOLD if pct >= 100.0 else COL_MAGENTA.lightened(0.22))
	_refresh_overdrive_ui()


func _on_overdrive_activated() -> void:
	var ship_pos: Vector2 = _core.global_position
	_effects.spawn_shockwave(ship_pos, 42.0, 620.0, COL_MAGENTA, 0.50, 12.0, 0.16)
	_effects.spawn_shockwave(ship_pos, 24.0, 420.0, COL_GOLD, 0.38, 7.0)
	_show_wave_banner(Localization.t("banner_overdrive"), COL_MAGENTA)
	_refresh_overdrive_ui()


func _on_overdrive_ended() -> void:
	_refresh_overdrive_ui()


func _refresh_overdrive_ui() -> void:
	if _overdrive_btn == null:
		return
	var is_playing: bool = GameManager.state == GameManager.GameState.PLAYING
	var active: bool = is_playing and GameManager.overdrive_active
	var ready: bool = is_playing and GameManager.is_overdrive_ready()
	var show_boss_ad: bool = is_playing and _boss_active and GameManager.can_use_boss_overdrive_ad()

	_overdrive_active_box.visible = active
	_overdrive_btn.visible = ready
	_boss_overdrive_ad_btn.visible = show_boss_ad
	if _hud_od_charge_row != null:
		_hud_od_charge_row.visible = is_playing and not active
	if show_boss_ad:
		_boss_overdrive_ad_btn.text = Localization.t("hud_boss_od_free") if SaveManager.ads_removed else Localization.t("hud_boss_od_ad")
	if _starter_drop_btn != null:
		_starter_drop_btn.visible = GameManager.can_use_starter_drop()
		_starter_drop_btn.text = Localization.t("starter_drop_free") if SaveManager.ads_removed else Localization.t("starter_drop_ad")

	if ready:
		_start_overdrive_btn_pulse()
	else:
		_stop_overdrive_btn_pulse()


func _start_overdrive_btn_pulse() -> void:
	if _overdrive_pulse_tween != null and _overdrive_pulse_tween.is_valid():
		return
	_sync_center_pivot(_overdrive_btn)
	_sync_center_pivot.call_deferred(_overdrive_btn)
	_overdrive_pulse_tween = create_tween()
	_overdrive_pulse_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_overdrive_pulse_tween.set_loops()
	_overdrive_pulse_tween.tween_property(_overdrive_btn, "scale", Vector2(1.06, 1.06), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_overdrive_pulse_tween.tween_property(_overdrive_btn, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_overdrive_btn_pulse() -> void:
	if _overdrive_pulse_tween != null and _overdrive_pulse_tween.is_valid():
		_overdrive_pulse_tween.kill()
	if _overdrive_btn != null:
		_overdrive_btn.scale = Vector2.ONE


func _on_overdrive_btn_pressed() -> void:
	if _death_sequence_running:
		return
	GameManager.activate_overdrive()


func _on_boss_overdrive_ad_pressed() -> void:
	if _death_sequence_running or not GameManager.can_use_boss_overdrive_ad():
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("instant_overdrive", func() -> void:
		GameManager.grant_instant_boss_overdrive()
	)


func _on_starter_drop_pressed() -> void:
	if _death_sequence_running or not GameManager.can_use_starter_drop():
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("starter_drop", func() -> void:
		var card: Dictionary = GameManager.claim_starter_drop()
		if not card.is_empty():
			AudioManager.play_evolution()
			_effects.spawn_shockwave(_core.global_position, 42.0, 520.0, COL_GOLD, 0.50, 9.0, 0.12)
			var card_title: String = UpgradeDatabase.get_upgrade_title(card)
			_show_wave_banner(Localization.tf("starter_drop_banner", [card_title]), COL_GOLD)
		_refresh_overdrive_ui()
	)


# ---------------------------------------------------------------------------
# POST-BOSS TACTICAL SUPPLY POD
# ---------------------------------------------------------------------------

func _open_supply_pod(wave: int) -> void:
	GameManager.set_state(GameManager.GameState.UPGRADE_SELECT)
	if _pod_wallet_label != null:
		_pod_wallet_label.text = "%d" % GameManager.run_crystals
	_populate_supply_pod_cards(wave)
	_show_overlay(_supply_pod_overlay)


func _populate_supply_pod_cards(wave: int) -> void:
	if _pod_cards_box == null:
		return
	for child: Node in _pod_cards_box.get_children():
		child.queue_free()

	var offers: Array[Dictionary] = [
		{
			"id": "shield_charge",
			"title": Localization.t("pod_shield_title"),
			"desc": Localization.t("pod_shield_desc"),
			"icon": "shield",
			"accent": COL_CYAN,
			"card_key": "card_cyan",
			"slot_key": "slot_cyan",
		},
		{
			"id": "full_repair",
			"title": Localization.t("pod_repair_title"),
			"desc": Localization.t("pod_repair_desc"),
			"icon": "heart_pulse",
			"accent": UIStyle.COL_EMERALD,
			"card_key": "card_green",
			"slot_key": "slot_green",
		},
		{
			"id": "next_wave_2x",
			"title": Localization.t("pod_2x_title"),
			"desc": Localization.t("pod_2x_desc"),
			"icon": "crystal",
			"accent": COL_GOLD,
			"card_key": "card_gold",
			"slot_key": "slot_gold",
		},
	]

	for idx: int in range(offers.size()):
		var offer: Dictionary = offers[idx]
		var boost_id: String = str(offer["id"])
		var accent: Color = offer["accent"] as Color
		var cost: int = GameManager.get_supply_pod_cost(boost_id, wave)
		var can_afford: bool = GameManager.run_crystals >= cost

		var card: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		card.configure_pixel(str(offer["card_key"]), 26, 20, Color(accent.r, accent.g, accent.b, 0.24), 16)
		_pod_cards_box.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 14)
		card.add_child(cv)

		var top_r: HBoxContainer = HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		top_r.add_theme_constant_override("separation", 16)
		cv.add_child(top_r)

		var icon_slot: PanelContainer = PanelContainer.new()
		icon_slot.custom_minimum_size = Vector2(68.0, 68.0)
		icon_slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_slot.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(str(offer["slot_key"]), 12, 12))
		icon_slot.add_child(UIIcons.make_icon_rect(str(offer["icon"]), 38, Color.WHITE))
		top_r.add_child(icon_slot)

		var txt_v: VBoxContainer = VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_v.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_v.add_theme_constant_override("separation", 4)
		top_r.add_child(txt_v)

		var title_lbl: Label = Label.new()
		title_lbl.text = str(offer["title"])
		UIStyle.apply_display_font(title_lbl, 25, accent.lightened(0.16), true)
		txt_v.add_child(title_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(offer["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.apply_body_font(desc_lbl, 20, UIStyle.COL_TEXT_SUB, false)
		txt_v.add_child(desc_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_row.add_theme_constant_override("separation", 14)
		cv.add_child(btn_row)

		var buy_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		buy_btn.text = "%d" % cost
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_btn.custom_minimum_size = Vector2(0.0, 82.0)
		buy_btn.disabled = not can_afford
		if can_afford:
			buy_btn.setup_style(accent, true, 24, 14, 16, 10, 14.0, 0.36, "crystal", 26)
			_attach_button_juice(buy_btn)
			buy_btn.pressed.connect(func() -> void:
				_claim_supply_pod_boost(boost_id, false)
			)
		else:
			buy_btn.setup_style(accent, false, 24, 14, 16, 10, 0.0, 0.0, "crystal", 26, "btn_gray")
		btn_row.add_child(buy_btn)

		var ad_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		ad_btn.text = Localization.t("pod_free_no_ads") if SaveManager.ads_removed else Localization.t("pod_free_ad")
		ad_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ad_btn.custom_minimum_size = Vector2(0.0, 82.0)
		ad_btn.setup_style(COL_GOLD, true, 22, 14, 16, 10, 16.0, 0.40, "star", 24, "btn_gold")
		_attach_button_juice(ad_btn)
		ad_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			AdManager.show_rewarded("supply_pod", func() -> void:
				_claim_supply_pod_boost(boost_id, true)
			)
		)
		btn_row.add_child(ad_btn)

		card.modulate.a = 0.0
		card.scale = Vector2(0.90, 0.90)
		var tw: Tween = card.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(float(idx) * 0.075)
		tw.set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _claim_supply_pod_boost(boost_id: String, via_ad: bool) -> void:
	if not GameManager.apply_supply_pod_boost(boost_id, via_ad):
		return
	var fx_col: Color = COL_CYAN if boost_id == "shield_charge" else (UIStyle.COL_EMERALD if boost_id == "full_repair" else COL_GOLD)
	_effects.spawn_shockwave(_core.global_position, 40.0, 480.0, fx_col, 0.45, 8.0, 0.12)
	_close_supply_pod_to_upgrades()


func _close_supply_pod_to_upgrades() -> void:
	if _supply_pod_overlay != null and _supply_pod_overlay.visible:
		_hide_overlay(_supply_pod_overlay)
	_open_upgrade_selection()


# ---------------------------------------------------------------------------
# UPGRADE CARD SELECTION
# ---------------------------------------------------------------------------

func _open_upgrade_selection() -> void:
	GameManager.set_state(GameManager.GameState.UPGRADE_SELECT)
	_current_rolled_ids.clear()
	_populate_upgrade_cards([])
	_update_reroll_button()
	_show_overlay(_upgrade_overlay)


func _populate_upgrade_cards(exclude_ids: Array[String]) -> void:
	for child: Node in _upgrade_cards_box.get_children():
		child.queue_free()

	var cards: Array[Dictionary] = UpgradeDatabase.roll_cards(3, GameManager.acquired_upgrades, exclude_ids)
	_current_rolled_ids.clear()

	for idx: int in range(cards.size()):
		var data: Dictionary = cards[idx]
		var uid: String = str(data["id"])
		_current_rolled_ids.append(uid)
		var card: Control = _create_upgrade_card_widget(data)
		_upgrade_cards_box.add_child(card)

		# Smooth staggered entrance from bottom (bound to card lifetime for safe rerolls)
		card.modulate.a = 0.0
		card.scale = Vector2(0.88, 0.88)
		var tw: Tween = card.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(float(idx) * 0.085)
		tw.set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _create_upgrade_card_widget(data: Dictionary) -> Control:
	var uid: String = str(data["id"])
	var rarity: int = int(data["rarity"])
	var is_evo: bool = rarity == UpgradeDatabase.Rarity.EVOLUTION
	var rarity_col: Color = UpgradeDatabase.get_rarity_color(rarity)
	var rarity_name: String = UpgradeDatabase.get_rarity_name(rarity)
	var current_lv: int = int(GameManager.acquired_upgrades.get(uid, 0))

	var card_panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	card_panel.custom_minimum_size = Vector2(904.0, 206.0)
	card_panel.pivot_offset = Vector2(452.0, 103.0)
	var card_tex_key: String = "card_cyan"
	if is_evo:
		card_tex_key = "card_pink"
	elif rarity == UpgradeDatabase.Rarity.EPIC:
		card_tex_key = "card_gold"
	elif rarity == UpgradeDatabase.Rarity.RARE:
		card_tex_key = "card_purple"
	card_panel.configure_pixel(card_tex_key, 32, 22, Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.34 if is_evo else 0.20), 22 if is_evo else 16)

	# Prismatic animated tint shimmer for Evolution cards!
	if is_evo:
		var shimmer: Tween = card_panel.create_tween()
		shimmer.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		shimmer.set_loops()
		shimmer.tween_property(card_panel, "self_modulate", Color(1.0, 1.15, 1.25, 1.0), 0.55)
		shimmer.tween_property(card_panel, "self_modulate", Color(1.22, 1.12, 0.92, 1.0), 0.55)
		shimmer.tween_property(card_panel, "self_modulate", Color(1.22, 0.94, 1.14, 1.0), 0.55)
		shimmer.tween_property(card_panel, "self_modulate", Color.WHITE, 0.55)

	var btn: Button = Button.new()
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hover_box: StyleBoxFlat = _make_panel_style(Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.14), rarity_col, 0, 22, 0, 0)
	var press_box: StyleBoxFlat = _make_panel_style(Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.24), rarity_col, 0, 22, 0, 0)
	var empty_box: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_box)
	btn.add_theme_stylebox_override("hover", hover_box)
	btn.add_theme_stylebox_override("pressed", press_box)
	btn.add_theme_stylebox_override("focus", empty_box)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 24)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card_panel.add_child(hbox)

	var icon: UpgradeIcon = UpgradeIcon.new()
	icon.custom_minimum_size = Vector2(118.0, 118.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.setup(uid, rarity_col)
	hbox.add_child(icon)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_theme_constant_override("separation", 8)
	hbox.add_child(text_col)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 12)
	text_col.add_child(top_row)

	var rarity_pill: PanelContainer = PanelContainer.new()
	rarity_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity_pill.add_theme_stylebox_override("panel", UIStyle.make_glow_stylebox(Color(rarity_col.r * 0.22, rarity_col.g * 0.22, rarity_col.b * 0.26, 0.85), Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.65), 1, 10, 12, 4))
	top_row.add_child(rarity_pill)

	var rarity_lbl: Label = Label.new()
	if is_evo:
		rarity_lbl.text = "%s  •  %s" % [rarity_name, UpgradeDatabase.get_synergy_label(data)]
	else:
		rarity_lbl.text = rarity_name
	UIStyle.apply_label_font(rarity_lbl, 16, COL_GOLD if is_evo else rarity_col.lightened(0.18), true)
	rarity_pill.add_child(rarity_lbl)

	var lv_lbl: Label = Label.new()
	lv_lbl.text = Localization.t("upg_lv_evolve") if is_evo else (Localization.t("upg_lv_new") if current_lv == 0 else Localization.tf("upg_lv_arrow", [current_lv, current_lv + 1]))
	lv_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(lv_lbl, 18, COL_CYAN if is_evo else (COL_GOLD if current_lv == 0 else UIStyle.COL_TEXT_SUB), true)
	top_row.add_child(lv_lbl)

	var title_lbl: Label = Label.new()
	title_lbl.text = UpgradeDatabase.get_upgrade_title(data)
	UIStyle.apply_display_font(title_lbl, 32, UIStyle.COL_TEXT_BRIGHT, is_evo)
	text_col.add_child(title_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = UpgradeDatabase.get_upgrade_desc(data)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.apply_body_font(desc_lbl, 24, UIStyle.COL_TEXT_SUB, false)
	text_col.add_child(desc_lbl)

	card_panel.add_child(btn)
	_attach_button_juice(btn, card_panel)
	btn.pressed.connect(func() -> void:
		_select_upgrade(uid)
	)
	return card_panel


func _select_upgrade(upgrade_id: String) -> void:
	var is_evo: bool = UpgradeDatabase.is_evolution_id(upgrade_id)
	GameManager.apply_upgrade(upgrade_id)
	_hide_overlay(_upgrade_overlay)
	GameManager.advance_wave()
	GameManager.set_state(GameManager.GameState.PLAYING)
	_wave_manager.start_wave(GameManager.current_wave)
	if is_evo:
		var ship_pos: Vector2 = _core.global_position
		_effects.spawn_shockwave(ship_pos, 40.0, 720.0, COL_MAGENTA, 0.60, 12.0, 0.14)
		_effects.spawn_shockwave(ship_pos, 20.0, 520.0, COL_CYAN, 0.48, 8.0)
		_show_wave_banner(Localization.t("banner_evolution"), COL_GOLD)
	elif not GameManager.is_boss_wave(GameManager.current_wave):
		_show_wave_banner(Localization.tf("hud_wave_fmt", [GameManager.current_wave]), COL_CYAN)


func _update_reroll_button() -> void:
	if GameManager.reroll_used_this_wave:
		_reroll_button.text = Localization.t("upg_reroll_used")
		_reroll_button.disabled = true
	else:
		_reroll_button.text = Localization.t("upg_reroll_free") if SaveManager.ads_removed else Localization.t("upg_reroll_ad")
		_reroll_button.disabled = false


func _on_reroll_pressed() -> void:
	if GameManager.reroll_used_this_wave:
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("reroll_cards", func() -> void:
		GameManager.reroll_used_this_wave = true
		_update_reroll_button()
		_populate_upgrade_cards(_current_rolled_ids.duplicate())
		AudioManager.play_upgrade_buy()
	)


# ---------------------------------------------------------------------------
# PAUSE, REVIVE & GAME OVER OVERLAYS
# ---------------------------------------------------------------------------

func _open_pause_menu() -> void:
	if _death_sequence_running or GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		return
	AudioManager.play_ui_click()
	GameManager.set_state(GameManager.GameState.PAUSED)
	_refresh_settings_ui()
	_refresh_run_restart_buttons()
	_show_overlay(_pause_overlay)


func _close_pause_menu() -> void:
	AudioManager.play_ui_click()
	_hide_overlay(_pause_overlay)
	GameManager.set_state(GameManager.GameState.PLAYING)


func _open_revive_prompt() -> void:
	GameManager.set_state(GameManager.GameState.REVIVE_PROMPT)
	_revive_time_left = 5.0
	_revive_active = true
	_revive_countdown_label.text = "5"
	_revive_countdown_bar.value = 100.0
	_revive_btn.text = Localization.t("revive_btn_free") if SaveManager.ads_removed else Localization.t("revive_btn_ad")
	_show_overlay(_revive_overlay)


func _on_revive_pressed() -> void:
	if not _revive_active:
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("revive_core", func() -> void:
		_revive_active = false
		_hide_overlay(_revive_overlay)
		GameManager.trigger_revive()
	)


func _on_revive_skip_pressed() -> void:
	AudioManager.play_ui_click()
	_revive_active = false
	_hide_overlay(_revive_overlay)
	_finalize_game_over()


func _open_game_over() -> void:
	_go_best_badge.visible = GameManager.is_new_best_wave
	_go_wave_value.text = Localization.tf("hud_wave_fmt", [GameManager.current_wave])
	_go_score_value.text = "%d" % GameManager.score
	_go_kills_value.text = "%d" % GameManager.enemies_killed
	_go_crystals_value.text = "+%d" % GameManager.run_crystals
	_populate_gameover_build_recap()

	var can_cache: bool = GameManager.bonus_caches_earned > 0 and not GameManager.bonus_cache_opened
	_go_cache_btn.visible = can_cache
	_go_cache_btn.disabled = not can_cache
	if can_cache:
		var cache_val: int = GameManager.get_bonus_cache_reward()
		_go_cache_btn.text = Localization.tf("go_cache_free", [cache_val]) if SaveManager.ads_removed else Localization.t("go_cache_ad")

	_refresh_game_over_double_button()
	_refresh_run_restart_buttons()

	_show_overlay(_gameover_overlay)


func _populate_gameover_build_recap() -> void:
	if _go_build_panel == null or _go_build_flow == null:
		return
	for child: Node in _go_build_flow.get_children():
		child.queue_free()

	var count_added: int = 0
	for item: Dictionary in UpgradeDatabase.get_all_upgrade_entries():
		var uid: String = str(item["id"])
		var stacks: int = int(GameManager.acquired_upgrades.get(uid, 0))
		if stacks <= 0:
			continue
		var rarity: int = int(item["rarity"])
		var is_evo: bool = rarity == UpgradeDatabase.Rarity.EVOLUTION
		var col: Color = UpgradeDatabase.get_rarity_color(rarity)
		var chip_key: String = "panel_topbar_pink" if is_evo else ("panel_topbar_gold" if rarity == UpgradeDatabase.Rarity.EPIC else "panel_topbar")

		var pill: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		pill.configure_pixel(chip_key, 10, 6, Color(col.r, col.g, col.b, 0.24 if is_evo else 0.12), 8 if is_evo else 4)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 6)
		pill.add_child(hbox)

		var icon: UpgradeIcon = UpgradeIcon.new()
		icon.custom_minimum_size = Vector2(28.0, 28.0)
		icon.setup(uid, col)
		hbox.add_child(icon)

		var lbl: Label = Label.new()
		lbl.text = "★" if is_evo else "x%d" % stacks
		UIStyle.apply_display_font(lbl, 17, COL_GOLD if is_evo else col.lightened(0.12), is_evo)
		hbox.add_child(lbl)

		_go_build_flow.add_child(pill)
		count_added += 1

	_go_build_panel.visible = count_added > 0


func _refresh_run_restart_buttons() -> void:
	if GameManager.is_weekly_run:
		SaveManager.ensure_weekly_challenge_current()
		var attempts: int = SaveManager.weekly_attempts_left
		var max_attempts: int = WeeklyMutatorDatabase.DEFAULT_WEEKLY_ATTEMPTS
		if attempts > 0:
			if _pause_restart_btn != null:
				_pause_restart_btn.text = "%s (%d/%d)" % [Localization.t("pause_restart"), attempts, max_attempts]
			if _go_play_again_btn != null:
				_go_play_again_btn.text = "%s (%d/%d)" % [Localization.t("go_play_again"), attempts, max_attempts]
		else:
			var retry_txt: String = Localization.t("weekly_retry_free") if SaveManager.ads_removed else Localization.t("weekly_retry_ad")
			if _pause_restart_btn != null:
				_pause_restart_btn.text = retry_txt
			if _go_play_again_btn != null:
				_go_play_again_btn.text = retry_txt
	else:
		if _pause_restart_btn != null:
			_pause_restart_btn.text = Localization.t("pause_restart")
		if _go_play_again_btn != null:
			_go_play_again_btn.text = Localization.t("go_play_again")


func _on_restart_or_replay_pressed(from_game_over: bool) -> void:
	if not GameManager.is_weekly_run:
		if from_game_over:
			_run_post_game_transition(_start_new_run)
		else:
			_start_new_run(false)
		return

	SaveManager.ensure_weekly_challenge_current()
	if SaveManager.weekly_attempts_left > 0:
		var launch_weekly: Callable = func() -> void:
			if SaveManager.consume_weekly_attempt():
				_start_new_run(true)
		if from_game_over:
			_run_post_game_transition(launch_weekly)
		else:
			launch_weekly.call()
	else:
		AudioManager.play_ui_click()
		AdManager.show_rewarded("weekly_attempt", func() -> void:
			SaveManager.grant_extra_weekly_attempt()
			if SaveManager.consume_weekly_attempt():
				_start_new_run(true)
		)


func _refresh_game_over_double_button() -> void:
	var double_bonus: int = GameManager.get_double_crystals_bonus()
	if GameManager.crystals_doubled:
		_go_double_btn.visible = double_bonus > 0
		_go_double_btn.disabled = true
		_go_double_btn.text = Localization.tf("go_doubled", [double_bonus])
		return
	var can_double: bool = double_bonus > 0
	_go_double_btn.visible = can_double
	_go_double_btn.disabled = not can_double
	_go_double_btn.text = Localization.tf("go_double_free", [double_bonus]) if SaveManager.ads_removed else Localization.t("go_double_ad")


func _on_open_bonus_cache_pressed() -> void:
	if GameManager.bonus_cache_opened or GameManager.bonus_caches_earned <= 0:
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("bonus_cache", func() -> void:
		var bonus: int = GameManager.open_bonus_cache()
		_go_cache_btn.disabled = true
		_go_cache_btn.text = Localization.tf("go_cache_opened", [bonus])
		_go_crystals_value.text = "+%d" % GameManager.run_crystals
		_refresh_game_over_double_button()
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_sync_center_pivot(_go_crystals_value)
		tw.tween_property(_go_crystals_value, "scale", Vector2(1.42, 1.42), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_go_crystals_value, "scale", Vector2.ONE, 0.18)
	)


func _on_double_crystals_pressed() -> void:
	if GameManager.crystals_doubled or GameManager.get_double_crystals_bonus() <= 0:
		return
	AudioManager.play_ui_click()
	AdManager.show_rewarded("double_crystals", func() -> void:
		GameManager.double_run_crystals()
		_refresh_game_over_double_button()
		_go_crystals_value.text = "+%d" % GameManager.run_crystals
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_sync_center_pivot(_go_crystals_value)
		tw.tween_property(_go_crystals_value, "scale", Vector2(1.38, 1.38), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_go_crystals_value, "scale", Vector2.ONE, 0.18)
	)


func _run_post_game_transition(action: Callable) -> void:
	AudioManager.play_ui_click()
	if not SaveManager.ads_removed and GameManager.runs_since_interstitial >= 2:
		GameManager.runs_since_interstitial = 0
		AdManager.show_interstitial(action)
	else:
		action.call()


# ---------------------------------------------------------------------------
# BANNERS & ANIMATION HELPERS
# ---------------------------------------------------------------------------

func _sync_center_pivot(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var target_size: Vector2 = ctrl.size
	if target_size.x <= 1.0 or target_size.y <= 1.0:
		target_size = ctrl.get_combined_minimum_size()
	ctrl.pivot_offset = target_size * 0.5


func _animate_menu_entrance() -> void:
	if _menu_layout_box == null:
		return
	if _menu_entrance_tween != null and _menu_entrance_tween.is_valid():
		_menu_entrance_tween.kill()
	_menu_layout_box.modulate.a = 1.0
	_menu_layout_box.scale = Vector2.ONE


func _animate_menu_crystals(target: int) -> void:
	if _menu_crystals_label == null:
		return
	if not _menu_crystal_initialized:
		_menu_crystal_initialized = true
		_menu_crystal_display = target
		_menu_crystals_label.text = "%d" % target
		return
	if target == _menu_crystal_display:
		_menu_crystals_label.text = "%d" % target
		return
	if _menu_crystal_tween != null and _menu_crystal_tween.is_valid():
		_menu_crystal_tween.kill()
	var start_val: int = _menu_crystal_display
	_menu_crystal_display = target
	_sync_center_pivot(_menu_crystals_label)
	_menu_crystal_tween = create_tween()
	_menu_crystal_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_menu_crystal_tween.set_parallel(true)
	_menu_crystal_tween.tween_method(func(v: float) -> void:
		_menu_crystals_label.text = "%d" % int(round(v))
	, float(start_val), float(target), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_menu_crystal_tween.tween_property(_menu_crystals_label, "scale", Vector2(1.18, 1.18), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_menu_crystal_tween.tween_property(_menu_crystals_label, "modulate", Color(1.35, 1.25, 0.95, 1.0), 0.10)
	_menu_crystal_tween.chain().set_parallel(true)
	_menu_crystal_tween.tween_property(_menu_crystals_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_menu_crystal_tween.tween_property(_menu_crystals_label, "modulate", Color.WHITE, 0.22)


func _animate_hud_crystals(target: int) -> void:
	if _hud_crystals_label == null:
		return
	if target <= 0 or target == _hud_crystal_display:
		_hud_crystal_display = target
		_hud_crystals_label.text = "%d" % target
		return
	if _hud_crystal_tween != null and _hud_crystal_tween.is_valid():
		_hud_crystal_tween.kill()
	var start_val: int = _hud_crystal_display
	_hud_crystal_display = target
	_sync_center_pivot(_hud_crystals_label)
	_hud_crystal_tween = create_tween()
	_hud_crystal_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hud_crystal_tween.set_parallel(true)
	_hud_crystal_tween.tween_method(func(v: float) -> void:
		_hud_crystals_label.text = "%d" % int(round(v))
	, float(start_val), float(target), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hud_crystal_tween.tween_property(_hud_crystals_label, "scale", Vector2(1.22, 1.22), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hud_crystal_tween.tween_property(_hud_crystals_label, "modulate", Color(1.4, 1.28, 0.92, 1.0), 0.08)
	_hud_crystal_tween.chain().set_parallel(true)
	_hud_crystal_tween.tween_property(_hud_crystals_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hud_crystal_tween.tween_property(_hud_crystals_label, "modulate", Color.WHITE, 0.18)


func _show_wave_banner(text: String, color: Color) -> void:
	if _wave_banner_tween != null and _wave_banner_tween.is_valid():
		_wave_banner_tween.kill()

	var char_len: int = text.length()
	var font_sz: int = 50 if char_len <= 18 else (38 if char_len <= 28 else 30)
	_wave_banner.text = text
	UIStyle.apply_display_font(_wave_banner, font_sz, color.lightened(0.18), true)
	_wave_banner.add_theme_color_override("font_shadow_color", Color(color.r, color.g, color.b, 0.45))
	_wave_banner.visible = true

	if _wave_banner_top_rule != null:
		_wave_banner_top_rule.setup(color, true)
	if _wave_banner_bot_rule != null:
		_wave_banner_bot_rule.setup(color, false)

	var anim_node: Control = _wave_banner_box if _wave_banner_box != null else _wave_banner
	if _wave_banner_box != null:
		var vis_w: float = get_viewport().get_visible_rect().size.x
		var max_w: float = maxf(540.0, vis_w - 72.0)
		var desired_w: float = clampf(float(char_len) * float(font_sz) * 0.68 + 120.0, 560.0, max_w)
		_wave_banner_box.custom_minimum_size = Vector2(desired_w, 0.0)
		var wb_key: String = "panel_topbar"
		if color.r > 0.85 and color.g > 0.65:
			wb_key = "panel_topbar_gold"
		elif color.r > 0.85 and color.g < 0.45:
			wb_key = "panel_topbar_pink"
		_wave_banner_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_wave_banner_box.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(wb_key, 36, 14, Color(1.0, 1.0, 1.0, 0.92)))

	anim_node.visible = true
	anim_node.modulate.a = 0.0
	_sync_center_pivot(anim_node)
	_sync_center_pivot.call_deferred(anim_node)
	anim_node.scale = Vector2(0.80, 0.88)

	_wave_banner_tween = create_tween()
	_wave_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_wave_banner_tween.set_parallel(true)
	_wave_banner_tween.tween_property(anim_node, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_wave_banner_tween.tween_property(anim_node, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wave_banner_tween.set_parallel(false)
	_wave_banner_tween.tween_interval(0.85)
	_wave_banner_tween.chain().set_parallel(true)
	_wave_banner_tween.tween_property(anim_node, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_wave_banner_tween.tween_property(anim_node, "scale", Vector2(1.06, 0.94), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_wave_banner_tween.set_parallel(false)
	_wave_banner_tween.tween_callback(func() -> void:
		anim_node.visible = false
		_wave_banner.visible = false
	)


func _show_boss_warning(wave: int) -> void:
	if _boss_banner_tween != null and _boss_banner_tween.is_valid():
		_boss_banner_tween.kill()
	var lbl: Label = _boss_banner.get_node("VBox/Title") as Label
	var sub: Label = _boss_banner.get_node("VBox/Sub") as Label
	lbl.text = Localization.t("banner_boss_title")
	sub.text = Localization.tf("banner_boss_sub", [wave])
	_boss_banner.visible = true
	_boss_banner.modulate.a = 0.0
	_sync_center_pivot(_boss_banner)
	_sync_center_pivot.call_deferred(_boss_banner)
	_boss_banner.scale = Vector2(1.12, 0.86)

	_boss_banner_tween = create_tween()
	_boss_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_boss_banner_tween.set_parallel(true)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 1.0, 0.18)
	_boss_banner_tween.tween_property(_boss_banner, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_boss_banner_tween.set_parallel(false)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 0.48, 0.22)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 1.0, 0.22)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 0.48, 0.22)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 1.0, 0.22)
	_boss_banner_tween.tween_interval(0.25)
	_boss_banner_tween.tween_property(_boss_banner, "modulate:a", 0.0, 0.25)
	_boss_banner_tween.tween_callback(func() -> void: _boss_banner.visible = false)


func _kill_overlay_tweens(overlay: Control) -> void:
	if overlay == null:
		return
	var oid: int = overlay.get_instance_id()
	if not _overlay_tweens.has(oid):
		return
	var list: Array = _overlay_tweens[oid] as Array
	for item: Variant in list:
		if item is Tween:
			var tw: Tween = item as Tween
			if tw.is_valid():
				tw.kill()
	_overlay_tweens.erase(oid)


func _show_overlay(overlay: Control) -> void:
	_kill_overlay_tweens(overlay)
	var active_tweens: Array[Tween] = []

	overlay.visible = true
	overlay.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	active_tweens.append(tw)

	var content: Control = overlay.find_child("Content", true, false) as Control
	if content != null:
		_sync_center_pivot(content)
		_sync_center_pivot.call_deferred(content)
		content.scale = Vector2(0.90, 0.90)
		content.modulate.a = 0.0
		var pop: Tween = create_tween()
		pop.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		pop.set_parallel(true)
		pop.tween_property(content, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pop.tween_property(content, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		active_tweens.append(pop)

	_overlay_tweens[overlay.get_instance_id()] = active_tweens


func _hide_overlay(overlay: Control) -> void:
	_kill_overlay_tweens(overlay)
	if overlay == _upgrades_sheet_overlay:
		if _upgrades_sheet_fade_tween != null and _upgrades_sheet_fade_tween.is_valid():
			_upgrades_sheet_fade_tween.kill()
		if _upgrades_sheet_slide_tween != null and _upgrades_sheet_slide_tween.is_valid():
			_upgrades_sheet_slide_tween.kill()
		if _upgrades_sheet_panel != null:
			_upgrades_sheet_panel.position.y = 0.0
			_upgrades_sheet_panel.modulate.a = 1.0
	overlay.modulate.a = 1.0
	var content: Control = overlay.find_child("Content", true, false) as Control
	if content != null:
		content.scale = Vector2.ONE
		content.modulate.a = 1.0
	overlay.visible = false


func _start_play_button_pulse() -> void:
	_stop_play_button_pulse()
	if _play_button == null:
		return
	_sync_center_pivot(_play_button)
	_sync_center_pivot.call_deferred(_play_button)
	_play_pulse_tween = create_tween()
	_play_pulse_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_play_pulse_tween.set_loops()
	_play_pulse_tween.set_parallel(true)
	_play_pulse_tween.tween_property(_play_button, "scale", Vector2(1.016, 1.016), 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_pulse_tween.tween_property(_play_button, "modulate", Color(1.05, 1.06, 1.08, 1.0), 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_pulse_tween.chain().set_parallel(true)
	_play_pulse_tween.tween_property(_play_button, "scale", Vector2.ONE, 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_pulse_tween.tween_property(_play_button, "modulate", Color.WHITE, 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_play_button_pulse() -> void:
	if _play_pulse_tween != null and _play_pulse_tween.is_valid():
		_play_pulse_tween.kill()
	if _play_button != null:
		_play_button.scale = Vector2.ONE
		_play_button.modulate = Color.WHITE


func _attach_button_juice(btn: Button, target: Control = null) -> void:
	var anim_target: Control = target if target != null else btn
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		anim_target.pivot_offset = anim_target.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(anim_target, "scale", Vector2(0.95, 0.95), 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		anim_target.pivot_offset = anim_target.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(anim_target, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


# ---------------------------------------------------------------------------
# PROCEDURAL UI CONSTRUCTION & STYLING
# ---------------------------------------------------------------------------

func _make_panel_style(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = UIStyle.make_glow_stylebox(bg, border, border_w, radius, pad_x, pad_y)
	return sb


func _style_button(btn: Button, accent: Color, filled: bool = false, font_size: int = 30, radius: int = 20) -> void:
	if btn is UIStyle.GlowButton:
		var gb: UIStyle.GlowButton = btn as UIStyle.GlowButton
		gb.setup_style(accent, filled, font_size, radius, 24, 14, 20.0 if filled else 14.0, 0.48 if filled else 0.28)
		_attach_button_juice(btn)
		return

	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", UIStyle.font_display_extrabold() if filled else UIStyle.font_display_bold())
	btn.add_theme_font_size_override("font_size", font_size)

	var normal_bg: Color = accent if filled else Color(accent.r * 0.14, accent.g * 0.14, accent.b * 0.18, 0.92)
	var hover_bg: Color = accent.lightened(0.14) if filled else Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.28, 0.96)
	var press_bg: Color = accent.darkened(0.15) if filled else Color(accent.r * 0.34, accent.g * 0.34, accent.b * 0.36, 1.0)
	var disabled_bg: Color = Color(0.10, 0.12, 0.18, 0.72)

	var txt_col: Color = Color("#050914") if filled else UIStyle.COL_TEXT_BRIGHT
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.54, 0.66, 0.72))

	var glow_col: Color = Color(accent.r, accent.g, accent.b, 0.38 if filled else 0.16)
	btn.add_theme_stylebox_override("normal", UIStyle.make_glow_stylebox(normal_bg, accent, 0 if filled else 2, radius, 22, 14, glow_col, 16 if filled else 10))
	btn.add_theme_stylebox_override("hover", UIStyle.make_glow_stylebox(hover_bg, accent.lightened(0.2), 0 if filled else 2, radius, 22, 14, Color(accent.r, accent.g, accent.b, 0.52), 20))
	btn.add_theme_stylebox_override("pressed", UIStyle.make_glow_stylebox(press_bg, accent, 0 if filled else 2, radius, 22, 14, glow_col, 10))
	btn.add_theme_stylebox_override("disabled", UIStyle.make_glow_stylebox(disabled_bg, Color(0.24, 0.28, 0.40, 0.45), 1, radius, 22, 14))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_attach_button_juice(btn)


func _build_ui() -> void:
	UIStyle.init_fonts()
	_build_vignette()
	_build_hud()
	_build_banners()
	_build_main_menu()
	_build_settings_overlay()
	_build_upgrades_sheet_overlay()
	_build_missions_overlay()
	_build_skins_overlay()
	_build_supply_pod_overlay()
	_build_upgrade_overlay()
	_build_pause_overlay()
	_build_revive_overlay()
	_build_gameover_overlay()


func _build_vignette() -> void:
	_vignette_rect = ColorRect.new()
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = DANGER_VIGNETTE_SHADER
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = shader
	_vignette_mat.set_shader_parameter("intensity", 0.0)
	_vignette_rect.material = _vignette_mat
	_ui_layer.add_child(_vignette_rect)


func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_hud_root)

	# Virtual joystick hidden in free-movement vertical shooter mode (direct full-screen drag controls ship)
	_virtual_joystick = OrbitJoystick.new()
	_virtual_joystick.visible = false
	_virtual_joystick.aim_direction_changed.connect(_on_joystick_aim_direction)
	_hud_root.add_child(_virtual_joystick)

	_hud_top_margin = MarginContainer.new()
	_hud_top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud_top_margin.offset_bottom = 360.0
	_hud_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_top_margin.add_theme_constant_override("margin_left", 28)
	_hud_top_margin.add_theme_constant_override("margin_right", 28)
	_hud_top_margin.add_theme_constant_override("margin_top", 44)
	_hud_root.add_child(_hud_top_margin)

	var top_stack: VBoxContainer = VBoxContainer.new()
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_theme_constant_override("separation", 14)
	_hud_top_margin.add_child(top_stack)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 14)
	top_stack.add_child(top_row)

	# Wave Telemetry Module (Pixel topbar frame — clearly non-clickable)
	var wave_panel: PanelContainer = PanelContainer.new()
	wave_panel.custom_minimum_size = Vector2(276.0, 96.0)
	wave_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wave_panel.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar", 18, 12, Color(0.92, 0.96, 1.0, 0.92)))
	top_row.add_child(wave_panel)

	var wave_v: VBoxContainer = VBoxContainer.new()
	wave_v.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_v.add_theme_constant_override("separation", 6)
	wave_panel.add_child(wave_v)

	var wave_hdr: HBoxContainer = HBoxContainer.new()
	wave_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_hdr.add_theme_constant_override("separation", 8)
	wave_v.add_child(wave_hdr)

	wave_hdr.add_child(UIIcons.make_icon_rect("wave", 28, COL_CYAN))

	_hud_wave_label = Label.new()
	_hud_wave_label.text = "WAVE 1"
	UIStyle.apply_display_font(_hud_wave_label, 26, COL_CYAN, false)
	wave_hdr.add_child(_hud_wave_label)

	_hud_wave_bar = _make_progress_bar(COL_CYAN, 16.0)
	wave_v.add_child(_hud_wave_bar)

	# Center Score Telemetry (Clean borderless HUD numerals)
	var score_box: VBoxContainer = VBoxContainer.new()
	score_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_box.alignment = BoxContainer.ALIGNMENT_CENTER
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_box.add_theme_constant_override("separation", 2)
	top_row.add_child(score_box)

	var score_title: Label = Label.new()
	score_title.text = Localization.t("hud_score")
	score_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(score_title, 16, UIStyle.COL_TEXT_SUB, true)
	score_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	score_title.add_theme_constant_override("shadow_offset_x", 0)
	score_title.add_theme_constant_override("shadow_offset_y", 2)
	_hud_score_title_label = score_title
	score_box.add_child(score_title)

	_hud_score_label = Label.new()
	_hud_score_label.text = "00000"
	_hud_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_hud_score_label, 38, UIStyle.COL_TEXT_BRIGHT, true)
	_hud_score_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	_hud_score_label.add_theme_constant_override("shadow_offset_x", 0)
	_hud_score_label.add_theme_constant_override("shadow_offset_y", 3)
	_hud_score_label.add_theme_constant_override("shadow_outline_size", 8)
	score_box.add_child(_hud_score_label)

	var streak_center: CenterContainer = CenterContainer.new()
	streak_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_box.add_child(streak_center)

	_hud_streak_badge = PanelContainer.new()
	_hud_streak_badge.visible = false
	_hud_streak_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_streak_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud_streak_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar", 14, 4))
	streak_center.add_child(_hud_streak_badge)

	_hud_streak_label = Label.new()
	_hud_streak_label.text = "x1.5  •  10"
	_hud_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_hud_streak_label, 17, COL_CYAN, true)
	_hud_streak_badge.add_child(_hud_streak_label)

	# Right Crystal Telemetry (Pixel gold topbar frame) + Generous Pixel Pause Tile Button
	var cry_panel: PanelContainer = PanelContainer.new()
	cry_panel.custom_minimum_size = Vector2(178.0, 96.0)
	cry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cry_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cry_panel.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 16, 12, Color(0.96, 0.96, 1.0, 0.92)))
	top_row.add_child(cry_panel)

	var cry_h: HBoxContainer = HBoxContainer.new()
	cry_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cry_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cry_h.add_theme_constant_override("separation", 8)
	cry_panel.add_child(cry_h)

	cry_h.add_child(UIIcons.make_icon_rect("crystal", 30, COL_GOLD))

	_hud_crystals_label = Label.new()
	_hud_crystals_label.text = "0"
	_hud_crystals_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_crystals_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_hud_crystals_label, 30, COL_GOLD, false)
	cry_h.add_child(_hud_crystals_label)

	var pause_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	pause_btn.text = ""
	pause_btn.custom_minimum_size = Vector2(96.0, 96.0)
	pause_btn.setup_icon_sprite_button("pause", 90, COL_CYAN)
	_attach_button_juice(pause_btn)
	pause_btn.pressed.connect(_open_pause_menu)
	top_row.add_child(pause_btn)

	# Active Upgrades Multiplier Strip (kept cleanly at top so thumb/joystick never covers or shifts it!)
	_hud_upgrades_bar = HFlowContainer.new()
	_hud_upgrades_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	_hud_upgrades_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_upgrades_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_upgrades_bar.add_theme_constant_override("h_separation", 10)
	_hud_upgrades_bar.add_theme_constant_override("v_separation", 8)
	top_stack.add_child(_hud_upgrades_bar)

	# Weekly Mutator Active Badge (hidden during normal runs)
	var weekly_center: CenterContainer = CenterContainer.new()
	weekly_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(weekly_center)

	_hud_weekly_badge = PanelContainer.new()
	_hud_weekly_badge.visible = false
	_hud_weekly_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_weekly_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud_weekly_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 18, 6))
	weekly_center.add_child(_hud_weekly_badge)

	_hud_weekly_label = Label.new()
	_hud_weekly_label.text = ""
	_hud_weekly_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(_hud_weekly_label, 17, COL_GOLD, true)
	_hud_weekly_badge.add_child(_hud_weekly_label)

	# Active 2x Crystals Wave Badge (from Post-Boss Supply Pod)
	var boost2x_center: CenterContainer = CenterContainer.new()
	boost2x_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(boost2x_center)

	_hud_2x_wave_badge = PanelContainer.new()
	_hud_2x_wave_badge.visible = false
	_hud_2x_wave_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_2x_wave_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud_2x_wave_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 18, 6))
	boost2x_center.add_child(_hud_2x_wave_badge)

	_hud_2x_wave_label = Label.new()
	_hud_2x_wave_label.text = Localization.t("pod_hud_2x")
	_hud_2x_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_hud_2x_wave_label, 17, COL_GOLD, false)
	_hud_2x_wave_badge.add_child(_hud_2x_wave_label)

	# Orbital Anomaly Active Indicator (hidden until Wave 4+ anomaly triggers)
	var anom_center: CenterContainer = CenterContainer.new()
	anom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(anom_center)

	var anom_box: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	anom_box.visible = false
	anom_box.custom_minimum_size = Vector2(640.0, 0.0)
	anom_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anom_box.configure_pixel("panel_topbar", 22, 10, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.28), 14)
	_hud_anomaly_box = anom_box
	anom_center.add_child(_hud_anomaly_box)

	var anom_v: VBoxContainer = VBoxContainer.new()
	anom_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anom_v.add_theme_constant_override("separation", 6)
	_hud_anomaly_box.add_child(anom_v)

	var anom_hdr: HBoxContainer = HBoxContainer.new()
	anom_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	anom_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anom_hdr.add_theme_constant_override("separation", 8)
	anom_v.add_child(anom_hdr)

	anom_hdr.add_child(UIIcons.make_icon_rect("bolt", 22, COL_GOLD))

	_hud_anomaly_label = Label.new()
	_hud_anomaly_label.text = ""
	_hud_anomaly_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_hud_anomaly_label, 18, COL_CYAN, false)
	anom_hdr.add_child(_hud_anomaly_label)

	_hud_anomaly_bar = UIStyle.NeonBar.new()
	_hud_anomaly_bar.setup_bar(Color("#00A8E8"), COL_CYAN, 14.0, false, false, "bar_fill_cyan")
	_hud_anomaly_bar.value = 100.0
	anom_v.add_child(_hud_anomaly_bar)

	# Boss HP Bar (hidden until Boss spawns)
	var boss_glass: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	boss_glass.visible = false
	boss_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_glass.configure_pixel("panel_topbar_pink", 24, 14, Color(COL_MAGENTA.r, COL_MAGENTA.g, COL_MAGENTA.b, 0.28), 18)
	_hud_boss_box = boss_glass
	top_stack.add_child(_hud_boss_box)

	var boss_v: VBoxContainer = VBoxContainer.new()
	boss_v.add_theme_constant_override("separation", 8)
	_hud_boss_box.add_child(boss_v)

	var boss_hdr: HBoxContainer = HBoxContainer.new()
	boss_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_hdr.add_theme_constant_override("separation", 10)
	boss_v.add_child(boss_hdr)

	boss_hdr.add_child(UIIcons.make_icon_rect("skull", 26, COL_MAGENTA))

	var boss_lbl: Label = Label.new()
	boss_lbl.text = Localization.t("hud_boss_bar")
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(boss_lbl, 19, COL_GOLD, false)
	_hud_boss_title_label = boss_lbl
	boss_hdr.add_child(boss_lbl)

	var boss_bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	boss_bar.setup_bar(Color("#D61C63"), Color("#FF5A9C"), 22.0, true, false, "bar_fill_pink")
	boss_bar.set_trail_key("bar_fill_gold")
	boss_bar.value = 100.0
	boss_bar.snap_trail_to_value()
	_hud_boss_bar = boss_bar
	boss_v.add_child(_hud_boss_bar)

	# Bottom HUD: Overdrive Controls -> Fixed Analog Joystick Dock -> Core HP Bar
	_hud_bottom_margin = MarginContainer.new()
	_hud_bottom_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hud_bottom_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_bottom_margin.offset_top = -540.0
	_hud_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bottom_margin.add_theme_constant_override("margin_left", 28)
	_hud_bottom_margin.add_theme_constant_override("margin_right", 28)
	_hud_bottom_margin.add_theme_constant_override("margin_bottom", 46)
	_hud_root.add_child(_hud_bottom_margin)

	var bottom_v: VBoxContainer = VBoxContainer.new()
	bottom_v.alignment = BoxContainer.ALIGNMENT_END
	bottom_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_v.add_theme_constant_override("separation", 14)
	_hud_bottom_margin.add_child(bottom_v)

	# Overdrive Action Controls (Ready Button / Boss AD Button / Starter Drop AD / Active Drain Bar)
	var od_center: CenterContainer = CenterContainer.new()
	od_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_v.add_child(od_center)

	var sd_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	sd_btn.text = Localization.t("starter_drop_ad")
	sd_btn.custom_minimum_size = Vector2(580.0, 88.0)
	sd_btn.visible = false
	sd_btn.setup_style(COL_GOLD, true, 25, 18, 24, 12, 18.0, 0.42, "star", 30, "btn_gold")
	_attach_button_juice(sd_btn)
	sd_btn.pressed.connect(_on_starter_drop_pressed)
	_starter_drop_btn = sd_btn
	od_center.add_child(_starter_drop_btn)

	var od_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	od_btn.text = "OVERDRIVE"
	od_btn.custom_minimum_size = Vector2(520.0, 96.0)
	od_btn.visible = false
	od_btn.setup_style(COL_MAGENTA, true, 32, 24, 28, 16, 22.0, 0.50, "bolt", 38, "btn_pink")
	_attach_button_juice(od_btn)
	od_btn.pressed.connect(_on_overdrive_btn_pressed)
	_overdrive_btn = od_btn
	od_center.add_child(_overdrive_btn)

	var boss_od_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	boss_od_btn.text = "INSTANT OVERDRIVE (AD)"
	boss_od_btn.custom_minimum_size = Vector2(600.0, 88.0)
	boss_od_btn.visible = false
	boss_od_btn.setup_style(COL_GOLD, false, 25, 20, 24, 12, 16.0, 0.32, "bolt", 30, "panel_topbar_gold")
	_attach_button_juice(boss_od_btn)
	boss_od_btn.pressed.connect(_on_boss_overdrive_ad_pressed)
	_boss_overdrive_ad_btn = boss_od_btn
	od_center.add_child(_boss_overdrive_ad_btn)

	var od_box: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	od_box.custom_minimum_size = Vector2(580.0, 84.0)
	od_box.visible = false
	od_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	od_box.configure_pixel("panel_topbar_pink", 24, 12, Color(COL_MAGENTA.r, COL_MAGENTA.g, COL_MAGENTA.b, 0.34), 18)
	_overdrive_active_box = od_box
	od_center.add_child(_overdrive_active_box)

	var od_v: VBoxContainer = VBoxContainer.new()
	od_v.add_theme_constant_override("separation", 8)
	_overdrive_active_box.add_child(od_v)

	var od_hdr: HBoxContainer = HBoxContainer.new()
	od_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	od_hdr.add_theme_constant_override("separation", 8)
	od_v.add_child(od_hdr)

	od_hdr.add_child(UIIcons.make_icon_rect("bolt", 26, COL_GOLD))

	_overdrive_active_label = Label.new()
	_overdrive_active_label.text = "OVERDRIVE BEAM  4.0s"
	_overdrive_active_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_overdrive_active_label, 21, COL_GOLD, false)
	od_hdr.add_child(_overdrive_active_label)

	var od_bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	od_bar.setup_bar(COL_MAGENTA, COL_GOLD, 18.0, false, false, "bar_fill_pink")
	od_bar.value = 100.0
	_overdrive_active_bar = od_bar
	od_v.add_child(_overdrive_active_bar)

	# Minimal spacer above HP bar (open lower playfield for free spacecraft movement!)
	_hud_joystick_anchor = Control.new()
	_hud_joystick_anchor.custom_minimum_size = Vector2(0.0, 0.0)
	_hud_joystick_anchor.visible = false
	_hud_joystick_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_v.add_child(_hud_joystick_anchor)

	# Core HP Bar Module (Pixel Frame + Pixel Bar + Delayed Damage Trail)
	_hud_hp_panel = UIStyle.GlassPanel.new()
	_hud_hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_hp_panel.configure_pixel("panel_topbar", 24, 16, Color(0.0, 0.94, 1.0, 0.16), 14)
	bottom_v.add_child(_hud_hp_panel)

	var hp_v: VBoxContainer = VBoxContainer.new()
	hp_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_v.add_theme_constant_override("separation", 10)
	_hud_hp_panel.add_child(hp_v)

	var hp_hdr: HBoxContainer = HBoxContainer.new()
	hp_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_hdr.add_theme_constant_override("separation", 10)
	hp_v.add_child(hp_hdr)

	_hud_hp_icon = UIIcons.make_icon_rect("shield", 28, Color.WHITE)
	hp_hdr.add_child(_hud_hp_icon)

	var hp_tag: Label = Label.new()
	hp_tag.text = Localization.t("hud_core_hp")
	hp_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_label_font(hp_tag, 18, UIStyle.COL_TEXT_SUB, true)
	_hud_hp_tag_label = hp_tag
	hp_hdr.add_child(hp_tag)

	# Compact Aegis Shield Charge Badge (visible whenever shield charges > 0, no rings around ship)
	_hud_aegis_badge = PanelContainer.new()
	_hud_aegis_badge.visible = false
	_hud_aegis_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_aegis_badge.add_theme_stylebox_override("panel", UIStyle.make_glow_stylebox(Color(0.02, 0.12, 0.22, 0.92), COL_CYAN, 2, 8, 10, 3, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.35), 8))
	hp_hdr.add_child(_hud_aegis_badge)

	var aegis_h: HBoxContainer = HBoxContainer.new()
	aegis_h.alignment = BoxContainer.ALIGNMENT_CENTER
	aegis_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aegis_h.add_theme_constant_override("separation", 5)
	_hud_aegis_badge.add_child(aegis_h)
	aegis_h.add_child(UIIcons.make_icon_rect("shield", 20, COL_CYAN))

	_hud_aegis_label = Label.new()
	_hud_aegis_label.text = "x1"
	UIStyle.apply_display_font(_hud_aegis_label, 18, COL_CYAN.lightened(0.18), true)
	aegis_h.add_child(_hud_aegis_label)

	_hud_hp_label = Label.new()
	_hud_hp_label.text = "100 / 100"
	_hud_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.apply_display_font(_hud_hp_label, 24, UIStyle.COL_TEXT_BRIGHT, false)
	hp_hdr.add_child(_hud_hp_label)

	var hp_bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	hp_bar.setup_bar(Color("#00A8E8"), Color("#3BF7B0"), 26.0, true, true, "bar_fill_green")
	hp_bar.set_trail_key("bar_fill_pink")
	hp_bar.value = 100.0
	hp_bar.snap_trail_to_value()
	_hud_hp_bar = hp_bar
	hp_v.add_child(_hud_hp_bar)

	# Compact Overdrive Charge Meter (replaces removed ship ring with crisp HUD feedback)
	_hud_od_charge_row = HBoxContainer.new()
	_hud_od_charge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_od_charge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_od_charge_row.add_theme_constant_override("separation", 8)
	hp_v.add_child(_hud_od_charge_row)

	_hud_od_charge_row.add_child(UIIcons.make_icon_rect("bolt", 20, COL_MAGENTA.lightened(0.18)))

	var od_charge_bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	od_charge_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	od_charge_bar.setup_bar(Color("#B61D6E"), COL_MAGENTA, 14.0, false, false, "bar_fill_pink")
	od_charge_bar.value = 0.0
	od_charge_bar.snap_trail_to_value()
	_hud_od_charge_bar = od_charge_bar
	_hud_od_charge_row.add_child(_hud_od_charge_bar)

	_hud_od_charge_label = Label.new()
	_hud_od_charge_label.text = "0%"
	_hud_od_charge_label.custom_minimum_size = Vector2(58.0, 0.0)
	_hud_od_charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.apply_display_font(_hud_od_charge_label, 16, COL_MAGENTA.lightened(0.22), false)
	_hud_od_charge_row.add_child(_hud_od_charge_label)


func _build_banners() -> void:
	# Sleek Holographic Wave Banner Overlay (Non-blocking, flexible width for long localized text)
	var wb_holder: MarginContainer = MarginContainer.new()
	wb_holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wb_holder.offset_top = 306.0
	wb_holder.offset_bottom = 456.0
	wb_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wb_holder.add_theme_constant_override("margin_left", 36)
	wb_holder.add_theme_constant_override("margin_right", 36)
	_ui_layer.add_child(wb_holder)

	var wb_center: CenterContainer = CenterContainer.new()
	wb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wb_holder.add_child(wb_center)

	_wave_banner_box = PanelContainer.new()
	_wave_banner_box.custom_minimum_size = Vector2(560.0, 0.0)
	_wave_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner_box.visible = false
	wb_center.add_child(_wave_banner_box)

	var wb_v: VBoxContainer = VBoxContainer.new()
	wb_v.alignment = BoxContainer.ALIGNMENT_CENTER
	wb_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wb_v.add_theme_constant_override("separation", 8)
	_wave_banner_box.add_child(wb_v)

	_wave_banner_top_rule = UIStyle.AccentDivider.new()
	_wave_banner_top_rule.setup(COL_CYAN, true)
	wb_v.add_child(_wave_banner_top_rule)

	_wave_banner = Label.new()
	_wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.apply_display_font(_wave_banner, 50, COL_CYAN, true)
	_wave_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10, 0.92))
	_wave_banner.add_theme_constant_override("outline_size", 8)
	_wave_banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.90, 1.0, 0.45))
	_wave_banner.add_theme_constant_override("shadow_offset_x", 0)
	_wave_banner.add_theme_constant_override("shadow_offset_y", 0)
	_wave_banner.add_theme_constant_override("shadow_outline_size", 22)
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.visible = false
	wb_v.add_child(_wave_banner)

	_wave_banner_bot_rule = UIStyle.AccentDivider.new()
	_wave_banner_bot_rule.setup(COL_CYAN, false)
	wb_v.add_child(_wave_banner_bot_rule)

	# Boss Warning Banner (Pixel corner-bracket popup frame!)
	var boss_b: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	boss_b.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_b.offset_left = -420.0
	boss_b.offset_right = 420.0
	boss_b.offset_top = 304.0
	boss_b.offset_bottom = 468.0
	boss_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_b.visible = false
	boss_b.configure_pixel("panel_popup_pink", 36, 26, Color(COL_MAGENTA.r, COL_MAGENTA.g, COL_MAGENTA.b, 0.36), 24)
	_boss_banner = boss_b
	_ui_layer.add_child(_boss_banner)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.name = "VBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	_boss_banner.add_child(vb)

	var t: Label = Label.new()
	t.name = "Title"
	t.text = "BOSS INCOMING"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(t, 46, COL_MAGENTA.lightened(0.12), true)
	t.add_theme_color_override("font_shadow_color", Color(1.0, 0.18, 0.52, 0.48))
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", 0)
	t.add_theme_constant_override("shadow_outline_size", 18)
	vb.add_child(t)

	var s: Label = Label.new()
	s.name = "Sub"
	s.text = "ORBITAL DREADNOUGHT"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(s, 21, COL_GOLD, true)
	vb.add_child(s)


func _make_notification_dot() -> Panel:
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2(22.0, 22.0)
	dot.size = Vector2(22.0, 22.0)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.anchor_left = 1.0
	dot.anchor_right = 1.0
	dot.anchor_top = 0.0
	dot.anchor_bottom = 0.0
	dot.offset_left = -16.0
	dot.offset_right = 6.0
	dot.offset_top = -6.0
	dot.offset_bottom = 16.0
	dot.visible = false
	var sb: StyleBoxFlat = UIStyle.make_glow_stylebox(COL_GOLD, Color("#070913"), 2, 11, 0, 0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 12)
	dot.add_theme_stylebox_override("panel", sb)
	return dot


func _build_main_menu() -> void:
	_menu_root = Control.new()
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_menu_root)

	_menu_outer_margin = MarginContainer.new()
	_menu_outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_outer_margin.add_theme_constant_override("margin_left", 28)
	_menu_outer_margin.add_theme_constant_override("margin_right", 28)
	_menu_outer_margin.add_theme_constant_override("margin_top", 48)
	_menu_outer_margin.add_theme_constant_override("margin_bottom", 48)
	_menu_root.add_child(_menu_outer_margin)

	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 20)
	_menu_layout_box = layout
	_menu_outer_margin.add_child(layout)

	# 1. Clean Top Bar: Left = Gold Crystal Readout | Right = Large Mobile-Friendly Settings Gear Button
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 16)
	layout.add_child(top_bar)

	var crystal_pill: PanelContainer = PanelContainer.new()
	crystal_pill.custom_minimum_size = Vector2(216.0, 96.0)
	crystal_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crystal_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crystal_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar", 24, 12, Color(0.66, 0.72, 0.82, 0.90)))
	top_bar.add_child(crystal_pill)

	var cry_group: HBoxContainer = HBoxContainer.new()
	cry_group.alignment = BoxContainer.ALIGNMENT_CENTER
	cry_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cry_group.add_theme_constant_override("separation", 10)
	crystal_pill.add_child(cry_group)

	cry_group.add_child(UIIcons.make_icon_rect("crystal", 36, COL_GOLD))

	_menu_crystals_label = Label.new()
	_menu_crystals_label.text = "0"
	UIStyle.apply_display_font(_menu_crystals_label, 30, COL_GOLD, false)
	cry_group.add_child(_menu_crystals_label)

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_spacer)

	var gear_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	gear_btn.text = ""
	gear_btn.custom_minimum_size = Vector2(98.0, 98.0)
	gear_btn.setup_style(COL_CYAN, false, 24, 16, 16, 16, 8.0, 0.12, "settings", 44, "panel_topbar")
	gear_btn.set_surface_tint(Color(0.68, 0.74, 0.84, 0.92))
	gear_btn.set_custom_colors(Color("#DCE8FA"), Color("#A9C2DF"))
	_attach_button_juice(gear_btn)
	gear_btn.pressed.connect(_open_settings_overlay)
	_menu_settings_btn = gear_btn
	top_bar.add_child(_menu_settings_btn)

	# 2. Hero Title Block + Muted Best Wave Readout
	var title_pad: Control = Control.new()
	title_pad.custom_minimum_size = Vector2(0.0, 8.0)
	title_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(title_pad)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_theme_constant_override("separation", 8)
	layout.add_child(title_box)

	var main_title: Label = Label.new()
	main_title.text = "ORBIT CORE"
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(main_title, 84, Color("#EEF4FC"), true)
	main_title.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.94))
	main_title.add_theme_constant_override("outline_size", 6)
	main_title.add_theme_color_override("font_shadow_color", Color(0.62, 0.74, 0.92, 0.16))
	main_title.add_theme_constant_override("shadow_offset_x", 0)
	main_title.add_theme_constant_override("shadow_offset_y", 2)
	main_title.add_theme_constant_override("shadow_outline_size", 12)
	_menu_title_label = main_title
	title_box.add_child(main_title)

	var title_rule_center: CenterContainer = CenterContainer.new()
	title_rule_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(title_rule_center)

	var title_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	title_rule.custom_minimum_size = Vector2(360.0, 10.0)
	title_rule.setup(Color(0.58, 0.70, 0.86, 0.70), true)
	_menu_title_rule = title_rule
	title_rule_center.add_child(title_rule)

	var subtitle: Label = Label.new()
	subtitle.text = Localization.t("menu_subtitle")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(subtitle, 22, Color("#7E91AE"), true)
	_menu_subtitle_label = subtitle
	title_box.add_child(subtitle)

	_menu_best_label = Label.new()
	_menu_best_label.text = "Best: Wave 0"
	_menu_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(_menu_best_label, 22, Color("#566882"), false)
	title_box.add_child(_menu_best_label)

	# 3. Generous Open Center Stage for Enlarged Live Core & Orbiting Ship
	var center_spacer: Control = Control.new()
	center_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(center_spacer)

	# 4. Sleek Minimalist Dark Obsidian-Platinum Hero PLAY CTA (Cohesive with Page!)
	var play_center: CenterContainer = CenterContainer.new()
	layout.add_child(play_center)

	var play_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(740.0, 134.0)
	play_btn.setup_style(Color("#8FA8C8"), false, 46, 20, 32, 16, 16.0, 0.34, "play", 34, "panel_topbar")
	play_btn.set_surface_tint(Color(0.92, 0.96, 1.0, 0.98))
	play_btn.set_custom_colors(Color("#F4F8FF"), Color("#F4F8FF"))
	play_btn.set_hero_trim(true, Color("#8FA8C8"))
	_attach_button_juice(play_btn)
	play_btn.pressed.connect(_start_new_run)
	_play_button = play_btn
	play_center.add_child(_play_button)

	# 5. Unified 3-Button Dark Obsidian Mobile Tile Navigation Row (Upgrades, Missions, Skins)
	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 18)
	layout.add_child(nav_row)

	var dark_tile_tint: Color = Color(0.58, 0.64, 0.74, 0.90)
	var dark_tile_txt: Color = Color("#CBD8EC")
	var dark_tile_ico: Color = Color("#8EA4C4")

	var upgrades_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	upgrades_btn.text = "UPGRADES"
	upgrades_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrades_btn.custom_minimum_size = Vector2(0.0, 136.0)
	upgrades_btn.setup_style(Color("#6E84A4"), false, 24, 16, 12, 14, 0.0, 0.0, "upgrades", 42, "panel_topbar", true)
	upgrades_btn.set_surface_tint(dark_tile_tint)
	upgrades_btn.set_custom_colors(dark_tile_txt, dark_tile_ico)
	_attach_button_juice(upgrades_btn)
	upgrades_btn.pressed.connect(_open_upgrades_sheet)
	_menu_upgrades_btn = upgrades_btn
	_menu_upgrades_dot = _make_notification_dot()
	_menu_upgrades_btn.add_child(_menu_upgrades_dot)
	nav_row.add_child(_menu_upgrades_btn)

	var missions_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	missions_btn.text = "MISSIONS"
	missions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_btn.custom_minimum_size = Vector2(0.0, 136.0)
	missions_btn.setup_style(Color("#6E84A4"), false, 24, 16, 12, 14, 0.0, 0.0, "trophy", 42, "panel_topbar", true)
	missions_btn.set_surface_tint(dark_tile_tint)
	missions_btn.set_custom_colors(dark_tile_txt, dark_tile_ico)
	_attach_button_juice(missions_btn)
	missions_btn.pressed.connect(_open_missions_overlay)
	_menu_missions_btn = missions_btn
	_menu_missions_dot = _make_notification_dot()
	_menu_missions_btn.add_child(_menu_missions_dot)
	nav_row.add_child(_menu_missions_btn)

	var skins_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	skins_btn.text = "SKINS"
	skins_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skins_btn.custom_minimum_size = Vector2(0.0, 136.0)
	skins_btn.setup_style(Color("#6E84A4"), false, 24, 16, 12, 14, 0.0, 0.0, "skins", 42, "panel_topbar", true)
	skins_btn.set_surface_tint(dark_tile_tint)
	skins_btn.set_custom_colors(dark_tile_txt, dark_tile_ico)
	_attach_button_juice(skins_btn)
	skins_btn.pressed.connect(_open_skins_overlay)
	_menu_skins_btn = skins_btn
	_menu_skins_dot = _make_notification_dot()
	_menu_skins_btn.add_child(_menu_skins_dot)
	nav_row.add_child(_menu_skins_btn)

	var bottom_pad_ctrl: Control = Control.new()
	bottom_pad_ctrl.custom_minimum_size = Vector2(0.0, 10.0)
	bottom_pad_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(bottom_pad_ctrl)


func _build_settings_overlay() -> void:
	_settings_overlay = _create_modal_backdrop()
	_settings_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			AudioManager.play_ui_click()
			_hide_overlay(_settings_overlay)
	)
	_ui_layer.add_child(_settings_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_settings_overlay.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(840.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.configure_pixel("panel_popup_cyan", 42, 36, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.28), 24)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 14)
	vb.add_child(hdr_row)

	hdr_row.add_child(UIIcons.make_icon_rect("settings", 38, COL_CYAN))

	var title: Label = Label.new()
	title.text = Localization.t("settings_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(title, 38, COL_CYAN, true)
	_settings_title_label = title
	hdr_row.add_child(title)

	var rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	rule.setup(COL_CYAN, true)
	vb.add_child(rule)

	var sfx_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	sfx_btn.text = Localization.t("settings_sfx_on")
	sfx_btn.custom_minimum_size = Vector2(0.0, 94.0)
	sfx_btn.setup_style(COL_CYAN, false, 26, 16, 22, 14, 12.0, 0.24, "sound_on", 32, "panel_topbar")
	_attach_button_juice(sfx_btn)
	sfx_btn.pressed.connect(func() -> void:
		SaveManager.set_sound_enabled(not SaveManager.sound_enabled)
		AudioManager.play_ui_click()
	)
	_menu_sound_btn = sfx_btn
	vb.add_child(_menu_sound_btn)

	# Full-width Adaptive Synth Pulse & Haptics buttons (comfortable mobile targets)
	var music_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	music_btn.text = Localization.t("settings_music_on")
	music_btn.custom_minimum_size = Vector2(0.0, 90.0)
	music_btn.setup_style(COL_CYAN, false, 24, 16, 20, 14, 10.0, 0.20, "music", 30, "panel_topbar")
	_attach_button_juice(music_btn)
	music_btn.pressed.connect(func() -> void:
		SaveManager.set_music_enabled(not SaveManager.music_enabled)
		AudioManager.play_ui_click()
	)
	_menu_music_btn = music_btn
	vb.add_child(_menu_music_btn)

	var haptics_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	haptics_btn.text = Localization.t("settings_haptics_on")
	haptics_btn.custom_minimum_size = Vector2(0.0, 90.0)
	haptics_btn.setup_style(COL_CYAN, false, 24, 16, 20, 14, 10.0, 0.20, "haptics", 30, "panel_topbar")
	_attach_button_juice(haptics_btn)
	haptics_btn.pressed.connect(func() -> void:
		SaveManager.set_haptics_enabled(not SaveManager.haptics_enabled)
		AudioManager.play_ui_click()
		AudioManager.vibrate(20, 0.5)
	)
	_menu_haptics_btn = haptics_btn
	vb.add_child(_menu_haptics_btn)

	# Language Selector Row (ENGLISH / TÜRKÇE)
	var lang_section: VBoxContainer = VBoxContainer.new()
	lang_section.add_theme_constant_override("separation", 10)
	vb.add_child(lang_section)

	var lang_hdr: HBoxContainer = HBoxContainer.new()
	lang_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_hdr.add_theme_constant_override("separation", 8)
	lang_section.add_child(lang_hdr)

	lang_hdr.add_child(UIIcons.make_icon_rect("language", 26, UIStyle.COL_TEXT_SUB))

	var lang_lbl: Label = Label.new()
	lang_lbl.text = Localization.t("settings_language_label")
	lang_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(lang_lbl, 21, UIStyle.COL_TEXT_SUB, true)
	_settings_lang_label = lang_lbl
	lang_hdr.add_child(lang_lbl)

	var lang_row: HBoxContainer = HBoxContainer.new()
	lang_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_row.add_theme_constant_override("separation", 16)
	lang_section.add_child(lang_row)

	var en_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	en_btn.text = "ENGLISH"
	en_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en_btn.custom_minimum_size = Vector2(0.0, 88.0)
	en_btn.setup_style(COL_CYAN, true, 25, 16, 18, 12, 14.0, 0.36, "", 0, "btn_cyan")
	_attach_button_juice(en_btn)
	en_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SaveManager.set_language(Localization.LANG_EN)
	)
	_settings_lang_en_btn = en_btn
	lang_row.add_child(_settings_lang_en_btn)

	var tr_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	tr_btn.text = "TÜRKÇE"
	tr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_btn.custom_minimum_size = Vector2(0.0, 88.0)
	tr_btn.setup_style(COL_CYAN, false, 25, 16, 18, 12, 8.0, 0.14, "", 0, "panel_topbar")
	_attach_button_juice(tr_btn)
	tr_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SaveManager.set_language(Localization.LANG_TR)
	)
	_settings_lang_tr_btn = tr_btn
	lang_row.add_child(_settings_lang_tr_btn)

	var ads_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	ads_btn.text = Localization.t("settings_remove_ads")
	ads_btn.custom_minimum_size = Vector2(0.0, 94.0)
	ads_btn.setup_style(COL_GOLD, false, 26, 16, 22, 14, 14.0, 0.28, "no_ads", 32, "panel_topbar_gold")
	_attach_button_juice(ads_btn)
	ads_btn.pressed.connect(func() -> void:
		AdManager.purchase_remove_ads()
		_refresh_settings_ui()
	)
	_menu_remove_ads_btn = ads_btn
	vb.add_child(_menu_remove_ads_btn)

	var close_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	close_btn.text = Localization.t("btn_close")
	close_btn.custom_minimum_size = Vector2(0.0, 88.0)
	close_btn.setup_style(COL_CYAN, false, 26, 16, 22, 14, 10.0, 0.20, "", 0, "panel_topbar")
	_attach_button_juice(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_hide_overlay(_settings_overlay)
	)
	_settings_close_btn = close_btn
	vb.add_child(close_btn)


func _open_settings_overlay() -> void:
	AudioManager.play_ui_click()
	_refresh_settings_ui()
	_show_overlay(_settings_overlay)


func _build_upgrades_sheet_overlay() -> void:
	_upgrades_sheet_overlay = _create_modal_backdrop()
	_upgrades_sheet_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			AudioManager.play_ui_click()
			_hide_overlay(_upgrades_sheet_overlay)
	)
	_ui_layer.add_child(_upgrades_sheet_overlay)

	_upgrades_sheet_margin = MarginContainer.new()
	_upgrades_sheet_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_upgrades_sheet_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_upgrades_sheet_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	_upgrades_sheet_margin.add_theme_constant_override("margin_left", 24)
	_upgrades_sheet_margin.add_theme_constant_override("margin_right", 24)
	_upgrades_sheet_margin.add_theme_constant_override("margin_bottom", 48)
	_upgrades_sheet_overlay.add_child(_upgrades_sheet_margin)

	# Permanent Meta-Upgrades Bottom Sheet (Exact existing 4-card design & colors!)
	var shop_panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	shop_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_panel.configure_pixel("panel_popup_cyan", 32, 28, Color(0.0, 0.94, 1.0, 0.24), 24)
	_upgrades_sheet_panel = shop_panel
	_upgrades_sheet_margin.add_child(shop_panel)

	var shop_v: VBoxContainer = VBoxContainer.new()
	shop_v.add_theme_constant_override("separation", 16)
	shop_panel.add_child(shop_v)

	var shop_hdr_row: HBoxContainer = HBoxContainer.new()
	shop_hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_hdr_row.add_theme_constant_override("separation", 16)
	shop_v.add_child(shop_hdr_row)

	shop_hdr_row.add_child(UIIcons.make_icon_rect("upgrades", 30, COL_GOLD))

	var shop_hdr: Label = Label.new()
	shop_hdr.text = Localization.t("upgrades_title")
	shop_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_display_font(shop_hdr, 28, COL_GOLD, true)
	_upgrades_title_label = shop_hdr
	shop_hdr_row.add_child(shop_hdr)

	var wallet_pill: PanelContainer = PanelContainer.new()
	wallet_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wallet_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 16, 8))
	shop_hdr_row.add_child(wallet_pill)

	var wallet_h: HBoxContainer = HBoxContainer.new()
	wallet_h.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_h.add_theme_constant_override("separation", 8)
	wallet_pill.add_child(wallet_h)
	wallet_h.add_child(UIIcons.make_icon_rect("crystal", 24, COL_GOLD))

	_upgrades_wallet_label = Label.new()
	_upgrades_wallet_label.text = "0"
	UIStyle.apply_display_font(_upgrades_wallet_label, 22, COL_GOLD, false)
	wallet_h.add_child(_upgrades_wallet_label)

	var shop_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	shop_rule.setup(COL_GOLD, true)
	shop_v.add_child(shop_rule)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	shop_v.add_child(grid)

	var upgrade_order: Array[String] = ["damage", "fire_rate", "max_hp", "crystal_gain"]
	var upgrade_colors: Dictionary = {
		"damage": COL_MAGENTA,
		"fire_rate": COL_CYAN,
		"max_hp": Color("#4DFF9E"),
		"crystal_gain": COL_GOLD,
	}
	var upgrade_card_keys: Dictionary = {
		"damage": "card_pink",
		"fire_rate": "card_cyan",
		"max_hp": "card_green",
		"crystal_gain": "card_gold",
	}
	var upgrade_slot_keys: Dictionary = {
		"damage": "slot_pink",
		"fire_rate": "slot_cyan",
		"max_hp": "slot_green",
		"crystal_gain": "slot_gold",
	}

	for uid: String in upgrade_order:
		var cfg: Dictionary = SaveManager.META_CONFIG[uid] as Dictionary
		var accent: Color = upgrade_colors[uid] as Color
		var c_key: String = str(upgrade_card_keys[uid])
		var s_key: String = str(upgrade_slot_keys[uid])

		var tile: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.configure_pixel(c_key, 22, 18, Color(accent.r, accent.g, accent.b, 0.22), 14)
		grid.add_child(tile)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 12)
		tile.add_child(tv)

		var header_row: HBoxContainer = HBoxContainer.new()
		header_row.alignment = BoxContainer.ALIGNMENT_CENTER
		header_row.add_theme_constant_override("separation", 12)
		tv.add_child(header_row)

		var icon_badge: PanelContainer = PanelContainer.new()
		icon_badge.custom_minimum_size = Vector2(54.0, 54.0)
		icon_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_badge.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(s_key, 10, 10))
		header_row.add_child(icon_badge)

		var icon_rect: TextureRect = UIIcons.make_icon_rect(uid, 32, Color.WHITE)
		icon_badge.add_child(icon_rect)

		var title_stat_v: VBoxContainer = VBoxContainer.new()
		title_stat_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_stat_v.alignment = BoxContainer.ALIGNMENT_CENTER
		title_stat_v.add_theme_constant_override("separation", 2)
		header_row.add_child(title_stat_v)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(cfg["title"])
		UIStyle.apply_display_font(name_lbl, 21, UIStyle.COL_TEXT_BRIGHT, false)
		title_stat_v.add_child(name_lbl)

		var stat_lbl: Label = Label.new()
		stat_lbl.text = "%s / LV" % str(cfg["short_stat"])
		UIStyle.apply_body_font(stat_lbl, 18, UIStyle.COL_TEXT_SUB, true)
		title_stat_v.add_child(stat_lbl)

		var lv_lbl: Label = Label.new()
		lv_lbl.text = "LV 0/10"
		lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.apply_label_font(lv_lbl, 17, accent, true)
		header_row.add_child(lv_lbl)

		var pips: UIStyle.LevelPips = UIStyle.LevelPips.new()
		pips.set_state(0, int(cfg["max_level"]), accent, false, false)
		tv.add_child(pips)

		var buy_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		buy_btn.text = "25"
		buy_btn.custom_minimum_size = Vector2(0.0, 84.0)
		buy_btn.setup_style(accent, false, 26, 14, 16, 12, 14.0, 0.30, "crystal", 28)
		_attach_button_juice(buy_btn)
		buy_btn.pressed.connect(func() -> void:
			if SaveManager.buy_meta_upgrade(uid):
				AudioManager.play_upgrade_buy()
		)
		tv.add_child(buy_btn)

		_meta_cards[uid] = {
			"level": lv_lbl,
			"button": buy_btn,
			"tile": tile,
			"pips": pips,
			"icon_badge": icon_badge,
			"icon_rect": icon_rect,
			"name": name_lbl,
			"stat": stat_lbl,
			"accent": accent,
			"card_key": c_key,
			"slot_key": s_key,
		}

	var close_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	close_btn.text = Localization.t("btn_close")
	close_btn.custom_minimum_size = Vector2(0.0, 90.0)
	close_btn.setup_style(COL_CYAN, false, 26, 16, 22, 14, 12.0, 0.22, "", 0, "panel_topbar")
	_attach_button_juice(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_hide_overlay(_upgrades_sheet_overlay)
	)
	_upgrades_close_btn = close_btn
	shop_v.add_child(close_btn)


func _open_upgrades_sheet() -> void:
	AudioManager.play_ui_click()
	_refresh_menu_stats()
	if _upgrades_sheet_fade_tween != null and _upgrades_sheet_fade_tween.is_valid():
		_upgrades_sheet_fade_tween.kill()
	if _upgrades_sheet_slide_tween != null and _upgrades_sheet_slide_tween.is_valid():
		_upgrades_sheet_slide_tween.kill()

	_upgrades_sheet_overlay.visible = true
	_upgrades_sheet_overlay.modulate.a = 0.0
	_upgrades_sheet_fade_tween = create_tween()
	_upgrades_sheet_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_upgrades_sheet_fade_tween.tween_property(_upgrades_sheet_overlay, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _upgrades_sheet_panel != null:
		_upgrades_sheet_panel.modulate.a = 0.0
		_upgrades_sheet_panel.position.y = 120.0
		_upgrades_sheet_slide_tween = create_tween()
		_upgrades_sheet_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_upgrades_sheet_slide_tween.set_parallel(true)
		_upgrades_sheet_slide_tween.tween_property(_upgrades_sheet_panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_upgrades_sheet_slide_tween.tween_property(_upgrades_sheet_panel, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_missions_overlay() -> void:
	_missions_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_missions_overlay)

	var scroll_margin: MarginContainer = _create_modal_safe_margin()
	_missions_overlay.add_child(scroll_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_margin.add_child(scroll)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(920.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.configure_pixel("panel_popup_gold", 40, 36, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.30), 26)
	center.add_child(panel)

	var dismiss_outside: Callable = func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not panel.get_global_rect().has_point(mb.global_position):
				AudioManager.play_ui_click()
				_hide_overlay(_missions_overlay)
	scroll.gui_input.connect(dismiss_outside)
	_missions_overlay.gui_input.connect(dismiss_outside)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 14)
	vb.add_child(hdr_row)

	hdr_row.add_child(UIIcons.make_icon_rect("trophy", 36, COL_GOLD))

	var title: Label = Label.new()
	title.text = Localization.t("missions_title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_display_font(title, 36, COL_GOLD, true)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.82, 0.35, 0.36))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 16)
	_missions_title_label = title
	hdr_row.add_child(title)

	var wallet_pill: PanelContainer = PanelContainer.new()
	wallet_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wallet_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 14, 8))
	hdr_row.add_child(wallet_pill)

	var wallet_h: HBoxContainer = HBoxContainer.new()
	wallet_h.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_h.add_theme_constant_override("separation", 8)
	wallet_pill.add_child(wallet_h)
	wallet_h.add_child(UIIcons.make_icon_rect("crystal", 24, COL_GOLD))

	_missions_wallet_label = Label.new()
	_missions_wallet_label.text = "0"
	UIStyle.apply_display_font(_missions_wallet_label, 22, COL_GOLD, false)
	wallet_h.add_child(_missions_wallet_label)

	# Segmented Tab Switcher: MISSIONS | CODEX
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 12)
	vb.add_child(tab_row)

	var tab_m_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	tab_m_btn.text = Localization.t("tab_missions")
	tab_m_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_m_btn.custom_minimum_size = Vector2(0.0, 74.0)
	tab_m_btn.setup_style(COL_GOLD, true, 22, 14, 14, 8, 12.0, 0.36, "trophy", 24, "btn_gold")
	_attach_button_juice(tab_m_btn)
	tab_m_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_missions_tab(0)
	)
	_missions_tab_missions_btn = tab_m_btn
	tab_row.add_child(_missions_tab_missions_btn)

	var tab_c_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	tab_c_btn.text = Localization.t("tab_codex")
	tab_c_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_c_btn.custom_minimum_size = Vector2(0.0, 74.0)
	tab_c_btn.setup_style(COL_CYAN, false, 22, 14, 14, 8, 8.0, 0.16, "star", 24, "panel_topbar")
	_attach_button_juice(tab_c_btn)
	tab_c_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_missions_tab(1)
	)
	_missions_tab_codex_btn = tab_c_btn
	tab_row.add_child(_missions_tab_codex_btn)

	_missions_tab_page = VBoxContainer.new()
	_missions_tab_page.add_theme_constant_override("separation", 16)
	vb.add_child(_missions_tab_page)

	_missions_streak_label = Label.new()
	_missions_streak_label.text = "DAILY STREAK: 0 DAYS  •  COMPLETE ALL 3 FOR BONUS"
	_missions_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(_missions_streak_label, 20, UIStyle.COL_TEXT_SUB, true)
	_missions_tab_page.add_child(_missions_streak_label)

	var rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	rule.setup(COL_GOLD, true)
	_missions_tab_page.add_child(rule)

	_missions_weekly_box = VBoxContainer.new()
	_missions_weekly_box.add_theme_constant_override("separation", 10)
	_missions_tab_page.add_child(_missions_weekly_box)

	_missions_list_box = VBoxContainer.new()
	_missions_list_box.add_theme_constant_override("separation", 14)
	_missions_tab_page.add_child(_missions_list_box)

	var bonus_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	bonus_rule.setup(COL_GOLD, false)
	_missions_tab_page.add_child(bonus_rule)

	var streak_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	streak_btn.text = "COMPLETE ALL 3 (+80)"
	streak_btn.custom_minimum_size = Vector2(0.0, 90.0)
	streak_btn.setup_style(COL_GOLD, false, 24, 18, 22, 14, 16.0, 0.34, "chest", 28, "panel_topbar_gold")
	_attach_button_juice(streak_btn)
	streak_btn.pressed.connect(_on_claim_daily_streak_pressed)
	_missions_streak_btn = streak_btn
	_missions_tab_page.add_child(_missions_streak_btn)

	_codex_tab_page = VBoxContainer.new()
	_codex_tab_page.visible = false
	_codex_tab_page.add_theme_constant_override("separation", 14)
	vb.add_child(_codex_tab_page)

	var close_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	close_btn.text = Localization.t("btn_close")
	close_btn.custom_minimum_size = Vector2(0.0, 90.0)
	close_btn.setup_style(COL_CYAN, false, 26, 18, 22, 14, 14.0, 0.24, "", 0, "panel_topbar")
	_attach_button_juice(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_hide_overlay(_missions_overlay)
	)
	_missions_close_btn = close_btn
	vb.add_child(close_btn)


func _open_missions_overlay() -> void:
	AudioManager.play_ui_click()
	SaveManager.ensure_daily_missions_current()
	SaveManager.ensure_weekly_challenge_current()
	var total_claimable: int = SaveManager.get_claimable_mission_count()
	var codex_claimable: int = SaveManager.get_claimable_codex_count()
	_missions_active_tab = 1 if (codex_claimable > 0 and codex_claimable == total_claimable) else 0
	_set_missions_tab(_missions_active_tab)
	_show_overlay(_missions_overlay)


func _set_missions_tab(tab_idx: int) -> void:
	_missions_active_tab = clampi(tab_idx, 0, 1)
	if _missions_tab_page != null:
		_missions_tab_page.visible = (_missions_active_tab == 0)
	if _codex_tab_page != null:
		_codex_tab_page.visible = (_missions_active_tab == 1)
	_refresh_missions_tab_buttons()
	if _missions_active_tab == 0:
		_rebuild_missions_content()
	else:
		_rebuild_codex_content()


func _refresh_missions_tab_buttons() -> void:
	var codex_claimable: int = SaveManager.get_claimable_codex_count()
	if _missions_title_label != null:
		_missions_title_label.text = Localization.t("missions_title") if _missions_active_tab == 0 else Localization.t("tab_codex")
	if _missions_tab_missions_btn != null:
		_missions_tab_missions_btn.text = Localization.t("tab_missions")
		var active_m: bool = (_missions_active_tab == 0)
		_missions_tab_missions_btn.setup_style(COL_GOLD, active_m, 22, 14, 14, 8, 12.0 if active_m else 6.0, 0.36 if active_m else 0.12, "trophy", 24, "btn_gold" if active_m else "panel_topbar")
	if _missions_tab_codex_btn != null:
		_missions_tab_codex_btn.text = Localization.tf("tab_codex_badge", [codex_claimable]) if codex_claimable > 0 else Localization.t("tab_codex")
		var active_c: bool = (_missions_active_tab == 1)
		_missions_tab_codex_btn.setup_style(COL_CYAN, active_c, 22, 14, 14, 8, 12.0 if active_c else 6.0, 0.36 if active_c else 0.14, "star", 24, "btn_cyan" if active_c else ("panel_topbar_gold" if codex_claimable > 0 else "panel_topbar"))


func _rebuild_codex_content() -> void:
	if _codex_tab_page == null:
		return
	for child: Node in _codex_tab_page.get_children():
		child.queue_free()

	if _missions_wallet_label != null:
		_missions_wallet_label.text = "%d" % SaveManager.crystals

	# 1. Career Statistics Summary Card (2x2 Grid)
	var career_panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	career_panel.configure_pixel("panel_topbar", 24, 18, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.22), 14)
	_codex_tab_page.add_child(career_panel)

	var career_v: VBoxContainer = VBoxContainer.new()
	career_v.add_theme_constant_override("separation", 10)
	career_panel.add_child(career_v)

	var career_hdr: Label = Label.new()
	career_hdr.text = Localization.t("codex_career_title")
	career_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(career_hdr, 20, COL_CYAN, true)
	career_v.add_child(career_hdr)

	var career_grid: GridContainer = GridContainer.new()
	career_grid.columns = 2
	career_grid.add_theme_constant_override("h_separation", 20)
	career_grid.add_theme_constant_override("v_separation", 8)
	career_v.add_child(career_grid)

	_add_codex_stat_cell(career_grid, Localization.t("codex_stat_kills"), "%d" % SaveManager.career_kills, UIStyle.COL_TEXT_BRIGHT)
	_add_codex_stat_cell(career_grid, Localization.t("codex_stat_bosses"), "%d" % SaveManager.career_boss_kills, COL_MAGENTA.lightened(0.18))
	_add_codex_stat_cell(career_grid, Localization.t("codex_stat_streak"), "%d" % SaveManager.career_best_streak, COL_GOLD)
	_add_codex_stat_cell(career_grid, Localization.t("codex_stat_runs"), "%d" % SaveManager.total_runs, COL_CYAN)

	# 2. Synergy Evolutions (X/3)
	var evo_disc_count: int = 0
	for evo_e: Dictionary in CodexDatabase.EVOLUTION_ENTRIES:
		if SaveManager.is_codex_discovered(str(evo_e["id"])):
			evo_disc_count += 1

	var evo_hdr: Label = Label.new()
	evo_hdr.text = Localization.tf("codex_evo_section", [evo_disc_count, CodexDatabase.EVOLUTION_ENTRIES.size()])
	UIStyle.apply_display_font(evo_hdr, 21, COL_GOLD, true)
	_codex_tab_page.add_child(evo_hdr)

	for evo_e: Dictionary in CodexDatabase.EVOLUTION_ENTRIES:
		var eid: String = str(evo_e["id"])
		var accent: Color = evo_e["accent"] as Color
		var reward: int = int(evo_e["reward"])
		var disc: bool = SaveManager.is_codex_discovered(eid)
		var can_claim: bool = SaveManager.can_claim_codex(eid)

		var upg_data: Dictionary = {}
		for u_entry: Dictionary in UpgradeDatabase.EVOLUTIONS:
			if str(u_entry["id"]) == eid:
				upg_data = u_entry
				break

		var e_card: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		var ck: String = "card_gold" if can_claim else ("card_pink" if disc else "card_dim")
		e_card.configure_pixel(ck, 20, 14, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.28) if can_claim else Color(0, 0, 0, 0), 14 if can_claim else 0)
		_codex_tab_page.add_child(e_card)

		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		e_card.add_child(row)

		var icon: UpgradeIcon = UpgradeIcon.new()
		icon.custom_minimum_size = Vector2(58.0, 58.0)
		icon.setup(eid, accent if disc else Color("#4C5D7A"))
		icon.modulate = Color.WHITE if disc else Color(0.55, 0.60, 0.72, 0.65)
		row.add_child(icon)

		var txt_v: VBoxContainer = VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_v.add_theme_constant_override("separation", 3)
		row.add_child(txt_v)

		var title_l: Label = Label.new()
		title_l.text = UpgradeDatabase.get_upgrade_title(upg_data) if disc else Localization.t("codex_locked")
		UIStyle.apply_display_font(title_l, 20, UIStyle.COL_TEXT_BRIGHT if disc else UIStyle.COL_TEXT_DIM, disc)
		txt_v.add_child(title_l)

		var syn_l: Label = Label.new()
		syn_l.text = UpgradeDatabase.get_synergy_label(upg_data)
		UIStyle.apply_body_font(syn_l, 16, COL_GOLD if disc else UIStyle.COL_TEXT_DIM, true)
		txt_v.add_child(syn_l)

		_add_codex_status_control(row, eid, disc, can_claim, reward)

	# 3. Threat Archive (6 Enemies & Comet in 2-Column Grid)
	var enemy_disc_count: int = 0
	for en_e: Dictionary in CodexDatabase.ENEMY_ENTRIES:
		if SaveManager.is_codex_discovered(str(en_e["id"])):
			enemy_disc_count += 1

	var en_hdr: Label = Label.new()
	en_hdr.text = Localization.tf("codex_enemy_section", [enemy_disc_count, CodexDatabase.ENEMY_ENTRIES.size()])
	UIStyle.apply_display_font(en_hdr, 21, COL_CYAN, true)
	_codex_tab_page.add_child(en_hdr)

	var en_grid: GridContainer = GridContainer.new()
	en_grid.columns = 2
	en_grid.add_theme_constant_override("h_separation", 12)
	en_grid.add_theme_constant_override("v_separation", 12)
	_codex_tab_page.add_child(en_grid)

	for en_e: Dictionary in CodexDatabase.ENEMY_ENTRIES:
		var cid: String = str(en_e["id"])
		var accent: Color = en_e["accent"] as Color
		var reward: int = int(en_e["reward"])
		var disc: bool = SaveManager.is_codex_discovered(cid)
		var can_claim: bool = SaveManager.can_claim_codex(cid)

		var tile: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ck: String = "card_gold" if can_claim else ("card_cyan" if disc else "card_dim")
		tile.configure_pixel(ck, 16, 14, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.24) if can_claim else Color(0, 0, 0, 0), 12 if can_claim else 0)
		en_grid.add_child(tile)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 8)
		tile.add_child(tv)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.alignment = BoxContainer.ALIGNMENT_CENTER
		top_h.add_theme_constant_override("separation", 10)
		tv.add_child(top_h)

		var glyph: CodexDatabase.EnemyGlyphPreview = CodexDatabase.EnemyGlyphPreview.new()
		glyph.setup(cid, accent, disc)
		top_h.add_child(glyph)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		top_h.add_child(info_v)

		var name_l: Label = Label.new()
		name_l.text = CodexDatabase.get_entry_title(cid) if disc else Localization.t("codex_locked")
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.apply_display_font(name_l, 17, accent.lightened(0.18) if disc else UIStyle.COL_TEXT_DIM, disc)
		info_v.add_child(name_l)

		var desc_l: Label = Label.new()
		desc_l.text = CodexDatabase.get_entry_desc(cid) if disc else Localization.t("codex_undiscovered")
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.apply_body_font(desc_l, 15, UIStyle.COL_TEXT_SUB if disc else UIStyle.COL_TEXT_DIM, false)
		info_v.add_child(desc_l)

		_add_codex_status_control(tv, cid, disc, can_claim, reward)


func _add_codex_stat_cell(grid: GridContainer, label_txt: String, val_txt: String, col: Color) -> void:
	var cell: HBoxContainer = HBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 8)
	grid.add_child(cell)

	var l: Label = Label.new()
	l.text = label_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_body_font(l, 17, UIStyle.COL_TEXT_SUB, true)
	cell.add_child(l)

	var v: Label = Label.new()
	v.text = val_txt
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.apply_display_font(v, 20, col, false)
	cell.add_child(v)


func _add_codex_status_control(parent: Control, entry_id: String, disc: bool, can_claim: bool, reward: int) -> void:
	if can_claim:
		var claim_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		claim_btn.text = Localization.tf("codex_claim_fmt", [reward])
		claim_btn.custom_minimum_size = Vector2(180.0, 62.0)
		claim_btn.setup_style(COL_GOLD, true, 19, 12, 12, 8, 12.0, 0.36, "crystal", 22, "btn_gold")
		_attach_button_juice(claim_btn)
		claim_btn.pressed.connect(func() -> void:
			var gained: int = SaveManager.claim_codex_reward(entry_id)
			if gained > 0:
				AudioManager.play_upgrade_buy()
		)
		parent.add_child(claim_btn)
	else:
		var tag: Label = Label.new()
		tag.text = Localization.t("codex_claimed") if disc else Localization.t("codex_undiscovered")
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.apply_label_font(tag, 15, UIStyle.COL_EMERALD if disc else UIStyle.COL_TEXT_DIM, true)
		parent.add_child(tag)


func _rebuild_missions_content() -> void:
	if _missions_list_box == null:
		return
	if _missions_weekly_box != null:
		for w_child: Node in _missions_weekly_box.get_children():
			w_child.queue_free()
		_build_weekly_mutator_card()
	for child: Node in _missions_list_box.get_children():
		child.queue_free()

	_missions_wallet_label.text = "%d" % SaveManager.crystals
	var streak_days: int = SaveManager.daily_streak
	var streak_key: String = "missions_streak_line_one" if streak_days == 1 else "missions_streak_line_many"
	_missions_streak_label.text = Localization.tf(streak_key, [streak_days])

	for m: Dictionary in SaveManager.daily_missions:
		var mid: String = str(m.get("id", ""))
		var title_txt: String = DailyMissionDatabase.get_mission_title(mid, str(m.get("title", "")))
		var prog: int = int(m.get("progress", 0))
		var target_val: int = maxi(1, int(m.get("target", 1)))
		var reward: int = int(m.get("reward", 60))
		var claimed: bool = bool(m.get("claimed", false))
		var completed: bool = prog >= target_val
		var tmpl: Dictionary = DailyMissionDatabase.get_template_by_id(mid)
		var accent: Color = tmpl.get("accent", COL_CYAN) as Color
		var icon_name: String = str(tmpl.get("icon", "star"))

		var card_key: String = "card_dim"
		var bar_fill: String = "bar_fill_cyan"
		if claimed:
			card_key = "card_dim"
			bar_fill = "bar_fill_green"
		elif completed:
			card_key = "card_gold"
			bar_fill = "bar_fill_gold"
		elif accent == COL_MAGENTA:
			card_key = "card_pink"
			bar_fill = "bar_fill_pink"
		elif accent == COL_GOLD:
			card_key = "card_gold"
			bar_fill = "bar_fill_gold"
		else:
			card_key = "card_cyan"
			bar_fill = "bar_fill_cyan"

		var card: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
		var glow_col: Color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.28) if (completed and not claimed) else Color(0, 0, 0, 0)
		card.configure_pixel(card_key, 24, 18, glow_col, 16 if (completed and not claimed) else 0)
		_missions_list_box.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		var top_r: HBoxContainer = HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		top_r.add_theme_constant_override("separation", 12)
		cv.add_child(top_r)

		top_r.add_child(UIIcons.make_icon_rect(icon_name, 30, Color.WHITE if not claimed else Color(0.65, 0.72, 0.85, 0.75)))

		var t_lbl: Label = Label.new()
		t_lbl.text = title_txt
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.apply_display_font(t_lbl, 21, UIStyle.COL_TEXT_DIM if claimed else UIStyle.COL_TEXT_BRIGHT, false)
		top_r.add_child(t_lbl)

		var p_lbl: Label = Label.new()
		if claimed:
			p_lbl.text = Localization.t("missions_claimed")
			UIStyle.apply_label_font(p_lbl, 18, Color("#4DFF9E"), true)
		elif completed:
			p_lbl.text = Localization.t("missions_ready")
			UIStyle.apply_label_font(p_lbl, 18, COL_GOLD, true)
		else:
			p_lbl.text = "%d / %d" % [prog, target_val]
			UIStyle.apply_display_font(p_lbl, 19, accent, false)
		top_r.add_child(p_lbl)

		var bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
		bar.setup_bar(accent.darkened(0.2), accent, 18.0, false, false, bar_fill)
		bar.value = clampf((float(prog) / float(target_val)) * 100.0, 0.0, 100.0)
		bar.snap_trail_to_value()
		cv.add_child(bar)

		var action_row: HBoxContainer = HBoxContainer.new()
		action_row.alignment = BoxContainer.ALIGNMENT_END
		action_row.add_theme_constant_override("separation", 12)
		cv.add_child(action_row)

		if claimed:
			var done_tag: Label = Label.new()
			done_tag.text = Localization.t("missions_reward_collected")
			UIStyle.apply_body_font(done_tag, 18, UIStyle.COL_TEXT_DIM, true)
			action_row.add_child(done_tag)
		elif completed:
			var claim_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
			claim_btn.text = Localization.tf("missions_claim_btn", [reward])
			claim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			claim_btn.custom_minimum_size = Vector2(0.0, 82.0)
			claim_btn.setup_style(Color("#4DFF9E"), true, 23, 14, 16, 12, 14.0, 0.34, "crystal", 26, "btn_green")
			_attach_button_juice(claim_btn)
			claim_btn.pressed.connect(func() -> void:
				var gained: int = SaveManager.claim_mission(mid, false)
				if gained > 0:
					AudioManager.play_upgrade_buy()
			)
			action_row.add_child(claim_btn)

			var dbl_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
			dbl_btn.text = Localization.tf("missions_claim_2x_free", [reward * 2]) if SaveManager.ads_removed else Localization.t("missions_claim_2x_ad")
			dbl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dbl_btn.custom_minimum_size = Vector2(0.0, 82.0)
			dbl_btn.setup_style(COL_GOLD, true, 23, 14, 16, 12, 16.0, 0.42, "star", 26, "btn_gold")
			_attach_button_juice(dbl_btn)
			dbl_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				AdManager.show_rewarded("daily_mission_2x", func() -> void:
					var gained: int = SaveManager.claim_mission(mid, true)
					if gained > 0:
						AudioManager.play_wave_clear()
				)
			)
			action_row.add_child(dbl_btn)
		else:
			var rew_lbl: Label = Label.new()
			rew_lbl.text = Localization.t("missions_reward_label")
			UIStyle.apply_body_font(rew_lbl, 18, UIStyle.COL_TEXT_DIM, true)
			action_row.add_child(rew_lbl)
			action_row.add_child(UIIcons.make_icon_rect("crystal", 22, COL_GOLD))
			var val_lbl: Label = Label.new()
			val_lbl.text = "+%d" % reward
			UIStyle.apply_display_font(val_lbl, 20, COL_GOLD, false)
			action_row.add_child(val_lbl)

	# Update Daily Streak Bonus Button
	var bonus_val: int = SaveManager.get_daily_streak_bonus_reward()
	if SaveManager.daily_streak_bonus_claimed:
		_missions_streak_btn.text = Localization.t("missions_streak_claimed")
		_missions_streak_btn.disabled = true
		_missions_streak_btn.setup_style(COL_GOLD, false, 23, 16, 18, 12, 10.0, 0.20, "check", 26)
		_missions_streak_btn.set_disabled_accent(COL_GOLD, COL_GOLD, "panel_topbar_gold")
	elif SaveManager.can_claim_daily_streak_bonus():
		_missions_streak_btn.text = Localization.tf("missions_streak_claim", [bonus_val])
		_missions_streak_btn.disabled = false
		_missions_streak_btn.setup_style(COL_GOLD, true, 25, 16, 18, 12, 20.0, 0.48, "chest", 28, "btn_gold")
	else:
		_missions_streak_btn.text = Localization.tf("missions_streak_locked", [bonus_val])
		_missions_streak_btn.disabled = true
		_missions_streak_btn.setup_style(COL_GOLD, false, 21, 16, 18, 12, 0.0, 0.0, "chest", 26, "btn_gray")


func _on_claim_daily_streak_pressed() -> void:
	var reward: int = SaveManager.claim_daily_streak_bonus()
	if reward > 0:
		AudioManager.play_evolution()


func _build_weekly_mutator_card() -> void:
	var mut: Dictionary = SaveManager.get_current_weekly_mutator()
	var mid: String = str(mut["id"])
	var accent: Color = mut["accent"] as Color
	var target_w: int = int(mut["target_wave"])
	var reward: int = int(mut["reward"])
	var best_w: int = SaveManager.weekly_best_wave
	var attempts: int = SaveManager.weekly_attempts_left
	var max_attempts: int = WeeklyMutatorDatabase.DEFAULT_WEEKLY_ATTEMPTS
	var can_claim: bool = SaveManager.can_claim_weekly_reward()
	var claimed: bool = SaveManager.weekly_reward_claimed

	var card: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	var card_key: String = "card_gold" if can_claim else ("card_purple" if accent == COL_PURPLE else ("card_pink" if accent == COL_MAGENTA else "card_cyan"))
	card.configure_pixel(card_key, 24, 18, Color(accent.r, accent.g, accent.b, 0.28), 16)
	_missions_weekly_box.add_child(card)

	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.alignment = BoxContainer.ALIGNMENT_CENTER
	top_r.add_theme_constant_override("separation", 10)
	cv.add_child(top_r)

	top_r.add_child(UIIcons.make_icon_rect("bolt", 26, accent))

	var badge_lbl: Label = Label.new()
	badge_lbl.text = "%s  •  %s" % [Localization.t("weekly_badge"), WeeklyMutatorDatabase.get_mutator_title(mid)]
	badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_display_font(badge_lbl, 20, COL_GOLD if can_claim else accent.lightened(0.15), true)
	top_r.add_child(badge_lbl)

	var rew_lbl: Label = Label.new()
	rew_lbl.text = "+%d" % reward
	UIStyle.apply_display_font(rew_lbl, 20, COL_GOLD, false)
	top_r.add_child(rew_lbl)
	top_r.add_child(UIIcons.make_icon_rect("crystal", 22, COL_GOLD))

	var desc_lbl: Label = Label.new()
	desc_lbl.text = "%s  |  %s" % [WeeklyMutatorDatabase.get_mutator_desc(mid), Localization.tf("weekly_goal_fmt", [target_w, best_w])]
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.apply_body_font(desc_lbl, 17, UIStyle.COL_TEXT_SUB, true)
	cv.add_child(desc_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	cv.add_child(btn_row)

	if can_claim:
		var claim_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		claim_btn.text = Localization.tf("weekly_claim_fmt", [reward])
		claim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		claim_btn.custom_minimum_size = Vector2(0.0, 82.0)
		claim_btn.setup_style(COL_GOLD, true, 23, 14, 16, 12, 18.0, 0.46, "chest", 26, "btn_gold")
		_attach_button_juice(claim_btn)
		claim_btn.pressed.connect(func() -> void:
			var gained: int = SaveManager.claim_weekly_reward()
			if gained > 0:
				AudioManager.play_evolution()
		)
		btn_row.add_child(claim_btn)
	elif claimed:
		var done_lbl: Label = Label.new()
		done_lbl.text = Localization.t("weekly_claimed")
		done_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.apply_label_font(done_lbl, 19, Color("#4DFF9E"), true)
		btn_row.add_child(done_lbl)

	if attempts > 0:
		var play_w_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		play_w_btn.text = Localization.tf("weekly_play_fmt", [attempts, max_attempts])
		play_w_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_w_btn.custom_minimum_size = Vector2(0.0, 82.0)
		play_w_btn.setup_style(COL_CYAN, true, 23, 14, 16, 12, 14.0, 0.36, "play", 24, "btn_cyan")
		_attach_button_juice(play_w_btn)
		play_w_btn.pressed.connect(func() -> void:
			if SaveManager.consume_weekly_attempt():
				_start_new_run(true)
		)
		btn_row.add_child(play_w_btn)
	else:
		var retry_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		retry_btn.text = Localization.t("weekly_retry_free") if SaveManager.ads_removed else Localization.t("weekly_retry_ad")
		retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		retry_btn.custom_minimum_size = Vector2(0.0, 82.0)
		retry_btn.setup_style(COL_GOLD, true, 23, 14, 16, 12, 14.0, 0.36, "restart", 24, "btn_gold")
		_attach_button_juice(retry_btn)
		retry_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			AdManager.show_rewarded("weekly_attempt", func() -> void:
				SaveManager.grant_extra_weekly_attempt()
				AudioManager.play_upgrade_buy()
			)
		)
		btn_row.add_child(retry_btn)


func _build_skins_overlay() -> void:
	_skins_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_skins_overlay)

	var scroll_margin: MarginContainer = _create_modal_safe_margin()
	_skins_overlay.add_child(scroll_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_margin.add_child(scroll)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(920.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.configure_pixel("panel_popup_cyan", 40, 36, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.30), 26)
	center.add_child(panel)

	var dismiss_outside: Callable = func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not panel.get_global_rect().has_point(mb.global_position):
				AudioManager.play_ui_click()
				_hide_overlay(_skins_overlay)
	scroll.gui_input.connect(dismiss_outside)
	_skins_overlay.gui_input.connect(dismiss_outside)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 14)
	vb.add_child(hdr_row)

	hdr_row.add_child(UIIcons.make_icon_rect("core", 36, COL_CYAN))

	var title: Label = Label.new()
	title.text = Localization.t("skins_title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.apply_display_font(title, 34, COL_CYAN, true)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.90, 1.0, 0.36))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 16)
	_skins_title_label = title
	hdr_row.add_child(title)

	var wallet_pill: PanelContainer = PanelContainer.new()
	wallet_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wallet_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 14, 8))
	hdr_row.add_child(wallet_pill)

	var wallet_h: HBoxContainer = HBoxContainer.new()
	wallet_h.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_h.add_theme_constant_override("separation", 8)
	wallet_pill.add_child(wallet_h)
	wallet_h.add_child(UIIcons.make_icon_rect("crystal", 24, COL_GOLD))

	_skins_wallet_label = Label.new()
	_skins_wallet_label.text = "0"
	UIStyle.apply_display_font(_skins_wallet_label, 22, COL_GOLD, false)
	wallet_h.add_child(_skins_wallet_label)

	var sub: Label = Label.new()
	sub.text = Localization.t("skins_subtitle")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(sub, 18, UIStyle.COL_TEXT_SUB, true)
	_skins_sub_label = sub
	vb.add_child(sub)

	# Interactive 5-Stage Evolution Preview Bar (LV 1 .. LV 5)
	var tier_row: HBoxContainer = HBoxContainer.new()
	tier_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tier_row.add_theme_constant_override("separation", 10)
	vb.add_child(tier_row)

	_skins_tier_buttons.clear()
	for lv_idx: int in range(1, CoreSkinDatabase.MAX_SHIP_TIER + 1):
		var t_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		t_btn.text = Localization.tf("lv_single", [lv_idx])
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.custom_minimum_size = Vector2(0.0, 76.0)
		t_btn.setup_style(COL_CYAN, false, 23, 14, 10, 8, 12.0, 0.28, "", 0, "panel_topbar")
		_attach_button_juice(t_btn)
		t_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_skins_preview_tier = lv_idx
			_rebuild_skins_content()
		)
		_skins_tier_buttons.append(t_btn)
		tier_row.add_child(t_btn)

	var rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	rule.setup(COL_CYAN, true)
	vb.add_child(rule)

	_skins_grid = GridContainer.new()
	_skins_grid.columns = 2
	_skins_grid.add_theme_constant_override("h_separation", 16)
	_skins_grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(_skins_grid)

	_skins_featured_box = VBoxContainer.new()
	_skins_featured_box.add_theme_constant_override("separation", 12)
	vb.add_child(_skins_featured_box)

	var close_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	close_btn.text = Localization.t("btn_close")
	close_btn.custom_minimum_size = Vector2(0.0, 90.0)
	close_btn.setup_style(COL_CYAN, false, 26, 18, 22, 14, 14.0, 0.24, "", 0, "panel_topbar")
	_attach_button_juice(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_hide_overlay(_skins_overlay)
	)
	_skins_close_btn = close_btn
	vb.add_child(close_btn)


func _open_skins_overlay() -> void:
	AudioManager.play_ui_click()
	_skins_preview_tier = SaveManager.get_meta_ship_tier()
	_rebuild_skins_content()
	_show_overlay(_skins_overlay)


func _rebuild_skins_content() -> void:
	if _skins_grid == null or _skins_featured_box == null:
		return
	for child: Node in _skins_grid.get_children():
		child.queue_free()
	for child: Node in _skins_featured_box.get_children():
		child.queue_free()

	_skins_wallet_label.text = "%d" % SaveManager.crystals

	for idx_t: int in range(_skins_tier_buttons.size()):
		var lv_num: int = idx_t + 1
		var tb: UIStyle.GlowButton = _skins_tier_buttons[idx_t]
		var is_sel: bool = lv_num == _skins_preview_tier
		if is_sel:
			tb.setup_style(COL_CYAN, true, 23, 14, 10, 8, 14.0, 0.42, "", 0, "btn_cyan")
		else:
			tb.setup_style(COL_CYAN, false, 23, 14, 10, 8, 8.0, 0.16, "", 0, "panel_topbar")

	for idx: int in range(CoreSkinDatabase.SKIN_ORDER.size()):
		var sid: String = CoreSkinDatabase.SKIN_ORDER[idx]
		var is_featured: bool = idx == CoreSkinDatabase.SKIN_ORDER.size() - 1
		var card: Control = _make_skin_card(sid, is_featured)
		if is_featured:
			_skins_featured_box.add_child(card)
		else:
			_skins_grid.add_child(card)


func _make_skin_card(skin_id: String, is_featured: bool) -> Control:
	var skin: Dictionary = CoreSkinDatabase.get_skin(skin_id)
	var title_txt: String = str(skin["title"])
	var weapon_name: String = str(skin["weapon_name"])
	var passive_name: String = str(skin["passive_name"])
	var cost: int = int(skin["cost"])
	var accent: Color = skin["accent"] as Color
	var card_key: String = str(skin["card_key"])
	var slot_key: String = str(skin["slot_key"])

	var unlocked: bool = SaveManager.is_skin_unlocked(skin_id)
	var equipped: bool = SaveManager.equipped_skin == skin_id
	var affordable: bool = SaveManager.can_afford_skin(skin_id)
	var lit: bool = unlocked or affordable

	var tile: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame_key: String = card_key if lit else "card_dim"
	var glow_alpha: float = 0.34 if equipped else (0.20 if lit else 0.0)
	tile.configure_pixel(frame_key, 20, 16, Color(accent.r, accent.g, accent.b, glow_alpha), 20 if equipped else (14 if glow_alpha > 0.0 else 0))

	var preview_slot: PanelContainer = PanelContainer.new()
	preview_slot.custom_minimum_size = Vector2(126.0, 112.0)
	preview_slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_slot.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(slot_key if lit else "slot_dim", 5, 5))

	var preview: CoreSkinDatabase.SkinPreview = CoreSkinDatabase.SkinPreview.new()
	preview.custom_minimum_size = Vector2(114.0, 100.0)
	preview.setup(skin_id, _skins_preview_tier)
	preview_slot.add_child(preview)

	var name_lbl: Label = Label.new()
	name_lbl.text = title_txt
	UIStyle.apply_display_font(name_lbl, 20 if not is_featured else 23, accent if equipped else (UIStyle.COL_TEXT_BRIGHT if lit else UIStyle.COL_TEXT_DIM), equipped)

	var weap_lbl: Label = Label.new()
	weap_lbl.text = Localization.tf("skins_weapon_fmt", [weapon_name])
	UIStyle.apply_label_font(weap_lbl, 14 if not is_featured else 16, accent.lightened(0.18) if lit else UIStyle.COL_TEXT_DIM, true)

	var pas_lbl: Label = Label.new()
	pas_lbl.text = Localization.tf("skins_core_fmt", [passive_name])
	UIStyle.apply_body_font(pas_lbl, 15 if not is_featured else 17, UIStyle.COL_TEXT_SUB if lit else UIStyle.COL_TEXT_DIM, true)

	# Class Mastery Milestone Progress / Claim Control
	var mastery_ctrl: Control = null
	if SaveManager.is_skin_mastered(skin_id):
		var m_done: Label = Label.new()
		m_done.text = Localization.t("mastery_maxed")
		UIStyle.apply_label_font(m_done, 13 if not is_featured else 15, COL_GOLD, true)
		mastery_ctrl = m_done
	elif SaveManager.can_claim_skin_mastery(skin_id):
		var m_info: Dictionary = SaveManager.get_next_skin_mastery_info(skin_id)
		var m_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
		m_btn.text = Localization.tf("mastery_claim_fmt", [int(m_info["reward"])])
		m_btn.custom_minimum_size = Vector2(0.0, 68.0)
		m_btn.setup_style(COL_GOLD, true, 18, 12, 12, 8, 12.0, 0.38, "star", 20, "btn_gold")
		_attach_button_juice(m_btn)
		m_btn.pressed.connect(func() -> void:
			var gained: int = SaveManager.claim_skin_mastery(skin_id)
			if gained > 0:
				AudioManager.play_evolution()
		)
		mastery_ctrl = m_btn
	else:
		var m_info: Dictionary = SaveManager.get_next_skin_mastery_info(skin_id)
		var romans: Array[String] = ["I", "II", "III"]
		var r_idx: int = clampi(int(m_info["tier"]) - 1, 0, romans.size() - 1)
		var m_prog: Label = Label.new()
		m_prog.text = Localization.tf("mastery_progress_fmt", [romans[r_idx], SaveManager.get_skin_mastery_kills(skin_id), int(m_info["kills"])])
		UIStyle.apply_body_font(m_prog, 13 if not is_featured else 15, COL_GOLD.darkened(0.12) if unlocked else UIStyle.COL_TEXT_DIM, true)
		mastery_ctrl = m_prog

	var btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	btn.custom_minimum_size = Vector2(240.0 if is_featured else 0.0, 80.0)
	if equipped:
		btn.text = Localization.t("skins_equipped")
		btn.disabled = true
		btn.setup_style(COL_GOLD, false, 23, 14, 16, 12, 12.0, 0.24, "check", 24)
		btn.set_disabled_accent(COL_GOLD, COL_GOLD, "panel_topbar_gold")
	elif unlocked:
		btn.text = Localization.t("skins_equip")
		btn.disabled = false
		btn.setup_style(accent, true, 24, 14, 16, 12, 14.0, 0.36, "core", 26)
		_attach_button_juice(btn)
		btn.pressed.connect(func() -> void:
			if SaveManager.equip_skin(skin_id):
				AudioManager.play_card_select()
		)
	elif affordable:
		btn.text = Localization.tf("skins_unlock_fmt", [cost])
		btn.disabled = false
		btn.setup_style(COL_GOLD, true, 24, 14, 16, 12, 16.0, 0.42, "crystal", 26, "btn_gold")
		_attach_button_juice(btn)
		btn.pressed.connect(func() -> void:
			if SaveManager.unlock_skin(skin_id):
				AudioManager.play_upgrade_buy()
		)
	else:
		btn.text = "%d" % cost
		btn.disabled = true
		btn.setup_style(accent, false, 24, 14, 14, 12, 0.0, 0.0, "crystal", 26, "btn_gray")

	if is_featured:
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		tile.add_child(row)
		row.add_child(preview_slot)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		info_v.add_theme_constant_override("separation", 4)
		row.add_child(info_v)
		info_v.add_child(name_lbl)
		info_v.add_child(weap_lbl)
		info_v.add_child(pas_lbl)
		if mastery_ctrl != null:
			info_v.add_child(mastery_ctrl)

		row.add_child(btn)
	else:
		var tv: VBoxContainer = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 10)
		tile.add_child(tv)

		var hdr: HBoxContainer = HBoxContainer.new()
		hdr.alignment = BoxContainer.ALIGNMENT_CENTER
		hdr.add_theme_constant_override("separation", 12)
		tv.add_child(hdr)
		hdr.add_child(preview_slot)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		info_v.add_theme_constant_override("separation", 3)
		hdr.add_child(info_v)
		info_v.add_child(name_lbl)
		info_v.add_child(weap_lbl)
		info_v.add_child(pas_lbl)
		if mastery_ctrl != null:
			info_v.add_child(mastery_ctrl)

		tv.add_child(btn)

	return tile


func _build_supply_pod_overlay() -> void:
	_supply_pod_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_supply_pod_overlay)

	var scroll_margin: MarginContainer = _create_modal_safe_margin()
	_supply_pod_overlay.add_child(scroll_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_margin.add_child(scroll)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(920.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.configure_pixel("panel_popup_gold", 40, 34, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.34), 26)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 14)
	vb.add_child(top_bar)

	var badge_pill: PanelContainer = PanelContainer.new()
	badge_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_pink", 20, 8))
	top_bar.add_child(badge_pill)

	_pod_badge_label = Label.new()
	_pod_badge_label.text = Localization.t("pod_badge")
	UIStyle.apply_display_font(_pod_badge_label, 19, COL_GOLD, false)
	badge_pill.add_child(_pod_badge_label)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var wallet_pill: PanelContainer = PanelContainer.new()
	wallet_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wallet_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 16, 8))
	top_bar.add_child(wallet_pill)

	var wallet_h: HBoxContainer = HBoxContainer.new()
	wallet_h.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_h.add_theme_constant_override("separation", 8)
	wallet_pill.add_child(wallet_h)
	wallet_h.add_child(UIIcons.make_icon_rect("crystal", 24, COL_GOLD))

	_pod_wallet_label = Label.new()
	_pod_wallet_label.text = "0"
	UIStyle.apply_display_font(_pod_wallet_label, 22, COL_GOLD, false)
	wallet_h.add_child(_pod_wallet_label)

	_pod_title_label = Label.new()
	_pod_title_label.text = Localization.t("pod_title")
	_pod_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_pod_title_label, 42, COL_GOLD, true)
	_pod_title_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.82, 0.35, 0.36))
	_pod_title_label.add_theme_constant_override("shadow_offset_x", 0)
	_pod_title_label.add_theme_constant_override("shadow_offset_y", 0)
	_pod_title_label.add_theme_constant_override("shadow_outline_size", 18)
	vb.add_child(_pod_title_label)

	_pod_sub_label = Label.new()
	_pod_sub_label.text = Localization.t("pod_subtitle")
	_pod_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pod_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.apply_body_font(_pod_sub_label, 20, UIStyle.COL_TEXT_SUB, true)
	vb.add_child(_pod_sub_label)

	var rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	rule.setup(COL_GOLD, true)
	vb.add_child(rule)

	_pod_cards_box = VBoxContainer.new()
	_pod_cards_box.add_theme_constant_override("separation", 14)
	vb.add_child(_pod_cards_box)

	var skip_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	skip_btn.text = Localization.t("pod_skip")
	skip_btn.custom_minimum_size = Vector2(0.0, 88.0)
	skip_btn.setup_style(COL_CYAN, false, 25, 16, 22, 12, 12.0, 0.22, "", 0, "panel_topbar")
	_attach_button_juice(skip_btn)
	skip_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_supply_pod_to_upgrades()
	)
	_pod_skip_btn = skip_btn
	vb.add_child(_pod_skip_btn)


func _build_upgrade_overlay() -> void:
	_upgrade_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_upgrade_overlay)

	var scroll_margin: MarginContainer = _create_modal_safe_margin()
	_upgrade_overlay.add_child(scroll_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_margin.add_child(scroll)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "Content"
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 24)
	center.add_child(content)

	var hdr_v: VBoxContainer = VBoxContainer.new()
	hdr_v.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_v.add_theme_constant_override("separation", 8)
	content.add_child(hdr_v)

	var badge_center: CenterContainer = CenterContainer.new()
	hdr_v.add_child(badge_center)

	var badge_pill: PanelContainer = PanelContainer.new()
	badge_pill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge_pill.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar_gold", 26, 12))
	badge_center.add_child(badge_pill)

	var badge: Label = Label.new()
	badge.text = Localization.t("upg_badge")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(badge, 20, COL_GOLD, false)
	_upg_badge_label = badge
	badge_pill.add_child(badge)

	var title: Label = Label.new()
	title.text = Localization.t("upg_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(title, 48, UIStyle.COL_TEXT_BRIGHT, true)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.86, 1.0, 0.30))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	_upg_title_label = title
	hdr_v.add_child(title)

	var div_center: CenterContainer = CenterContainer.new()
	hdr_v.add_child(div_center)
	var upg_div: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	upg_div.custom_minimum_size = Vector2(420.0, 12.0)
	upg_div.setup(COL_CYAN, true)
	div_center.add_child(upg_div)

	_upgrade_cards_box = VBoxContainer.new()
	_upgrade_cards_box.add_theme_constant_override("separation", 18)
	content.add_child(_upgrade_cards_box)

	var reroll_center: CenterContainer = CenterContainer.new()
	content.add_child(reroll_center)

	var reroll_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	reroll_btn.text = "REROLL (AD)"
	reroll_btn.custom_minimum_size = Vector2(480.0, 94.0)
	reroll_btn.setup_style(COL_GOLD, false, 28, 20, 26, 14, 16.0, 0.32, "reroll", 30)
	_attach_button_juice(reroll_btn)
	reroll_btn.pressed.connect(_on_reroll_pressed)
	_reroll_button = reroll_btn
	reroll_center.add_child(_reroll_button)


func _build_pause_overlay() -> void:
	_pause_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_pause_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(780.0, 0.0)
	panel.configure_pixel("panel_popup_cyan", 48, 46, Color(0.0, 0.94, 1.0, 0.28), 26)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	# Pause Header with Pixel Pause Emblem
	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 14)
	vb.add_child(hdr_row)

	hdr_row.add_child(UIIcons.make_icon_rect("pause", 44, Color.WHITE))

	var title: Label = Label.new()
	title.text = Localization.t("pause_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(title, 48, COL_CYAN, true)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.88, 1.0, 0.36))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	_pause_title_label = title
	hdr_row.add_child(title)

	var hdr_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	hdr_rule.setup(COL_CYAN, true)
	vb.add_child(hdr_rule)

	var top_gap: Control = Control.new()
	top_gap.custom_minimum_size = Vector2(0.0, 6.0)
	vb.add_child(top_gap)

	# Dominant Primary CTA: RESUME (Row 1 large cyan pixel button!)
	var resume_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	resume_btn.text = Localization.t("pause_resume")
	resume_btn.custom_minimum_size = Vector2(0.0, 112.0)
	resume_btn.setup_style(COL_CYAN, true, 36, 22, 28, 16, 22.0, 0.50, "play", 34, "btn_cyan")
	resume_btn.add_theme_constant_override("h_separation", 14)
	_attach_button_juice(resume_btn)
	resume_btn.pressed.connect(_close_pause_menu)
	_pause_resume_btn = resume_btn
	vb.add_child(resume_btn)

	# Secondary Controls: SOUND & RESTART
	var sound_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	sound_btn.text = Localization.t("pause_sound_on")
	sound_btn.custom_minimum_size = Vector2(0.0, 94.0)
	sound_btn.setup_style(COL_GOLD, false, 28, 18, 24, 14, 14.0, 0.24, "sound_on", 32, "panel_topbar_gold")
	_attach_button_juice(sound_btn)
	sound_btn.pressed.connect(func() -> void:
		SaveManager.set_sound_enabled(not SaveManager.sound_enabled)
		AudioManager.play_ui_click()
	)
	_pause_sound_btn = sound_btn
	vb.add_child(_pause_sound_btn)

	var restart_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	restart_btn.text = Localization.t("pause_restart")
	restart_btn.custom_minimum_size = Vector2(0.0, 94.0)
	restart_btn.setup_style(COL_PURPLE, false, 28, 18, 24, 14, 14.0, 0.24, "restart", 30, "btn_dark_purple")
	_attach_button_juice(restart_btn)
	restart_btn.pressed.connect(func() -> void:
		_on_restart_or_replay_pressed(false)
	)
	_pause_restart_btn = restart_btn
	vb.add_child(restart_btn)

	# Cautionary Separation Before Destructive Action
	var danger_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	danger_rule.setup(Color(1.0, 0.30, 0.48, 0.55), false)
	vb.add_child(danger_rule)

	# Destructive Exit Action: MAIN MENU (Distinct Cautionary Crimson-Pink Pixel Frame)
	var menu_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	menu_btn.text = Localization.t("pause_main_menu")
	menu_btn.custom_minimum_size = Vector2(0.0, 88.0)
	menu_btn.setup_style(UIStyle.COL_DANGER_SOFT, false, 26, 18, 24, 14, 12.0, 0.22, "home", 28, "panel_topbar_pink")
	menu_btn.set_custom_colors(Color("#FFA6BC"), UIStyle.COL_DANGER_SOFT)
	_attach_button_juice(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_show_main_menu()
	)
	_pause_menu_btn = menu_btn
	vb.add_child(menu_btn)


func _build_revive_overlay() -> void:
	_revive_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_revive_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_revive_overlay.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	panel.configure_pixel("panel_popup_pink", 48, 46, Color(COL_MAGENTA.r, COL_MAGENTA.g, COL_MAGENTA.b, 0.34), 28)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = Localization.t("revive_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(title, 44, COL_MAGENTA.lightened(0.14), true)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.18, 0.50, 0.45))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	_revive_title_label = title
	vb.add_child(title)

	var sub: Label = Label.new()
	sub.text = Localization.t("revive_subtitle")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_body_font(sub, 25, UIStyle.COL_TEXT_SUB, true)
	_revive_sub_label = sub
	vb.add_child(sub)

	_revive_countdown_label = Label.new()
	_revive_countdown_label.text = "5"
	_revive_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_revive_countdown_label, 88, COL_GOLD, true)
	_revive_countdown_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.82, 0.35, 0.42))
	_revive_countdown_label.add_theme_constant_override("shadow_offset_x", 0)
	_revive_countdown_label.add_theme_constant_override("shadow_offset_y", 0)
	_revive_countdown_label.add_theme_constant_override("shadow_outline_size", 22)
	vb.add_child(_revive_countdown_label)

	var rev_bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	rev_bar.setup_bar(Color("#FF9F1C"), COL_GOLD, 22.0, false, false, "bar_fill_gold")
	rev_bar.value = 100.0
	_revive_countdown_bar = rev_bar
	vb.add_child(_revive_countdown_bar)

	var rev_gap: Control = Control.new()
	rev_gap.custom_minimum_size = Vector2(0.0, 8.0)
	vb.add_child(rev_gap)

	var rev_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	rev_btn.text = Localization.t("revive_btn_ad")
	rev_btn.custom_minimum_size = Vector2(0.0, 112.0)
	rev_btn.setup_style(COL_CYAN, true, 34, 22, 28, 16, 22.0, 0.50, "heart_pulse", 36, "btn_cyan")
	_attach_button_juice(rev_btn)
	rev_btn.pressed.connect(_on_revive_pressed)
	_revive_btn = rev_btn
	vb.add_child(_revive_btn)

	var skip_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	skip_btn.text = Localization.t("revive_skip")
	skip_btn.custom_minimum_size = Vector2(0.0, 88.0)
	skip_btn.setup_style(Color("#7C8FAD"), false, 26, 18, 24, 14, 8.0, 0.0, "", 24, "btn_gray")
	skip_btn.set_custom_colors(UIStyle.COL_TEXT_BRIGHT)
	_attach_button_juice(skip_btn)
	skip_btn.pressed.connect(_on_revive_skip_pressed)
	_revive_skip_btn = skip_btn
	vb.add_child(skip_btn)


func _build_gameover_overlay() -> void:
	_gameover_overlay = _create_modal_backdrop()
	_ui_layer.add_child(_gameover_overlay)

	var scroll_margin: MarginContainer = _create_modal_safe_margin()
	_gameover_overlay.add_child(scroll_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_margin.add_child(scroll)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var panel: UIStyle.GlassPanel = UIStyle.GlassPanel.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(820.0, 0.0)
	panel.configure_pixel("panel_popup_cyan", 44, 40, Color(0.0, 0.94, 1.0, 0.28), 26)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = Localization.t("go_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(title, 54, COL_MAGENTA.lightened(0.14), true)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.18, 0.50, 0.42))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 20)
	_go_title_label = title
	vb.add_child(title)

	_go_best_badge = Label.new()
	_go_best_badge.text = Localization.t("go_new_best")
	_go_best_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_display_font(_go_best_badge, 24, COL_GOLD, false)
	_go_best_badge.add_theme_color_override("font_shadow_color", Color(1.0, 0.82, 0.32, 0.40))
	_go_best_badge.add_theme_constant_override("shadow_offset_x", 0)
	_go_best_badge.add_theme_constant_override("shadow_offset_y", 0)
	_go_best_badge.add_theme_constant_override("shadow_outline_size", 14)
	_go_best_badge.visible = false
	vb.add_child(_go_best_badge)

	var go_rule: UIStyle.AccentDivider = UIStyle.AccentDivider.new()
	go_rule.setup(COL_CYAN, true)
	vb.add_child(go_rule)

	var stats_panel: PanelContainer = PanelContainer.new()
	stats_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stats_panel.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar", 28, 22))
	vb.add_child(stats_panel)

	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 24)
	stats_grid.add_theme_constant_override("v_separation", 16)
	stats_panel.add_child(stats_grid)

	_go_wave_value = _add_stat_row(stats_grid, Localization.t("go_stat_reached"), Localization.tf("hud_wave_fmt", [1]), COL_CYAN, "wave", "reached")
	_go_score_value = _add_stat_row(stats_grid, Localization.t("go_stat_score"), "0", UIStyle.COL_TEXT_BRIGHT, "score", "score")
	_go_kills_value = _add_stat_row(stats_grid, Localization.t("go_stat_destroyed"), "0", UIStyle.COL_TEXT_BRIGHT, "skull", "destroyed")
	_go_crystals_value = _add_stat_row(stats_grid, Localization.t("go_stat_crystals"), "+0", COL_GOLD, "crystal", "crystals")

	# Compact Run Build Recap Strip (icons of upgrades & evolutions collected this run)
	_go_build_panel = PanelContainer.new()
	_go_build_panel.visible = false
	_go_build_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_go_build_panel.add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox("panel_topbar", 22, 14))
	vb.add_child(_go_build_panel)

	var build_v: VBoxContainer = VBoxContainer.new()
	build_v.add_theme_constant_override("separation", 10)
	_go_build_panel.add_child(build_v)

	_go_build_title = Label.new()
	_go_build_title.text = Localization.t("go_run_build")
	_go_build_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.apply_label_font(_go_build_title, 18, COL_CYAN, true)
	build_v.add_child(_go_build_title)

	_go_build_flow = HFlowContainer.new()
	_go_build_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_go_build_flow.add_theme_constant_override("h_separation", 8)
	_go_build_flow.add_theme_constant_override("v_separation", 8)
	build_v.add_child(_go_build_flow)

	var cache_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	cache_btn.text = Localization.t("go_cache_ad")
	cache_btn.custom_minimum_size = Vector2(0.0, 96.0)
	cache_btn.visible = false
	cache_btn.setup_style(COL_PURPLE, true, 26, 22, 24, 14, 18.0, 0.42, "chest", 30, "btn_purple")
	_attach_button_juice(cache_btn)
	cache_btn.pressed.connect(_on_open_bonus_cache_pressed)
	_go_cache_btn = cache_btn
	vb.add_child(_go_cache_btn)

	var dbl_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	dbl_btn.text = Localization.t("go_double_ad")
	dbl_btn.custom_minimum_size = Vector2(0.0, 100.0)
	dbl_btn.setup_style(COL_GOLD, true, 28, 22, 26, 14, 20.0, 0.46, "crystal", 32, "btn_gold")
	_attach_button_juice(dbl_btn)
	dbl_btn.pressed.connect(_on_double_crystals_pressed)
	_go_double_btn = dbl_btn
	vb.add_child(_go_double_btn)

	var play_again_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	play_again_btn.text = Localization.t("go_play_again")
	play_again_btn.custom_minimum_size = Vector2(0.0, 112.0)
	play_again_btn.setup_style(COL_CYAN, true, 34, 22, 28, 16, 22.0, 0.48, "restart", 32, "btn_cyan")
	_attach_button_juice(play_again_btn)
	play_again_btn.pressed.connect(func() -> void:
		_on_restart_or_replay_pressed(true)
	)
	_go_play_again_btn = play_again_btn
	vb.add_child(play_again_btn)

	var menu_btn: UIStyle.GlowButton = UIStyle.GlowButton.new()
	menu_btn.text = Localization.t("go_main_menu")
	menu_btn.custom_minimum_size = Vector2(0.0, 90.0)
	menu_btn.setup_style(COL_CYAN, false, 26, 18, 24, 14, 12.0, 0.18, "home", 28, "panel_topbar")
	_attach_button_juice(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		_run_post_game_transition(_show_main_menu)
	)
	_go_menu_btn = menu_btn
	vb.add_child(menu_btn)


func _add_stat_row(grid: GridContainer, label_text: String, value_text: String, val_color: Color, icon_name: String = "", stat_key: String = "") -> Label:
	var left_box: HBoxContainer = HBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	left_box.add_theme_constant_override("separation", 12)
	grid.add_child(left_box)

	if not icon_name.is_empty():
		left_box.add_child(UIIcons.make_icon_rect(icon_name, 24, val_color if val_color != UIStyle.COL_TEXT_BRIGHT else UIStyle.COL_TEXT_SUB))

	var l: Label = Label.new()
	l.text = label_text
	UIStyle.apply_body_font(l, 24, UIStyle.COL_TEXT_SUB, true)
	if not stat_key.is_empty():
		_go_stat_labels[stat_key] = l
	left_box.add_child(l)

	var v: Label = Label.new()
	v.text = value_text
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.apply_display_font(v, 28, val_color, false)
	grid.add_child(v)
	return v


func _create_modal_backdrop() -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = Color(0.008, 0.012, 0.032, 0.88)
	rect.material = UIStyle.make_modal_blur_material()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	rect.visible = false
	return rect


func _create_modal_safe_margin() -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.name = "SafeMargin"
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 48)
	m.add_theme_constant_override("margin_bottom", 48)
	_modal_safe_margins.append(m)
	return m


func _make_progress_bar(fill_color: Color, height: float) -> ProgressBar:
	var bar: UIStyle.NeonBar = UIStyle.NeonBar.new()
	var col_left: Color = fill_color.darkened(0.18)
	var col_right: Color = fill_color.lightened(0.24)
	bar.setup_bar(col_left, col_right, height, false, false)
	return bar
