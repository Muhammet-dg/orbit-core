class_name UpgradeIcon
extends Control

var icon_id: String = ""
var accent_color: Color = Color("#00F0FF")


func setup(id: String, color: Color) -> void:
	icon_id = id
	accent_color = color
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.42
	if r < 2.0:
		return
	var glow: Color = Color(accent_color.r, accent_color.g, accent_color.b, 0.24)
	var bright: Color = Color(accent_color.r, accent_color.g, accent_color.b, 1.0)
	var white: Color = Color(1.0, 1.0, 1.0, 0.96)

	# Layered neon halo + deep recessed circular core badge
	draw_circle(c, r * 1.18, Color(accent_color.r, accent_color.g, accent_color.b, 0.11))
	draw_circle(c, r * 1.06, Color(0.04, 0.06, 0.14, 0.88))
	draw_circle(c, r * 0.98, glow)
	draw_arc(c, r * 1.04, 0.0, TAU, 36, Color(bright.r, bright.g, bright.b, 0.72), 2.4, true)
	draw_arc(c, r * 0.92, -PI * 0.85, -PI * 0.15, 16, Color(1.0, 1.0, 1.0, 0.34), 1.6, true)

	match icon_id:
		"multi_shot":
			for angle_deg: float in [-26.0, 0.0, 26.0]:
				var dir: Vector2 = Vector2.UP.rotated(deg_to_rad(angle_deg))
				var p0: Vector2 = c - dir * (r * 0.45)
				var p1: Vector2 = c + dir * (r * 0.68)
				draw_line(p0, p1, bright, maxf(2.0, r * 0.14), true)
				draw_circle(p1, maxf(2.0, r * 0.14), white)
		"rapid_fire":
			var top_tri: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 0.18, -r * 0.74),
				c + Vector2(-r * 0.44, r * 0.08),
				c + Vector2(r * 0.12, r * 0.08),
			])
			var bot_tri: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.12, -r * 0.08),
				c + Vector2(r * 0.44, -r * 0.08),
				c + Vector2(-r * 0.18, r * 0.74),
			])
			draw_colored_polygon(top_tri, bright)
			draw_colored_polygon(bot_tri, bright)
		"heavy_core":
			var hex: PackedVector2Array = PackedVector2Array()
			for i: int in range(6):
				var a: float = -PI * 0.5 + float(i) * (TAU / 6.0)
				hex.append(c + Vector2(cos(a), sin(a)) * (r * 0.68))
			draw_colored_polygon(hex, Color(bright.r, bright.g, bright.b, 0.35))
			var closed: PackedVector2Array = hex.duplicate()
			closed.append(hex[0])
			draw_polyline(closed, bright, 3.8, true)
			draw_circle(c, r * 0.28, white)
		"ricochet":
			var p0: Vector2 = c + Vector2(-r * 0.6, r * 0.45)
			var p1: Vector2 = c + Vector2(-r * 0.05, -r * 0.45)
			var p2: Vector2 = c + Vector2(r * 0.6, r * 0.2)
			draw_line(p0, p1, bright, 3.8, true)
			draw_line(p1, p2, bright, 3.8, true)
			draw_circle(p1, 5.5, white)
			draw_circle(p2, 5.5, bright)
		"piercing_laser":
			draw_arc(c + Vector2(-r * 0.16, 0.0), r * 0.36, 0.0, TAU, 24, Color(bright.r, bright.g, bright.b, 0.7), 2.8, true)
			draw_arc(c + Vector2(r * 0.22, 0.0), r * 0.28, 0.0, TAU, 24, Color(bright.r, bright.g, bright.b, 0.7), 2.8, true)
			draw_line(c + Vector2(-r * 0.75, 0.0), c + Vector2(r * 0.78, 0.0), bright, 5.5, true)
			draw_line(c + Vector2(-r * 0.68, 0.0), c + Vector2(r * 0.72, 0.0), white, 2.2, true)
		"orbital_drone":
			draw_circle(c, r * 0.24, bright)
			draw_arc(c, r * 0.64, 0.0, TAU, 28, Color(bright.r, bright.g, bright.b, 0.55), 2.2, true)
			draw_circle(c + Vector2(r * 0.64, 0.0), 6.2, white)
			draw_circle(c + Vector2(-r * 0.64, 0.0), 6.2, bright)
		"frost_nova":
			for i: int in range(6):
				var a: float = float(i) * (TAU / 6.0)
				var dir: Vector2 = Vector2(cos(a), sin(a))
				draw_line(c, c + dir * (r * 0.72), bright, 3.2, true)
				draw_circle(c + dir * (r * 0.72), 3.4, white)
			draw_circle(c, r * 0.2, white)
		"critical_overdrive":
			var star: PackedVector2Array = PackedVector2Array()
			for i: int in range(8):
				var a: float = float(i) * (TAU / 8.0)
				var rad: float = r * (0.76 if i % 2 == 0 else 0.26)
				star.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(star, bright)
			draw_circle(c, r * 0.22, white)
		"magnet_field":
			draw_arc(c + Vector2(0.0, -r * 0.08), r * 0.45, 0.0, PI, 20, bright, 6.0, true)
			draw_line(c + Vector2(-r * 0.45, -r * 0.08), c + Vector2(-r * 0.45, -r * 0.54), bright, 6.0, true)
			draw_line(c + Vector2(r * 0.45, -r * 0.08), c + Vector2(r * 0.45, -r * 0.54), bright, 6.0, true)
			draw_line(c + Vector2(-r * 0.45, -r * 0.54), c + Vector2(-r * 0.45, -r * 0.36), white, 6.0, true)
			draw_line(c + Vector2(r * 0.45, -r * 0.54), c + Vector2(r * 0.45, -r * 0.36), white, 6.0, true)
		"nano_repair":
			var arm_w: float = r * 0.32
			var arm_l: float = r * 0.68
			draw_rect(Rect2(c.x - arm_w * 0.5, c.y - arm_l, arm_w, arm_l * 2.0), bright, true)
			draw_rect(Rect2(c.x - arm_l, c.y - arm_w * 0.5, arm_l * 2.0, arm_w), bright, true)
			draw_circle(c, arm_w * 0.35, white)
		"evo_prism_lance":
			var cyan: Color = Color("#00F0FF")
			var gold: Color = Color("#FFD166")
			var prism: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.68),
				c + Vector2(r * 0.58, r * 0.38),
				c + Vector2(-r * 0.58, r * 0.38),
			])
			draw_colored_polygon(prism, Color(bright.r, bright.g, bright.b, 0.35))
			draw_line(c + Vector2(-r * 0.78, 0.0), c + Vector2(r * 0.80, 0.0), cyan, maxf(2.5, r * 0.16), true)
			draw_line(c + Vector2(-r * 0.4, 0.0), c + Vector2(r * 0.72, -r * 0.42), gold, maxf(2.0, r * 0.11), true)
			draw_line(c + Vector2(-r * 0.4, 0.0), c + Vector2(r * 0.72, r * 0.42), bright, maxf(2.0, r * 0.11), true)
			draw_circle(c, r * 0.22, white)
		"evo_cryo_satellites":
			var ice: Color = Color("#7DF9FF")
			draw_arc(c, r * 0.66, 0.0, TAU, 28, Color(ice.r, ice.g, ice.b, 0.75), 2.4, true)
			for i: int in range(6):
				var a: float = float(i) * (TAU / 6.0)
				draw_line(c, c + Vector2(cos(a), sin(a)) * (r * 0.45), ice, maxf(1.8, r * 0.1), true)
			for k: int in range(3):
				var sa: float = -PI * 0.5 + float(k) * (TAU / 3.0)
				var sp: Vector2 = c + Vector2(cos(sa), sin(sa)) * (r * 0.66)
				draw_circle(sp, maxf(3.0, r * 0.16), bright)
				draw_circle(sp, maxf(1.5, r * 0.08), white)
		"evo_storm_chain":
			var gold_c: Color = Color("#FFD166")
			var pts_a: Vector2 = c + Vector2(-r * 0.65, r * 0.35)
			var pts_b: Vector2 = c + Vector2(-r * 0.15, -r * 0.45)
			var pts_c: Vector2 = c + Vector2(r * 0.2, r * 0.25)
			var pts_d: Vector2 = c + Vector2(r * 0.68, -r * 0.35)
			draw_line(pts_a, pts_b, bright, maxf(2.2, r * 0.13), true)
			draw_line(pts_b, pts_c, gold_c, maxf(2.2, r * 0.13), true)
			draw_line(pts_c, pts_d, bright, maxf(2.2, r * 0.13), true)
			draw_circle(pts_b, maxf(2.8, r * 0.14), white)
			draw_circle(pts_c, maxf(2.8, r * 0.14), white)
			draw_circle(pts_d, maxf(3.2, r * 0.16), gold_c)
		_:
			draw_circle(c, r * 0.45, bright)
