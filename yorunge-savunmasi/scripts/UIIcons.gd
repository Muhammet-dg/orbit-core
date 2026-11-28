class_name UIIcons
extends RefCounted

# Hybrid pixel-art sprite + inline SVG icon catalog.
# Primary game icons use the crisp lossless pixel-art sprites sliced from the UI kit
# (rendered with TEXTURE_FILTER_NEAREST). Supplementary utility icons (play, restart,
# home, reroll, trophy, check, chest, score, star) use clean matching inline SVGs.

const _PIXEL_ICON_PATHS: Dictionary = {
	"crystal": "res://assets/ui/icon_crystal.png",
	"crystal_gain": "res://assets/ui/icon_crystal.png",
	"damage": "res://assets/ui/icon_damage.png",
	"skull": "res://assets/ui/icon_damage.png",
	"fire_rate": "res://assets/ui/icon_bullets.png",
	"bolt": "res://assets/ui/icon_bullets.png",
	"max_hp": "res://assets/ui/icon_shield_heart.png",
	"shield": "res://assets/ui/icon_shield_heart.png",
	"heart_pulse": "res://assets/ui/icon_shield_heart.png",
	"pause": "res://assets/ui/icon_pause.png",
	"sound_on": "res://assets/ui/icon_speaker.png",
	"sound_off": "res://assets/ui/icon_speaker_off.png",
	"no_ads": "res://assets/ui/icon_no_ads.png",
	"wave": "res://assets/ui/icon_core.png",
	"core": "res://assets/ui/icon_core.png",
}

const _SVG_DEFS: Dictionary = {
	"trophy": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<path d="M7 4h10v5a5 5 0 0 1-10 0V4z" fill="#FFFFFF" fill-opacity="0.22" stroke="#FFFFFF" stroke-width="2.2" stroke-linejoin="miter"/>
		<path d="M7 6H4v3.5L6.5 12H7" stroke="#FFFFFF" stroke-width="2" stroke-linecap="square"/>
		<path d="M17 6h3v3.5L17.5 12H17" stroke="#FFFFFF" stroke-width="2" stroke-linecap="square"/>
		<line x1="12" y1="14" x2="12" y2="18" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="square"/>
		<path d="M8 20h8" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="square"/>
		<path d="M9.5 18h5" stroke="#FFFFFF" stroke-width="2" stroke-linecap="square"/>
	</svg>""",

	"check": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<rect x="3.5" y="3.5" width="17" height="17" fill="#FFFFFF" fill-opacity="0.18" stroke="#FFFFFF" stroke-width="2.2"/>
		<polyline points="7.5,12.5 11,16 16.5,8.5" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="square" stroke-linejoin="miter"/>
	</svg>""",

	"play": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<polygon points="6,4 20,12 6,20" fill="#FFFFFF" stroke="#FFFFFF" stroke-width="1.6" stroke-linejoin="miter"/>
	</svg>""",

	"restart": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<path d="M4.5 12a7.5 7.5 0 1 1 2.2 5.3" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="square"/>
		<polyline points="3.5,7.5 4.5,12.5 9.5,11.2" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="square" stroke-linejoin="miter"/>
	</svg>""",

	"home": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<path d="M3.5 11L12 3.8l8.5 7.2" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square" stroke-linejoin="miter"/>
		<path d="M6.2 9.8V19.5h11.6V9.8" fill="#FFFFFF" fill-opacity="0.18" stroke="#FFFFFF" stroke-width="2.2" stroke-linejoin="miter"/>
		<rect x="10" y="13.5" width="4" height="6" stroke="#FFFFFF" stroke-width="1.9"/>
	</svg>""",

	"reroll": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<path d="M4.5 9.5A8 8 0 0 1 18.2 6.8" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square"/>
		<polyline points="18.8,3.5 18.8,7.8 14.5,7.8" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square" stroke-linejoin="miter"/>
		<path d="M19.5 14.5A8 8 0 0 1 5.8 17.2" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square"/>
		<polyline points="5.2,20.5 5.2,16.2 9.5,16.2" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square" stroke-linejoin="miter"/>
	</svg>""",

	"star": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<polygon points="12,2.5 14.9,8.7 21.6,9.5 16.6,14.1 18,20.8 12,17.4 6,20.8 7.4,14.1 2.4,9.5 9.1,8.7" fill="#FFFFFF" fill-opacity="0.35" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="miter"/>
	</svg>""",

	"chest": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<rect x="3.5" y="7" width="17" height="12.5" fill="#FFFFFF" fill-opacity="0.20" stroke="#FFFFFF" stroke-width="2.2"/>
		<line x1="3.5" y1="12" x2="20.5" y2="12" stroke="#FFFFFF" stroke-width="2.2"/>
		<rect x="10" y="10" width="4" height="4" fill="#FFFFFF"/>
		<path d="M7.5 7V4.5h9V7" stroke="#FFFFFF" stroke-width="2"/>
	</svg>""",

	"score": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<polyline points="4,16.5 9,11.5 13,14.5 20,7.5" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="square" stroke-linejoin="miter"/>
		<polyline points="15.2,7.5 20,7.5 20,12.3" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="square" stroke-linejoin="miter"/>
	</svg>""",

	"settings": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<circle cx="12" cy="12" r="3.4" fill="#FFFFFF" fill-opacity="0.22" stroke="#FFFFFF" stroke-width="2.2"/>
		<path d="M10.4 3.5h3.2l.6 2.3 2 .8 2-1.2 2.3 2.3-1.2 2 .8 2 2.3.6v3.2l-2.3.6-.8 2 1.2 2-2.3 2.3-2-1.2-2 .8-.6 2.3h-3.2l-.6-2.3-2-.8-2 1.2-2.3-2.3 1.2-2-.8-2-2.3-.6v-3.2l2.3-.6.8-2-1.2-2 2.3-2.3 2 1.2 2-.8z" stroke="#FFFFFF" stroke-width="1.9" stroke-linejoin="miter"/>
	</svg>""",

	"upgrades": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<polyline points="5.5,14 12,7.5 18.5,14" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="square" stroke-linejoin="miter"/>
		<polyline points="5.5,19.5 12,13 18.5,19.5" stroke="#FFFFFF" stroke-width="2.3" stroke-linecap="square" stroke-linejoin="miter"/>
	</svg>""",

	"skins": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<polygon points="12,3 20,7.5 20,16.5 12,21 4,16.5 4,7.5" fill="#FFFFFF" fill-opacity="0.16" stroke="#FFFFFF" stroke-width="2.1" stroke-linejoin="miter"/>
		<polygon points="12,7.5 16,12 12,16.5 8,12" fill="#FFFFFF" fill-opacity="0.32" stroke="#FFFFFF" stroke-width="1.8" stroke-linejoin="miter"/>
	</svg>""",

	"language": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<circle cx="12" cy="12" r="8.5" fill="#FFFFFF" fill-opacity="0.14" stroke="#FFFFFF" stroke-width="2.1"/>
		<ellipse cx="12" cy="12" rx="4" ry="8.5" stroke="#FFFFFF" stroke-width="1.8"/>
		<line x1="3.8" y1="9.2" x2="20.2" y2="9.2" stroke="#FFFFFF" stroke-width="1.7"/>
		<line x1="3.8" y1="14.8" x2="20.2" y2="14.8" stroke="#FFFFFF" stroke-width="1.7"/>
	</svg>""",

	"music": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<path d="M9 17.5V6.5l10-2v11" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="square" stroke-linejoin="miter"/>
		<circle cx="6.8" cy="17.8" r="2.6" fill="#FFFFFF" fill-opacity="0.28" stroke="#FFFFFF" stroke-width="2"/>
		<circle cx="16.8" cy="15.8" r="2.6" fill="#FFFFFF" fill-opacity="0.28" stroke="#FFFFFF" stroke-width="2"/>
	</svg>""",

	"haptics": """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
		<rect x="8" y="4.5" width="8" height="15" rx="1.5" fill="#FFFFFF" fill-opacity="0.18" stroke="#FFFFFF" stroke-width="2.1"/>
		<polyline points="4.8,8.5 3,12 4.8,15.5" stroke="#FFFFFF" stroke-width="2.1" stroke-linecap="square"/>
		<polyline points="19.2,8.5 21,12 19.2,15.5" stroke="#FFFFFF" stroke-width="2.1" stroke-linecap="square"/>
	</svg>""",
}

static var _svg_cache: Dictionary = {}
static var _pixel_cache: Dictionary = {}


static func is_pixel_icon(icon_name: String) -> bool:
	return _PIXEL_ICON_PATHS.has(icon_name)


static func get_icon(icon_name: String, pixel_size: int = 36) -> Texture2D:
	if _PIXEL_ICON_PATHS.has(icon_name):
		if _pixel_cache.has(icon_name):
			return _pixel_cache[icon_name] as Texture2D
		var path: String = str(_PIXEL_ICON_PATHS[icon_name])
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			_pixel_cache[icon_name] = tex
			return tex

	var cache_key: String = "%s_%d" % [icon_name, pixel_size]
	if _svg_cache.has(cache_key):
		return _svg_cache[cache_key] as ImageTexture

	var svg_src: String = str(_SVG_DEFS.get(icon_name, _SVG_DEFS["star"]))
	var scale_factor: float = clampf(float(pixel_size) / 24.0, 0.75, 4.0)
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(svg_src, scale_factor)
	if err != OK or img.is_empty():
		img = Image.create(pixel_size, pixel_size, false, Image.FORMAT_RGBA8)
		img.fill(Color(1.0, 1.0, 1.0, 0.0))
	var svg_tex: ImageTexture = ImageTexture.create_from_image(img)
	_svg_cache[cache_key] = svg_tex
	return svg_tex


static func make_icon_rect(icon_name: String, pixel_size: int, tint: Color = Color.WHITE) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = get_icon(icon_name, pixel_size)
	rect.custom_minimum_size = Vector2(float(pixel_size), float(pixel_size))
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_pixel_icon(icon_name):
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Pixel art icons are pre-colored; keep authentic palette unless caller explicitly dims alpha
		rect.modulate = Color.WHITE if tint.a >= 0.9 else tint
	else:
		rect.modulate = tint
	return rect
