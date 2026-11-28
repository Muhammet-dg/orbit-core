class_name CoreSkinDatabase
extends RefCounted

# 5 Full Class Sets: Ship Models (Lv.1-5), Core Towers (Lv.1-3), Unique Weapon Firing Styles,
# and Unique Core Passive Defense Abilities.

enum WeaponStyle {
	PULSE_BLASTER,
	SOLAR_SCATTER,
	VOID_GLAIVE,
	BIO_MORTAR,
	CYBER_RAILGUN,
}

enum CorePassive {
	AEGIS_SHIELD,
	SOLAR_AURA,
	GRAVITY_WELL,
	NANO_REGEN,
	GOLDEN_OVERCHARGE,
}

const DEFAULT_SKIN_ID: String = "neon_cyan"
const SHIP_ASSET_DIR: String = "res://assets/ships/"
const CORE_ASSET_DIR: String = "res://assets/cores/"
const MAX_SHIP_TIER: int = 5
const MAX_CORE_TIER: int = 3
const SHIP_WORLD_HEIGHTS: Array[float] = [66.0, 74.0, 82.0, 92.0, 102.0]
const CORE_WORLD_SIZES: Array[float] = [108.0, 120.0, 132.0]
const MASTERY_MILESTONES: Array[Dictionary] = [
	{"tier": 1, "kills": 100, "reward": 75},
	{"tier": 2, "kills": 350, "reward": 150},
	{"tier": 3, "kills": 800, "reward": 300},
]

static var _ship_tex_cache: Dictionary = {}
static var _core_tex_cache: Dictionary = {}

const SKIN_ORDER: Array[String] = [
	"neon_cyan",
	"solar_flare",
	"void_plasma",
	"emerald_pulse",
	"cyber_gold",
]

const SKINS: Dictionary = {
	"neon_cyan": {
		"id": "neon_cyan",
		"title": "NEON CYAN",
		"subtitle": "AEGIS INTERCEPTOR",
		"weapon_style": WeaponStyle.PULSE_BLASTER,
		"weapon_name": "PULSE BLASTER",
		"weapon_desc": "Fast precision neon laser bolts",
		"passive_type": CorePassive.AEGIS_SHIELD,
		"passive_name": "AEGIS SHIELD",
		"passive_desc": "Blocks 1 hit at start of each wave",
		"cost": 0,
		"accent": Color("#00F0FF"),
		"card_key": "card_cyan",
		"slot_key": "slot_cyan",
		"core_hdr": Color(0.0, 1.38, 1.55, 1.0),
		"orbit_hdr": Color(0.0, 1.15, 1.35, 0.55),
		"aim_hdr": Color(0.0, 1.25, 1.45, 1.0),
		"projectile_hdr": Color(0.0, 1.45, 1.65, 1.0),
		"muzzle_hdr": Color(0.30, 1.50, 1.70, 1.0),
		"drone_hdr": Color(1.50, 1.20, 0.40, 1.0),
		"beam_outer": Color(1.65, 0.25, 0.95, 0.24),
		"beam_mid": Color(1.55, 0.85, 0.35, 0.68),
		"beam_core": Color(0.25, 1.55, 1.75, 0.88),
	},
	"solar_flare": {
		"id": "solar_flare",
		"title": "SOLAR FLARE",
		"subtitle": "HELIOS GUNSHIP",
		"weapon_style": WeaponStyle.SOLAR_SCATTER,
		"weapon_name": "SOLAR SCATTER",
		"weapon_desc": "5-pellet plasma shotgun + knockback",
		"passive_type": CorePassive.SOLAR_AURA,
		"passive_name": "THERMAL AURA",
		"passive_desc": "Burns enemies near the Core",
		"cost": 250,
		"accent": Color("#FF8A1E"),
		"card_key": "card_gold",
		"slot_key": "slot_gold",
		"core_hdr": Color(1.65, 0.78, 0.16, 1.0),
		"orbit_hdr": Color(1.45, 0.62, 0.14, 0.58),
		"aim_hdr": Color(1.55, 0.82, 0.24, 1.0),
		"projectile_hdr": Color(1.68, 0.74, 0.18, 1.0),
		"muzzle_hdr": Color(1.70, 0.92, 0.30, 1.0),
		"drone_hdr": Color(1.65, 0.52, 0.16, 1.0),
		"beam_outer": Color(1.65, 0.24, 0.08, 0.26),
		"beam_mid": Color(1.70, 0.82, 0.18, 0.70),
		"beam_core": Color(1.75, 1.40, 0.48, 0.90),
	},
	"void_plasma": {
		"id": "void_plasma",
		"title": "VOID PLASMA",
		"subtitle": "SINGULARITY PHANTOM",
		"weapon_style": WeaponStyle.VOID_GLAIVE,
		"weapon_name": "VOID GLAIVE",
		"weapon_desc": "Returning boomerang energy discs",
		"passive_type": CorePassive.GRAVITY_WELL,
		"passive_name": "GRAVITY WELL",
		"passive_desc": "Slows nearby enemies by 25%",
		"cost": 500,
		"accent": Color("#B95CFF"),
		"card_key": "card_purple",
		"slot_key": "slot_pink",
		"core_hdr": Color(1.24, 0.52, 1.72, 1.0),
		"orbit_hdr": Color(1.08, 0.42, 1.55, 0.58),
		"aim_hdr": Color(1.25, 0.58, 1.65, 1.0),
		"projectile_hdr": Color(1.30, 0.52, 1.76, 1.0),
		"muzzle_hdr": Color(1.48, 0.62, 1.75, 1.0),
		"drone_hdr": Color(1.58, 0.42, 1.62, 1.0),
		"beam_outer": Color(1.12, 0.18, 1.68, 0.26),
		"beam_mid": Color(1.68, 0.34, 1.24, 0.70),
		"beam_core": Color(1.36, 0.86, 1.78, 0.90),
	},
	"emerald_pulse": {
		"id": "emerald_pulse",
		"title": "EMERALD PULSE",
		"subtitle": "GAIA BASTION",
		"weapon_style": WeaponStyle.BIO_MORTAR,
		"weapon_name": "BIO-MORTAR",
		"weapon_desc": "Explosive AoE plasma spheres",
		"passive_type": CorePassive.NANO_REGEN,
		"passive_name": "NANO-REGEN",
		"passive_desc": "Continuously repairs Core HP",
		"cost": 850,
		"accent": Color("#4DFF9E"),
		"card_key": "card_green",
		"slot_key": "slot_green",
		"core_hdr": Color(0.22, 1.56, 0.92, 1.0),
		"orbit_hdr": Color(0.18, 1.32, 0.78, 0.58),
		"aim_hdr": Color(0.26, 1.48, 0.92, 1.0),
		"projectile_hdr": Color(0.24, 1.62, 0.98, 1.0),
		"muzzle_hdr": Color(0.42, 1.68, 1.12, 1.0),
		"drone_hdr": Color(0.32, 1.60, 0.95, 1.0),
		"beam_outer": Color(0.10, 1.42, 0.58, 0.26),
		"beam_mid": Color(0.40, 1.65, 0.92, 0.70),
		"beam_core": Color(0.76, 1.78, 1.32, 0.90),
	},
	"cyber_gold": {
		"id": "cyber_gold",
		"title": "CYBER GOLD",
		"subtitle": "SOVEREIGN CITADEL",
		"weapon_style": WeaponStyle.CYBER_RAILGUN,
		"weapon_name": "SOVEREIGN RAIL",
		"weapon_desc": "Instant piercing lightning lance",
		"passive_type": CorePassive.GOLDEN_OVERCHARGE,
		"passive_name": "GOLD OVERCHARGE",
		"passive_desc": "+35% magnet & bonus Overdrive",
		"cost": 1400,
		"accent": Color("#FFD166"),
		"card_key": "card_gold",
		"slot_key": "slot_gold",
		"core_hdr": Color(1.68, 1.34, 0.42, 1.0),
		"orbit_hdr": Color(1.48, 1.14, 0.36, 0.60),
		"aim_hdr": Color(1.62, 1.32, 0.52, 1.0),
		"projectile_hdr": Color(1.70, 1.38, 0.46, 1.0),
		"muzzle_hdr": Color(1.75, 1.48, 0.68, 1.0),
		"drone_hdr": Color(1.72, 1.42, 0.55, 1.0),
		"beam_outer": Color(1.65, 0.88, 0.16, 0.26),
		"beam_mid": Color(1.72, 1.36, 0.42, 0.72),
		"beam_core": Color(1.76, 1.68, 1.12, 0.92),
	},
}


static func get_skin(skin_id: String) -> Dictionary:
	if SKINS.has(skin_id):
		return SKINS[skin_id] as Dictionary
	return SKINS[DEFAULT_SKIN_ID] as Dictionary


static func has_skin(skin_id: String) -> bool:
	return SKINS.has(skin_id)


static func get_skin_cost(skin_id: String) -> int:
	return int(get_skin(skin_id).get("cost", 0))


static func get_weapon_style(skin_id: String) -> int:
	return int(get_skin(skin_id).get("weapon_style", WeaponStyle.PULSE_BLASTER))


static func get_core_passive(skin_id: String) -> int:
	return int(get_skin(skin_id).get("passive_type", CorePassive.AEGIS_SHIELD))


static func ship_tier_to_core_tier(ship_tier: int) -> int:
	if ship_tier >= 5:
		return 3
	if ship_tier >= 3:
		return 2
	return 1


static func get_ship_world_height(tier: int) -> float:
	var idx: int = clampi(tier - 1, 0, SHIP_WORLD_HEIGHTS.size() - 1)
	return SHIP_WORLD_HEIGHTS[idx]


static func get_core_world_size(core_tier: int) -> float:
	var idx: int = clampi(core_tier - 1, 0, CORE_WORLD_SIZES.size() - 1)
	return CORE_WORLD_SIZES[idx]


static func get_ship_texture(skin_id: String, tier: int) -> Texture2D:
	var safe_id: String = skin_id if SKINS.has(skin_id) else DEFAULT_SKIN_ID
	var safe_tier: int = clampi(tier, 1, MAX_SHIP_TIER)
	var key: String = "%s_lv%d" % [safe_id, safe_tier]
	if _ship_tex_cache.has(key):
		return _ship_tex_cache[key] as Texture2D
	var path: String = "%s%s.png" % [SHIP_ASSET_DIR, key]
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_ship_tex_cache[key] = tex
	return tex


static func get_core_texture(skin_id: String, core_tier: int) -> Texture2D:
	var safe_id: String = skin_id if SKINS.has(skin_id) else DEFAULT_SKIN_ID
	var safe_tier: int = clampi(core_tier, 1, MAX_CORE_TIER)
	var key: String = "%s_core_lv%d" % [safe_id, safe_tier]
	if _core_tex_cache.has(key):
		return _core_tex_cache[key] as Texture2D
	var path: String = "%s%s.png" % [CORE_ASSET_DIR, key]
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_core_tex_cache[key] = tex
	return tex


# Animated paired Core Tower + Orbiting Ship pixel-art preview inside the Arsenal/Skins modal
class SkinPreview:
	extends Control

	var skin_id: String = CoreSkinDatabase.DEFAULT_SKIN_ID
	var preview_tier: int = 1
	var _time: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(104.0, 104.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		process_mode = Node.PROCESS_MODE_ALWAYS

	func setup(id: String, tier: int = 1) -> void:
		skin_id = id
		preview_tier = clampi(tier, 1, CoreSkinDatabase.MAX_SHIP_TIER)
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var skin: Dictionary = CoreSkinDatabase.get_skin(skin_id)
		var accent: Color = skin["accent"] as Color
		var c: Vector2 = size * 0.5
		var s: float = minf(size.x, size.y) * 0.5

		# Neon orbital halo backing
		draw_circle(c, s * 0.88, Color(accent.r, accent.g, accent.b, 0.12))
		draw_arc(c, s * 0.88, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.36), 1.8, true)

		# Left/Bottom-Left: Rotating Pixel-Art Core Tower (Lv.1..3)
		var core_tier: int = CoreSkinDatabase.ship_tier_to_core_tier(preview_tier)
		var core_tex: Texture2D = CoreSkinDatabase.get_core_texture(skin_id, core_tier)
		var core_center: Vector2 = Vector2(c.x - s * 0.30, c.y + s * 0.14)
		var core_dim: float = minf(size.x, size.y) * 0.54
		if core_tex != null:
			draw_set_transform(core_center, _time * 0.35, Vector2.ONE)
			draw_texture_rect(core_tex, Rect2(-core_dim * 0.5, -core_dim * 0.5, core_dim, core_dim), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Right/Top-Right: Hovering Pixel-Art Spaceship (Lv.1..5)
		var ship_tex: Texture2D = CoreSkinDatabase.get_ship_texture(skin_id, preview_tier)
		if ship_tex != null:
			var tex_sz: Vector2 = ship_tex.get_size()
			if tex_sz.x > 0.0 and tex_sz.y > 0.0:
				var max_dim: float = minf(size.x, size.y) * 0.64
				var scale_f: float = max_dim / maxf(tex_sz.x, tex_sz.y)
				var draw_sz: Vector2 = tex_sz * scale_f
				var bob_y: float = sin(_time * 3.4) * 2.5
				var ship_center: Vector2 = Vector2(c.x + s * 0.34, c.y - s * 0.08 + bob_y)
				var draw_pos: Vector2 = ship_center - draw_sz * 0.5
				draw_texture_rect(ship_tex, Rect2(draw_pos, draw_sz), false)
				return

		draw_circle(c, s * 0.34, accent)
		draw_circle(c, s * 0.14, Color(1.0, 1.0, 1.0, 0.94))
