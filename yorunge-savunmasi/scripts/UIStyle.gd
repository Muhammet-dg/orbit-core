class_name UIStyle
extends RefCounted

# Pixel-art sci-fi UI styling, 9-slice sprite texture loader, typography, frosted blur,
# pixel progress bars (with delayed damage trail), and segmented level pips.
# Purely visual; zero gameplay dependencies.

const FONT_DISPLAY_PATH: String = "res://fonts/Orbitron.ttf"
const FONT_BODY_PATH: String = "res://fonts/Exo2.ttf"
const ASSET_DIR: String = "res://assets/ui/"

const COL_BG_DEEP: Color = Color("#020308")
const COL_EMERALD: Color = Color("#4DFF9E")
const COL_DANGER_SOFT: Color = Color("#FF4F7B")
const COL_TEXT_BRIGHT: Color = Color("#F5F9FF")
const COL_TEXT_SUB: Color = Color("#B8CAE8")
const COL_TEXT_DIM: Color = Color("#7E93BA")

const MODAL_BLUR_SHADER: String = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 5.0) = 3.5;
uniform float spread : hint_range(0.0, 6.0) = 3.2;
uniform vec4 tint_color : source_color = vec4(0.010, 0.015, 0.042, 0.74);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * spread;
	vec4 col = textureLod(screen_texture, SCREEN_UV, blur_lod) * 0.36;
	col += textureLod(screen_texture, SCREEN_UV + vec2(px.x, px.y), blur_lod) * 0.16;
	col += textureLod(screen_texture, SCREEN_UV + vec2(-px.x, px.y), blur_lod) * 0.16;
	col += textureLod(screen_texture, SCREEN_UV + vec2(px.x, -px.y), blur_lod) * 0.16;
	col += textureLod(screen_texture, SCREEN_UV + vec2(-px.x, -px.y), blur_lod) * 0.16;

	vec2 uv = UV - vec2(0.5);
	float vig = smoothstep(0.18, 0.88, length(uv * vec2(1.05, 0.92)));
	float dark_mix = clamp(tint_color.a + vig * 0.22, 0.0, 0.88);
	vec3 final_rgb = mix(col.rgb * 0.86, tint_color.rgb, dark_mix);
	COLOR = vec4(final_rgb, 1.0);
}
"""

# Exact 9-slice margins (left, top, right, bottom) matched to each sliced pixel PNG
const _SLICE_MARGINS: Dictionary = {
	"btn_cyan": [28, 28, 28, 28],
	"btn_gold": [22, 20, 22, 20],
	"btn_purple": [22, 20, 22, 20],
	"btn_dark_purple": [22, 20, 22, 20],
	"btn_pink": [22, 20, 22, 20],
	"btn_green": [22, 20, 22, 20],
	"btn_gray": [22, 20, 22, 20],
	"panel_popup_cyan": [48, 48, 48, 48],
	"panel_popup_pink": [48, 48, 48, 48],
	"panel_popup_gold": [48, 48, 48, 48],
	"panel_topbar": [24, 20, 24, 20],
	"panel_topbar_gold": [24, 20, 24, 20],
	"panel_topbar_pink": [24, 20, 24, 20],
	"card_cyan": [30, 30, 30, 30],
	"card_pink": [30, 30, 30, 30],
	"card_green": [30, 30, 30, 30],
	"card_gold": [30, 30, 30, 30],
	"card_purple": [30, 30, 30, 30],
	"card_dim": [30, 30, 30, 30],
	"slot_cyan": [14, 14, 14, 14],
	"slot_pink": [14, 14, 14, 14],
	"slot_green": [14, 14, 14, 14],
	"slot_gold": [14, 14, 14, 14],
	"slot_dim": [14, 14, 14, 14],
	"bar_frame": [16, 14, 16, 14],
	"bar_fill_green": [14, 12, 14, 12],
	"bar_fill_cyan": [14, 12, 14, 12],
	"bar_fill_gold": [14, 12, 14, 12],
	"bar_fill_pink": [14, 12, 14, 12],
}

static var _fonts_initialized: bool = false
static var _font_display_bold: Font
static var _font_display_extrabold: Font
static var _font_display_semibold: Font
static var _font_body_medium: Font
static var _font_body_semibold: Font
static var _modal_blur_shader: Shader
static var _tex_cache: Dictionary = {}


static func init_fonts() -> void:
	if _fonts_initialized:
		return
	_fonts_initialized = true

	var sys_fallback: SystemFont = SystemFont.new()
	sys_fallback.font_names = PackedStringArray(["Segoe UI Symbol", "Segoe UI", "Roboto", "Arial", "Sans-Serif"])

	var body_res: FontFile = _load_font_file(FONT_BODY_PATH)
	var disp_res: FontFile = _load_font_file(FONT_DISPLAY_PATH)

	if body_res != null:
		body_res.fallbacks = [sys_fallback]
	if disp_res != null:
		var fb: Array[Font] = []
		if body_res != null:
			fb.append(body_res)
		fb.append(sys_fallback)
		disp_res.fallbacks = fb

	var wght_tag: int = _get_wght_tag()

	_font_display_extrabold = _make_variation(disp_res, sys_fallback, wght_tag, 800.0, 2)
	_font_display_bold = _make_variation(disp_res, sys_fallback, wght_tag, 700.0, 1)
	_font_display_semibold = _make_variation(disp_res, sys_fallback, wght_tag, 600.0, 1)
	_font_body_semibold = _make_variation(body_res, sys_fallback, wght_tag, 600.0, 0)
	_font_body_medium = _make_variation(body_res, sys_fallback, wght_tag, 500.0, 0)


static func _load_font_file(path: String) -> FontFile:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is FontFile:
			return res as FontFile
	var ff: FontFile = FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		return ff
	return null


static func _get_wght_tag() -> int:
	var ts: TextServer = TextServerManager.get_primary_interface()
	if ts != null:
		return ts.name_to_tag("wght")
	return 2003265652


static func _make_variation(base: FontFile, fallback: Font, wght_tag: int, weight: float, glyph_spacing: int) -> Font:
	if base == null:
		return fallback
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {wght_tag: weight}
	if glyph_spacing != 0:
		fv.spacing_glyph = glyph_spacing
	return fv


static func font_display_extrabold() -> Font:
	init_fonts()
	return _font_display_extrabold


static func font_display_bold() -> Font:
	init_fonts()
	return _font_display_bold


static func font_display_semibold() -> Font:
	init_fonts()
	return _font_display_semibold


static func font_body_semibold() -> Font:
	init_fonts()
	return _font_body_semibold


static func font_body_medium() -> Font:
	init_fonts()
	return _font_body_medium


static func apply_display_font(ctrl: Control, size: int, color: Color, extra_bold: bool = false) -> void:
	ctrl.add_theme_font_override("font", font_display_extrabold() if extra_bold else font_display_bold())
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)


static func apply_label_font(ctrl: Control, size: int, color: Color, semibold: bool = true) -> void:
	ctrl.add_theme_font_override("font", font_display_semibold() if semibold else font_body_semibold())
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)


static func apply_body_font(ctrl: Control, size: int, color: Color, semibold: bool = false) -> void:
	ctrl.add_theme_font_override("font", font_body_semibold() if semibold else font_body_medium())
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)


static func get_pixel_tex(tex_key: String) -> Texture2D:
	if _tex_cache.has(tex_key):
		return _tex_cache[tex_key] as Texture2D
	var path: String = "%s%s.png" % [ASSET_DIR, tex_key]
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_tex_cache[tex_key] = tex
	return tex


static func make_pixel_stylebox(tex_key: String, pad_x: int, pad_y: int, mod_color: Color = Color.WHITE) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = get_pixel_tex(tex_key)
	var m: Array = _SLICE_MARGINS.get(tex_key, [20, 20, 20, 20]) as Array
	sb.texture_margin_left = float(m[0])
	sb.texture_margin_top = float(m[1])
	sb.texture_margin_right = float(m[2])
	sb.texture_margin_bottom = float(m[3])
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.modulate_color = mod_color
	return sb


static func make_modal_blur_material() -> ShaderMaterial:
	if _modal_blur_shader == null:
		_modal_blur_shader = Shader.new()
		_modal_blur_shader.code = MODAL_BLUR_SHADER
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _modal_blur_shader
	return mat


static func make_glow_stylebox(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int, glow_color: Color = Color(0, 0, 0, 0), glow_size: int = 0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	if glow_size > 0 and glow_color.a > 0.005:
		sb.shadow_color = glow_color
		sb.shadow_size = glow_size
		sb.shadow_offset = Vector2.ZERO
	return sb


static func resolve_button_sprite(accent: Color, filled: bool) -> String:
	if filled:
		if accent.g > 0.80 and accent.b > 0.85 and accent.r < 0.35:
			return "btn_cyan"
		if accent.g > 0.85 and accent.r < 0.45:
			return "btn_green"
		if accent.r > 0.85 and accent.g > 0.65:
			return "btn_gold"
		if accent.r > 0.85 and accent.g < 0.45:
			return "btn_pink"
		if accent.b > 0.75 and accent.r > 0.50:
			return "btn_purple"
		return "btn_cyan"
	else:
		# Quiet dark-interior secondary pixel buttons so primary solid buttons clearly dominate!
		if accent.r > 0.85 and accent.g < 0.45:
			return "panel_topbar_pink"
		if accent.r > 0.85 and accent.g > 0.65:
			return "panel_topbar_gold"
		if accent.b > 0.75 and accent.r > 0.50:
			return "btn_dark_purple"
		if accent.g > 0.80 and accent.b > 0.85 and accent.r < 0.35:
			return "panel_topbar"
		return "btn_gray"


# ---------------------------------------------------------------------------
# PIXEL-ART 9-SLICE PANEL (Supports both pixel sprite frames and subtle neon glow)
# ---------------------------------------------------------------------------
class GlassPanel:
	extends PanelContainer

	var accent_color: Color = Color("#00F0FF")
	var corner_radius: float = 20.0
	var top_sheen_alpha: float = 0.0
	var inner_rim_alpha: float = 0.0
	var left_bar_width: float = 0.0
	var left_bar_color: Color = Color("#00F0FF")
	var show_corner_ticks: bool = false
	var tick_alpha: float = 0.0

	var _pixel_mode: bool = false
	var _glow_alpha: float = 0.0
	var _glow_size: int = 0
	var _glow_sb: StyleBoxFlat

	func configure_pixel(tex_key: String, pad_x: int, pad_y: int, glow_col: Color = Color(0, 0, 0, 0), glow_sz: int = 0, mod_col: Color = Color.WHITE) -> void:
		_pixel_mode = true
		accent_color = glow_col
		_glow_alpha = glow_col.a
		_glow_size = glow_sz
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_theme_stylebox_override("panel", UIStyle.make_pixel_stylebox(tex_key, pad_x, pad_y, mod_col))
		queue_redraw()

	func configure(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int, glow_alpha: float = 0.22, glow_size: int = 18) -> void:
		_pixel_mode = false
		accent_color = border
		corner_radius = float(radius)
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		var g_col: Color = Color(border.r, border.g, border.b, glow_alpha)
		add_theme_stylebox_override("panel", UIStyle.make_glow_stylebox(bg, border, border_w, radius, pad_x, pad_y, g_col, glow_size))
		queue_redraw()

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		if _pixel_mode:
			if _glow_size > 0 and _glow_alpha > 0.01:
				if _glow_sb == null:
					_glow_sb = StyleBoxFlat.new()
					_glow_sb.draw_center = false
					_glow_sb.set_corner_radius_all(18)
				_glow_sb.shadow_color = Color(accent_color.r, accent_color.g, accent_color.b, _glow_alpha)
				_glow_sb.shadow_size = _glow_size
				_glow_sb.shadow_offset = Vector2.ZERO
				draw_style_box(_glow_sb, Rect2(Vector2(6.0, 6.0), size - Vector2(12.0, 12.0)))
			return

		# Fallback non-pixel subtle glow panel if ever used
		if left_bar_width > 0.5:
			var bar_y0: float = 16.0
			var bar_y1: float = size.y - bar_y0
			if bar_y1 > bar_y0 + 4.0:
				draw_rect(Rect2(6.0, bar_y0, left_bar_width, bar_y1 - bar_y0), left_bar_color, true)


# ---------------------------------------------------------------------------
# PIXEL-ART 9-SLICE BUTTON (Inherits Button; crisp nearest-neighbor sprite + centered icon & text)
# ---------------------------------------------------------------------------
class GlowButton:
	extends Button

	var _patch: NinePatchRect
	var _glow_bg: Panel
	var _glow_sb: StyleBoxFlat
	var _content_center: CenterContainer
	var _content_box: BoxContainer
	var _inner_icon: TextureRect
	var _inner_label: Label

	var _accent: Color = Color("#00F0FF")
	var _filled: bool = false
	var _sprite_key: String = "btn_cyan"
	var _custom_sprite_key: String = ""
	var _glow_size: float = 16.0
	var _glow_strength: float = 0.36
	var _is_hovered: bool = false
	var _is_pressed_down: bool = false
	var _last_disabled: bool = false
	var _icon_name: String = ""
	var _icon_px: int = 28
	var _icon_only_sprite: bool = false
	var _vertical_layout: bool = false
	var _custom_txt_col: Color = Color(-1.0, 0.0, 0.0, 0.0)
	var _custom_icon_col: Color = Color(-1.0, 0.0, 0.0, 0.0)
	var _custom_dis_col: Color = Color(-1.0, 0.0, 0.0, 0.0)
	var _custom_dis_sprite: String = ""
	var _surface_tint: Color = Color.WHITE
	var _hero_trim_enabled: bool = false
	var _hero_trim_color: Color = Color("#A8C4E0")

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		clip_contents = false

	func setup_style(accent: Color, filled: bool, font_size: int, _radius: int, pad_x: int = 24, pad_y: int = 14, glow_size: float = 16.0, glow_strength: float = 0.36, icon_name: String = "", icon_px: int = 30, sprite_override: String = "", vertical_layout: bool = false) -> void:
		_accent = accent
		_filled = filled
		_glow_size = glow_size
		_glow_strength = glow_strength
		_icon_name = icon_name
		_icon_px = icon_px
		_custom_sprite_key = sprite_override
		_sprite_key = sprite_override if not sprite_override.is_empty() else UIStyle.resolve_button_sprite(accent, filled)
		_icon_only_sprite = false
		_vertical_layout = vertical_layout
		_custom_txt_col = Color(-1.0, 0.0, 0.0, 0.0)
		_custom_icon_col = Color(-1.0, 0.0, 0.0, 0.0)
		_custom_dis_col = Color(-1.0, 0.0, 0.0, 0.0)
		_custom_dis_sprite = ""
		_surface_tint = Color.WHITE
		_hero_trim_enabled = false

		var chosen_font: Font = UIStyle.font_display_extrabold() if (filled or font_size >= 40) else UIStyle.font_display_bold()
		add_theme_font_override("font", chosen_font)
		add_theme_font_size_override("font_size", font_size)

		var transparent: Color = Color(0.0, 0.0, 0.0, 0.0)
		add_theme_color_override("font_color", transparent)
		add_theme_color_override("font_hover_color", transparent)
		add_theme_color_override("font_pressed_color", transparent)
		add_theme_color_override("font_focus_color", transparent)
		add_theme_color_override("font_disabled_color", transparent)
		icon = null

		var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
		empty_sb.content_margin_left = pad_x
		empty_sb.content_margin_right = pad_x
		empty_sb.content_margin_top = pad_y
		empty_sb.content_margin_bottom = pad_y
		for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state_name, empty_sb)

		_ensure_children()
		_content_box.vertical = _vertical_layout
		_inner_label.add_theme_font_override("font", chosen_font)
		_inner_label.add_theme_font_size_override("font_size", font_size)
		if _vertical_layout:
			_content_box.add_theme_constant_override("separation", 8)
		else:
			_content_box.add_theme_constant_override("separation", 12 if font_size < 36 else 16)
		_sync_inner_content()
		_apply_visual_state()

	func setup_icon_sprite_button(icon_name: String, icon_px: int, glow_col: Color) -> void:
		# For framed pixel icons like icon_pause.png that already have their own crisp pixel border!
		setup_style(glow_col, false, 20, 16, 4, 4, 14.0, 0.28, icon_name, icon_px)
		_icon_only_sprite = true
		_apply_visual_state()

	func set_custom_colors(txt_col: Color, icon_col: Color = Color(-1.0, 0.0, 0.0, 0.0)) -> void:
		_custom_txt_col = txt_col
		_custom_icon_col = icon_col if icon_col.r >= 0.0 else txt_col
		_apply_visual_state()

	func set_surface_tint(tint: Color) -> void:
		_surface_tint = tint
		_apply_visual_state()

	func set_hero_trim(enabled: bool, col: Color = Color("#A8C4E0")) -> void:
		_hero_trim_enabled = enabled
		_hero_trim_color = col
		queue_redraw()

	func set_disabled_accent(dis_text_col: Color, _dis_border_col: Color = Color(-1.0, 0.0, 0.0, 0.0), dis_sprite: String = "") -> void:
		_custom_dis_col = dis_text_col
		_custom_dis_sprite = dis_sprite
		_apply_visual_state()

	func set_icon_name(icon_name: String, icon_px: int = 30) -> void:
		_icon_name = icon_name
		_icon_px = icon_px
		_sync_inner_content()
		_apply_visual_state()

	func _ensure_children() -> void:
		if _glow_bg == null:
			_glow_bg = Panel.new()
			_glow_bg.name = "_OuterGlow"
			_glow_bg.show_behind_parent = true
			_glow_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_glow_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			_glow_bg.offset_left = 4.0
			_glow_bg.offset_top = 4.0
			_glow_bg.offset_right = -4.0
			_glow_bg.offset_bottom = -4.0
			add_child(_glow_bg)

		if _patch == null:
			_patch = NinePatchRect.new()
			_patch.name = "_PixelSurface"
			_patch.show_behind_parent = true
			_patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_patch.set_anchors_preset(Control.PRESET_FULL_RECT)
			_patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(_patch)

			mouse_entered.connect(func() -> void:
				_is_hovered = true
				_apply_visual_state()
			)
			mouse_exited.connect(func() -> void:
				_is_hovered = false
				_is_pressed_down = false
				_apply_visual_state()
			)
			button_down.connect(func() -> void:
				_is_pressed_down = true
				_apply_visual_state()
			)
			button_up.connect(func() -> void:
				_is_pressed_down = false
				_apply_visual_state()
			)

		if _content_center == null:
			_content_center = CenterContainer.new()
			_content_center.name = "_CenteredContent"
			_content_center.set_anchors_preset(Control.PRESET_FULL_RECT)
			_content_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_content_center)

			_content_box = BoxContainer.new()
			_content_box.vertical = _vertical_layout
			_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
			_content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content_box.add_theme_constant_override("separation", 12)
			_content_center.add_child(_content_box)

			_inner_icon = TextureRect.new()
			_inner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_inner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_inner_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_inner_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_inner_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_content_box.add_child(_inner_icon)

			_inner_label = Label.new()
			_inner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_inner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_inner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content_box.add_child(_inner_label)

	func _sync_inner_content() -> void:
		if _inner_label == null or _inner_icon == null:
			return
		var has_text: bool = not text.is_empty()
		_inner_label.visible = has_text
		if _inner_label.text != text:
			_inner_label.text = text

		var has_icon: bool = not _icon_name.is_empty()
		_inner_icon.visible = has_icon
		if has_icon:
			_inner_icon.texture = UIIcons.get_icon(_icon_name, _icon_px)
			_inner_icon.custom_minimum_size = Vector2(float(_icon_px), float(_icon_px))
			_inner_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if UIIcons.is_pixel_icon(_icon_name) else CanvasItem.TEXTURE_FILTER_PARENT_NODE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAW:
			_sync_inner_content()
			if _last_disabled != disabled:
				_last_disabled = disabled
				_apply_visual_state()

	func _draw() -> void:
		if not _hero_trim_enabled or disabled or size.x < 40.0 or size.y < 32.0:
			return
		var pad: float = 12.0
		var inner: Rect2 = Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0)
		var trim_a: float = 0.20 if not _is_hovered else 0.34
		if _is_pressed_down:
			trim_a = 0.14
		# Subtle dark-glass sheen across upper half + razor-thin inner hairline frame
		draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, inner.size.y * 0.44), Color(_hero_trim_color.r, _hero_trim_color.g, _hero_trim_color.b, 0.045), true)
		draw_rect(inner, Color(_hero_trim_color.r, _hero_trim_color.g, _hero_trim_color.b, trim_a), false, 1.5)
		# Minimalist side accent pips flanking the CTA
		var mid_y: float = floor(size.y * 0.5)
		var bar_w: float = 28.0
		var bar_col: Color = Color(_hero_trim_color.r, _hero_trim_color.g, _hero_trim_color.b, minf(0.72, trim_a * 2.2))
		draw_line(Vector2(inner.position.x + 14.0, mid_y), Vector2(inner.position.x + 14.0 + bar_w, mid_y), bar_col, 2.0, true)
		draw_line(Vector2(inner.end.x - 14.0 - bar_w, mid_y), Vector2(inner.end.x - 14.0, mid_y), bar_col, 2.0, true)
		draw_rect(Rect2(inner.position.x + 14.0 + bar_w + 6.0, mid_y - 2.0, 4.0, 4.0), bar_col, true)
		draw_rect(Rect2(inner.end.x - 14.0 - bar_w - 10.0, mid_y - 2.0, 4.0, 4.0), bar_col, true)

	func _apply_patch_key(key: String, mod_col: Color) -> void:
		if _patch == null:
			return
		if _icon_only_sprite:
			_patch.visible = false
			return
		_patch.visible = true
		_patch.texture = UIStyle.get_pixel_tex(key)
		var m: Array = UIStyle._SLICE_MARGINS.get(key, [20, 20, 20, 20]) as Array
		_patch.patch_margin_left = int(m[0])
		_patch.patch_margin_top = int(m[1])
		_patch.patch_margin_right = int(m[2])
		_patch.patch_margin_bottom = int(m[3])
		_patch.modulate = mod_col

	func _apply_glow(col: Color, alpha: float, sz: int) -> void:
		if _glow_bg == null:
			return
		if alpha <= 0.01 or sz <= 0:
			_glow_bg.visible = false
			return
		_glow_bg.visible = true
		if _glow_sb == null:
			_glow_sb = StyleBoxFlat.new()
			_glow_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
			_glow_sb.set_corner_radius_all(16)
			_glow_sb.shadow_offset = Vector2.ZERO
			_glow_bg.add_theme_stylebox_override("panel", _glow_sb)
		_glow_sb.shadow_color = Color(col.r, col.g, col.b, alpha)
		_glow_sb.shadow_size = sz
		_glow_bg.queue_redraw()

	func _apply_visual_state() -> void:
		if _patch == null:
			return
		_last_disabled = disabled
		var is_pix_icon: bool = UIIcons.is_pixel_icon(_icon_name)

		if disabled:
			var has_dis_accent: bool = _custom_dis_col.r >= 0.0
			var dis_key: String = _custom_dis_sprite if not _custom_dis_sprite.is_empty() else ("panel_topbar_gold" if has_dis_accent and _custom_dis_col.r > 0.8 else "btn_gray")
			var dis_mod: Color = Color(1.0, 1.0, 1.0, 0.92) if has_dis_accent else Color(0.68, 0.72, 0.82, 0.86)
			_apply_patch_key(dis_key, dis_mod)
			_apply_glow(_custom_dis_col if has_dis_accent else Color.BLACK, 0.16 if has_dis_accent else 0.0, 12 if has_dis_accent else 0)

			var dis_txt: Color = _custom_dis_col if has_dis_accent else Color(0.76, 0.82, 0.92, 0.86)
			if _inner_label != null:
				_inner_label.add_theme_color_override("font_color", dis_txt)
				_inner_label.add_theme_constant_override("outline_size", 4)
				_inner_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.09, 0.90))
			if _inner_icon != null:
				_inner_icon.modulate = Color(0.70, 0.74, 0.84, 0.78) if (is_pix_icon and not has_dis_accent) else (Color.WHITE if is_pix_icon else dis_txt)
			return

		var active_key: String = _sprite_key
		var surface_mod: Color = _surface_tint
		var g_alpha: float = _glow_strength if _filled else (_glow_strength * 0.42)
		if _is_pressed_down:
			surface_mod = Color(_surface_tint.r * 0.84, _surface_tint.g * 0.86, _surface_tint.b * 0.90, _surface_tint.a)
			g_alpha *= 0.65
		elif _is_hovered:
			surface_mod = Color(minf(1.22, _surface_tint.r * 1.16), minf(1.22, _surface_tint.g * 1.16), minf(1.22, _surface_tint.b * 1.16), _surface_tint.a)
			g_alpha = minf(0.75, g_alpha * 1.35)

		_apply_patch_key(active_key, surface_mod)
		_apply_glow(_accent, g_alpha, int(_glow_size))

		var bright_surface: bool = _filled and (active_key == "btn_cyan" or active_key == "btn_gold" or active_key == "btn_green")
		var lbl_col: Color
		var ico_col: Color
		var outline_sz: int = 0

		if bright_surface:
			lbl_col = Color("#060B18")
			ico_col = Color.WHITE if is_pix_icon else Color("#060B18")
			outline_sz = 0
		elif _filled:
			# Vivid pink & purple solid pixel buttons get crisp white text with subtle dark pixel outline
			lbl_col = Color("#FFFFFF")
			ico_col = Color.WHITE
			outline_sz = 4
		else:
			lbl_col = _custom_txt_col if _custom_txt_col.r >= 0.0 else UIStyle.COL_TEXT_BRIGHT
			ico_col = Color.WHITE if is_pix_icon else (_custom_icon_col if _custom_icon_col.r >= 0.0 else _accent.lightened(0.16))
			outline_sz = 3
			if _is_hovered:
				lbl_col = Color.WHITE
				if not is_pix_icon:
					ico_col = Color.WHITE

		if _inner_label != null:
			_inner_label.add_theme_color_override("font_color", lbl_col)
			_inner_label.add_theme_constant_override("outline_size", outline_sz)
			_inner_label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.12, 0.92))
		if _inner_icon != null:
			_inner_icon.modulate = ico_col if not _is_pressed_down else ico_col.darkened(0.12)


# ---------------------------------------------------------------------------
# PIXEL SEGMENTED LEVEL PIP INDICATOR (For Permanent Upgrade Cards)
# ---------------------------------------------------------------------------
class LevelPips:
	extends Control

	var level: int = 0
	var max_level: int = 10
	var accent_color: Color = Color("#00F0FF")
	var is_affordable: bool = false
	var is_maxed: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, 14.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(lv: int, max_lv: int, accent: Color, affordable: bool, maxed: bool) -> void:
		level = clampi(lv, 0, maxi(1, max_lv))
		max_level = maxi(1, max_lv)
		accent_color = accent
		is_affordable = affordable
		is_maxed = maxed
		queue_redraw()

	func _draw() -> void:
		if size.x < 16.0 or max_level <= 0:
			return
		var gap: float = 5.0
		var total_gaps: float = gap * float(max_level - 1)
		var seg_w: float = floor(maxf(4.0, (size.x - total_gaps) / float(max_level)))
		var seg_h: float = 10.0
		var y0: float = floor((size.y - seg_h) * 0.5)

		var fill_col: Color = Color("#FFD166") if is_maxed else accent_color
		if not is_maxed and not is_affordable:
			fill_col = Color(accent_color.r, accent_color.g, accent_color.b, 0.56)

		for i: int in range(max_level):
			var x0: float = floor(float(i) * (seg_w + gap))
			var rect: Rect2 = Rect2(x0, y0, seg_w, seg_h)
			if i < level:
				if is_affordable or is_maxed:
					draw_rect(rect.grow(2.0), Color(fill_col.r, fill_col.g, fill_col.b, 0.28), true)
				draw_rect(rect, fill_col, true)
				# Crisp 2px pixel bevel top highlight + dark bottom shade
				draw_rect(Rect2(x0, y0, seg_w, 2.0), Color(1.0, 1.0, 1.0, 0.48 if (is_affordable or is_maxed) else 0.18), true)
				draw_rect(Rect2(x0, y0 + seg_h - 2.0, seg_w, 2.0), Color(0.0, 0.0, 0.0, 0.30), true)
			elif i == level and is_affordable and not is_maxed:
				draw_rect(rect, Color(fill_col.r, fill_col.g, fill_col.b, 0.24), true)
				draw_rect(rect, Color(fill_col.r, fill_col.g, fill_col.b, 0.85), false, 2.0)
			else:
				draw_rect(rect, Color(0.07, 0.10, 0.20, 0.92), true)
				draw_rect(rect, Color(0.22, 0.28, 0.44, 0.50), false, 1.0)


# ---------------------------------------------------------------------------
# PIXEL ACCENT RULE (Stepped pixel divider with center diamond)
# ---------------------------------------------------------------------------
class AccentDivider:
	extends Control

	var line_color: Color = Color("#00F0FF")
	var show_diamond: bool = true

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, 12.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func setup(col: Color, diamond: bool = true) -> void:
		line_color = col
		show_diamond = diamond
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0:
			return
		var mid_y: float = floor(size.y * 0.5)
		var mid_x: float = floor(size.x * 0.5)
		var gap_x: float = 12.0 if show_diamond else 0.0

		var c_edge: Color = Color(line_color.r, line_color.g, line_color.b, 0.0)
		var c_mid: Color = Color(line_color.r, line_color.g, line_color.b, 0.78)

		var left_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, mid_y - 1.0),
			Vector2(mid_x - gap_x, mid_y - 1.0),
			Vector2(mid_x - gap_x, mid_y + 1.0),
			Vector2(0.0, mid_y + 1.0),
		])
		draw_polygon(left_pts, PackedColorArray([c_edge, c_mid, c_mid, c_edge]))

		var right_pts: PackedVector2Array = PackedVector2Array([
			Vector2(mid_x + gap_x, mid_y - 1.0),
			Vector2(size.x, mid_y - 1.0),
			Vector2(size.x, mid_y + 1.0),
			Vector2(mid_x + gap_x, mid_y + 1.0),
		])
		draw_polygon(right_pts, PackedColorArray([c_mid, c_edge, c_edge, c_mid]))

		if show_diamond:
			draw_rect(Rect2(mid_x - 3.0, mid_y - 3.0, 6.0, 6.0), Color(line_color.r, line_color.g, line_color.b, 0.95), true)


# ---------------------------------------------------------------------------
# PIXEL-ART PROGRESS BAR WITH DELAYED DAMAGE TRAIL (Uses Row 2 bar_frame + bar_fill_*)
# ---------------------------------------------------------------------------
class NeonBar:
	extends ProgressBar

	var fill_left: Color = Color("#00B8E6")
	var fill_right: Color = Color("#00F0FF")
	var trail_color: Color = Color("#FF3E6C")
	var enable_damage_trail: bool = false
	var dynamic_hp_colors: bool = false
	var glow_alpha: float = 0.28

	var _fill_tex_key: String = "bar_fill_cyan"
	var _trail_tex_key: String = "bar_fill_pink"
	var _trail_value: float = 0.0
	var _prev_value: float = 0.0
	var _trail_tween: Tween
	var _initialized: bool = false

	var _frame_sb: StyleBoxTexture
	var _fill_sbs: Dictionary = {}

	func _init() -> void:
		min_value = 0.0
		max_value = 100.0
		value = 0.0
		show_percentage = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = false

		var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
		add_theme_stylebox_override("background", empty_sb)
		add_theme_stylebox_override("fill", empty_sb)

		value_changed.connect(_on_val_changed)

	func setup_bar(col_left: Color, col_right: Color, height: float, damage_trail: bool = false, hp_mode: bool = false, fill_key: String = "") -> void:
		fill_left = col_left
		fill_right = col_right
		custom_minimum_size = Vector2(0.0, maxf(height, 14.0))
		enable_damage_trail = damage_trail
		dynamic_hp_colors = hp_mode
		if not fill_key.is_empty():
			_fill_tex_key = fill_key
		elif hp_mode:
			_fill_tex_key = "bar_fill_green"
		elif col_right.g > 0.80 and col_right.b > 0.82 and col_right.r < 0.45:
			_fill_tex_key = "bar_fill_cyan"
		elif col_right.r > 0.85 and col_right.g > 0.65:
			_fill_tex_key = "bar_fill_gold"
		elif col_right.r > 0.85 and col_right.g < 0.50:
			_fill_tex_key = "bar_fill_pink"
		elif col_right.g > 0.85 and col_right.r < 0.45:
			_fill_tex_key = "bar_fill_green"
		else:
			_fill_tex_key = "bar_fill_cyan"
		queue_redraw()

	func set_trail_key(key: String) -> void:
		_trail_tex_key = key
		queue_redraw()

	func snap_trail_to_value() -> void:
		if _trail_tween != null and _trail_tween.is_valid():
			_trail_tween.kill()
		_trail_value = value
		_prev_value = value
		_initialized = true
		queue_redraw()

	func _get_fill_sb(key: String) -> StyleBoxTexture:
		if _fill_sbs.has(key):
			return _fill_sbs[key] as StyleBoxTexture
		var sb: StyleBoxTexture = UIStyle.make_pixel_stylebox(key, 0, 0)
		sb.texture_margin_left = 10.0
		sb.texture_margin_right = 10.0
		sb.texture_margin_top = 6.0
		sb.texture_margin_bottom = 6.0
		_fill_sbs[key] = sb
		return sb

	func _on_val_changed(new_val: float) -> void:
		if not _initialized:
			_initialized = true
			_trail_value = new_val
			_prev_value = new_val
			queue_redraw()
			return

		if enable_damage_trail:
			if new_val < _prev_value - 0.05:
				_trail_value = maxf(_trail_value, _prev_value)
				if _trail_tween != null and _trail_tween.is_valid():
					_trail_tween.kill()
				if is_inside_tree():
					_trail_tween = create_tween()
					_trail_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
					_trail_tween.tween_interval(0.22)
					_trail_tween.tween_method(_set_trail_visual, _trail_value, new_val, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				if _trail_tween != null and _trail_tween.is_valid():
					_trail_tween.kill()
				_trail_value = new_val
		else:
			_trail_value = new_val

		_prev_value = new_val
		queue_redraw()

	func _set_trail_visual(v: float) -> void:
		_trail_value = v
		queue_redraw()

	func _draw() -> void:
		if size.x < 12.0 or size.y < 8.0:
			return
		var span: float = maxf(max_value - min_value, 0.001)
		var val_ratio: float = clampf((value - min_value) / span, 0.0, 1.0)
		var trail_ratio: float = clampf((_trail_value - min_value) / span, 0.0, 1.0)

		if _frame_sb == null:
			_frame_sb = UIStyle.make_pixel_stylebox("bar_frame", 0, 0)
			_frame_sb.texture_margin_left = 14.0
			_frame_sb.texture_margin_right = 14.0
			_frame_sb.texture_margin_top = 8.0
			_frame_sb.texture_margin_bottom = 8.0

		# 1. Pixel-art dark recessed progress frame
		draw_style_box(_frame_sb, Rect2(Vector2.ZERO, size))

		var pad_x: float = 5.0
		var pad_y: float = 3.0
		var inner_w: float = maxf(0.0, size.x - pad_x * 2.0)
		var inner_h: float = maxf(4.0, size.y - pad_y * 2.0)
		var min_cap: float = minf(18.0, inner_w)

		# 2. Delayed Damage Trail strip behind live fill
		if enable_damage_trail and trail_ratio > val_ratio + 0.004:
			var t_w: float = maxf(min_cap, inner_w * trail_ratio)
			var trail_sb: StyleBoxTexture = _get_fill_sb(_trail_tex_key)
			draw_style_box(trail_sb, Rect2(Vector2(pad_x, pad_y), Vector2(t_w, inner_h)))

		# 3. Live pixel fill strip
		if val_ratio > 0.004:
			var key: String = _fill_tex_key
			if dynamic_hp_colors:
				if val_ratio < 0.28:
					key = "bar_fill_pink"
				elif val_ratio < 0.55:
					key = "bar_fill_gold"
				else:
					key = "bar_fill_green"
			var f_w: float = maxf(min_cap, inner_w * val_ratio)
			var fill_sb: StyleBoxTexture = _get_fill_sb(key)
			draw_style_box(fill_sb, Rect2(Vector2(pad_x, pad_y), Vector2(f_w, inner_h)))
