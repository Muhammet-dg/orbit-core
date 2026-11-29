class_name CodexDatabase
extends RefCounted

# Offline catalog for discovered Enemy types, Synergy Evolutions, and discovery crystal rewards.
# Includes a lightweight procedural geometric preview Control for enemy entries.

const ENEMY_ENTRIES: Array[Dictionary] = [
	{
		"id": "enemy_swarm",
		"enemy_type": Enemy.EnemyType.SWARM,
		"reward": 25,
		"accent": Color("#FF2E88"),
	},
	{
		"id": "enemy_tank",
		"enemy_type": Enemy.EnemyType.TANK,
		"reward": 25,
		"accent": Color("#FF8A1E"),
	},
	{
		"id": "enemy_splitter",
		"enemy_type": Enemy.EnemyType.SPLITTER,
		"reward": 25,
		"accent": Color("#B84DFF"),
	},
	{
		"id": "enemy_orbiter",
		"enemy_type": Enemy.EnemyType.ORBITER,
		"reward": 25,
		"accent": Color("#FFE14D"),
	},
	{
		"id": "enemy_boss",
		"enemy_type": Enemy.EnemyType.BOSS,
		"reward": 50,
		"accent": Color("#FF2E63"),
	},
	{
		"id": "enemy_comet",
		"enemy_type": -1,
		"reward": 25,
		"accent": Color("#FFD166"),
	},
]

const EVOLUTION_ENTRIES: Array[Dictionary] = [
	{
		"id": "evo_prism_lance",
		"reward": 50,
		"accent": Color("#00F0FF"),
	},
	{
		"id": "evo_cryo_satellites",
		"reward": 50,
		"accent": Color("#7DF9FF"),
	},
	{
		"id": "evo_storm_chain",
		"reward": 50,
		"accent": Color("#FFD166"),
	},
]


static func get_all_entries() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for e: Dictionary in ENEMY_ENTRIES:
		all.append(e)
	for evo: Dictionary in EVOLUTION_ENTRIES:
		all.append(evo)
	return all


static func has_entry(entry_id: String) -> bool:
	for entry: Dictionary in ENEMY_ENTRIES:
		if str(entry["id"]) == entry_id:
			return true
	for evo: Dictionary in EVOLUTION_ENTRIES:
		if str(evo["id"]) == entry_id:
			return true
	return false


static func get_entry_reward(entry_id: String) -> int:
	for entry: Dictionary in ENEMY_ENTRIES:
		if str(entry["id"]) == entry_id:
			return int(entry["reward"])
	for evo: Dictionary in EVOLUTION_ENTRIES:
		if str(evo["id"]) == entry_id:
			return int(evo["reward"])
	return 25


static func enemy_type_to_codex_id(enemy_type: int) -> String:
	match enemy_type:
		Enemy.EnemyType.SWARM:
			return "enemy_swarm"
		Enemy.EnemyType.TANK:
			return "enemy_tank"
		Enemy.EnemyType.SPLITTER, Enemy.EnemyType.MINI_SPLITTER:
			return "enemy_splitter"
		Enemy.EnemyType.ORBITER:
			return "enemy_orbiter"
		Enemy.EnemyType.BOSS:
			return "enemy_boss"
	return ""


static func get_entry_title(entry_id: String) -> String:
	return Localization.t("codex_%s_title" % entry_id)


static func get_entry_desc(entry_id: String) -> String:
	return Localization.t("codex_%s_desc" % entry_id)


# Procedural geometric preview badge for enemy/comet Codex cards
class EnemyGlyphPreview:
	extends Control

	var entry_id: String = "enemy_swarm"
	var accent_color: Color = Color("#FF2E88")
	var discovered: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(64.0, 64.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func setup(id: String, accent: Color, is_discovered: bool) -> void:
		entry_id = id
		accent_color = accent
		discovered = is_discovered
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.36
		if r < 4.0:
			return

		var draw_col: Color = accent_color if discovered else Color(0.28, 0.34, 0.48, 0.72)
		var fill_col: Color = Color(lerpf(0.06, draw_col.r, 0.24), lerpf(0.07, draw_col.g, 0.24), lerpf(0.14, draw_col.b, 0.24), 0.95)
		if discovered:
			draw_circle(c, r * 1.28, Color(draw_col.r, draw_col.g, draw_col.b, 0.16))

		var pts: PackedVector2Array = PackedVector2Array()
		match entry_id:
			"enemy_swarm":
				pts = PackedVector2Array([
					c + Vector2(0.0, -r * 1.15),
					c + Vector2(r * 0.88, r * 0.85),
					c + Vector2(0.0, r * 0.45),
					c + Vector2(-r * 0.88, r * 0.85),
				])
			"enemy_tank":
				pts = _reg_poly(c, 6, r, -PI * 0.5)
			"enemy_splitter":
				pts = PackedVector2Array([
					c + Vector2(0.0, -r * 1.18),
					c + Vector2(r * 0.82, 0.0),
					c + Vector2(0.0, r * 1.18),
					c + Vector2(-r * 0.82, 0.0),
				])
			"enemy_orbiter":
				pts = _reg_poly(c, 5, r, -PI * 0.5)
			"enemy_boss":
				pts = _reg_poly(c, 8, r * 0.95, 0.0)
				if discovered:
					for k: int in range(4):
						var a: float = float(k) * (PI * 0.5) + 0.2
						draw_arc(c, r * 1.24, a, a + 0.75, 10, Color("#FFD166"), 2.8, true)
			_:
				pts = _reg_poly(c, 8, r * 0.92, 0.2)

		draw_colored_polygon(pts, fill_col)
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, draw_col, 3.0, true)
		if discovered:
			draw_circle(c, r * 0.30, draw_col)
			draw_circle(c, r * 0.14, Color(1.0, 1.0, 1.0, 0.92))
		else:
			draw_circle(c, r * 0.20, Color(0.42, 0.50, 0.66, 0.55))

	func _reg_poly(center: Vector2, sides: int, rad: float, offset: float) -> PackedVector2Array:
		var out: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides):
			var a: float = offset + (float(i) / float(sides)) * TAU
			out.append(center + Vector2(cos(a), sin(a)) * rad)
		return out
