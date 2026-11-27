class_name CoreSkinDatabase
extends RefCounted

# Cosmetic neon themes for Core, Orbit Ring, Turret, Projectiles, Drones, and Overdrive Beam.
# Purely visual: zero gameplay stat modifications.

const DEFAULT_SKIN_ID: String = "neon_cyan"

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
		"subtitle": "CLASSIC ORBITAL",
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
		"subtitle": "BLAZING CORONA",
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
		"subtitle": "NEBULA RIFT",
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
		"subtitle": "BIO-MATRIX",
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
		"subtitle": "ROYAL AEGIS",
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


# Miniature procedural Core + Orbit + Turret preview rendered inside the Core Skins modal
class SkinPreview:
	extends Control

	var skin_id: String = CoreSkinDatabase.DEFAULT_SKIN_ID
	var _time: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(96.0, 96.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func setup(id: String) -> void:
		skin_id = id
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
		var core_r: float = s * 0.42
		var orbit_r: float = s * 0.78

		# Subtle orbital ring
		draw_arc(c, orbit_r, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.22), 5.0, true)
		draw_arc(c, orbit_r, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.75), 1.8, true)

		# Core halo & dark body
		draw_circle(c, core_r * 1.48, Color(accent.r, accent.g, accent.b, 0.16))
		draw_circle(c, core_r, Color(0.05, 0.07, 0.15, 0.98))

		# Rotating hexagon lattice
		var hex_pts: PackedVector2Array = PackedVector2Array()
		var hex_r: float = core_r * 0.76
		for i: int in range(6):
			var a: float = _time * 0.8 + float(i) * (TAU / 6.0)
			hex_pts.append(c + Vector2(cos(a), sin(a)) * hex_r)
		hex_pts.append(hex_pts[0])
		draw_polyline(hex_pts, Color(accent.r, accent.g, accent.b, 0.65), 1.8, true)

		# Inner glowing crystal & HP rim
		draw_circle(c, core_r * 0.46, accent)
		draw_circle(c, core_r * 0.22, Color(1.0, 1.0, 1.0, 0.94))
		draw_arc(c, core_r + 2.5, 0.0, TAU, 32, accent, 2.6, true)

		# Miniature orbiting turret craft
		var t_ang: float = _time * 1.35 - PI * 0.45
		var t_pos: Vector2 = c + Vector2(cos(t_ang), sin(t_ang)) * orbit_r
		var local_pts: PackedVector2Array = PackedVector2Array([
			Vector2(10.0, 0.0),
			Vector2(-6.0, -7.0),
			Vector2(-3.0, 0.0),
			Vector2(-6.0, 7.0),
		])
		var world_pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in local_pts:
			world_pts.append(t_pos + p.rotated(t_ang))
		draw_colored_polygon(world_pts, Color(0.06, 0.10, 0.20, 0.96))
		var closed: PackedVector2Array = world_pts.duplicate()
		closed.append(world_pts[0])
		draw_polyline(closed, accent, 2.0, true)
		draw_circle(t_pos + Vector2(1.0, 0.0).rotated(t_ang), 2.5, accent)
