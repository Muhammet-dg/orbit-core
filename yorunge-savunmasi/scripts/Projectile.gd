class_name Projectile
extends Area2D

signal impact_fx_requested(world_pos: Vector2, color: Color, is_crit: bool)
signal ricochet_fx_requested(world_pos: Vector2, color: Color)

const SPEED: float = 1380.0
const MAX_LIFETIME: float = 2.6
const MAX_DISTANCE: float = 1450.0
const RICOCHET_RADIUS: float = 560.0
const TRAIL_POINTS: int = 7

var damage: float = 16.0
var is_crit: bool = false
var pierce_left: int = 0
var ricochet_left: int = 0
var is_prismatic: bool = false

var _direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 0.0
var _destroyed: bool = false
var _hit_target_ids: Array[int] = []
var _trail: Array[Vector2] = []
var _color: Color = Color(0.0, 1.45, 1.65, 1.0)


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(spawn_pos: Vector2, dir: Vector2, dmg: float, crit: bool, pierce: int, ricochet: int) -> void:
	global_position = spawn_pos
	_direction = dir.normalized()
	rotation = _direction.angle()
	damage = dmg
	is_crit = crit
	pierce_left = pierce
	ricochet_left = ricochet
	is_prismatic = GameManager.has_prism_lance
	if is_prismatic:
		_color = Color(1.55, 0.55, 1.55, 1.0) if not is_crit else Color(1.75, 1.38, 0.45, 1.0)
	else:
		var skin: Dictionary = CoreSkinDatabase.get_skin(SaveManager.equipped_skin)
		_color = Color(1.85, 1.48, 0.48, 1.0) if is_crit else (skin["projectile_hdr"] as Color)
	_trail.clear()
	for _i: int in range(TRAIL_POINTS):
		_trail.append(spawn_pos)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	_lifetime += delta
	global_position += _direction * SPEED * delta

	if is_prismatic:
		var hue: float = fmod(_lifetime * 2.4 + global_position.length() * 0.0008, 1.0)
		var prism: Color = Color.from_hsv(hue, 0.82, 1.0)
		_color = Color(prism.r * 1.55, prism.g * 1.55, prism.b * 1.55, 1.0)

	_trail.push_front(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.pop_back()

	if _lifetime >= MAX_LIFETIME or global_position.length() > MAX_DISTANCE:
		_destroyed = true
		queue_free()
		return

	queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	if _destroyed:
		return

	if area is SupplyComet:
		var comet: SupplyComet = area as SupplyComet
		if not comet.is_alive():
			return
		var comet_id: int = comet.get_instance_id()
		if _hit_target_ids.has(comet_id):
			return
		_hit_target_ids.append(comet_id)
		comet.take_damage(damage, is_crit)
		impact_fx_requested.emit(global_position, Color(1.65, 1.32, 0.35, 1.0), is_crit)
		if is_crit:
			AudioManager.play_crit()
		else:
			AudioManager.play_hit()
		_handle_post_hit()
		return

	if not (area is Enemy):
		return

	var enemy: Enemy = area as Enemy
	if not enemy.is_alive():
		return
	var enemy_id: int = enemy.get_instance_id()
	if _hit_target_ids.has(enemy_id):
		return
	_hit_target_ids.append(enemy_id)

	enemy.take_damage(damage, _direction, is_crit, 1.0)
	impact_fx_requested.emit(global_position, _color, is_crit)

	if is_crit:
		AudioManager.play_crit()
		GameManager.request_hitstop(0.38, 0.028)
		GameManager.request_shake(5.5, 0.09)
	else:
		AudioManager.play_hit()

	_handle_post_hit()


func _handle_post_hit() -> void:
	if pierce_left > 0:
		pierce_left -= 1
		return

	if ricochet_left > 0:
		var next_target: Enemy = _find_ricochet_target()
		if next_target != null:
			ricochet_left -= 1
			_direction = (next_target.global_position - global_position).normalized()
			rotation = _direction.angle()
			_lifetime = maxf(0.0, _lifetime - 0.6)
			if GameManager.has_storm_chain:
				if not is_crit:
					is_crit = true
					damage *= GameManager.crit_multiplier
				else:
					damage *= 1.20
				_color = Color(1.85, 1.45, 0.45, 1.0)
			else:
				_color = Color(1.45, 0.65, 1.75, 1.0) if not is_crit else Color(1.8, 1.4, 0.45, 1.0)
			ricochet_fx_requested.emit(global_position, _color)
			AudioManager.play_sfx("ui_click", -8.0, 1.25, 1.45, 35)
			return

	_destroyed = true
	queue_free()


func _find_ricochet_target() -> Enemy:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var best_enemy: Enemy = null
	var best_dist_sq: float = RICOCHET_RADIUS * RICOCHET_RADIUS

	for node: Node in enemies:
		if not (node is Enemy):
			continue
		var candidate: Enemy = node as Enemy
		if not candidate.is_alive():
			continue
		if _hit_target_ids.has(candidate.get_instance_id()):
			continue
		var dist_sq: float = global_position.distance_squared_to(candidate.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best_enemy = candidate

	return best_enemy


func _draw() -> void:
	var core_len: float = 29.0 if is_prismatic else (24.0 if is_crit else 19.0)
	var core_w: float = 7.4 if is_prismatic else (6.5 if is_crit else 4.8)

	# Draw smooth glowing tail
	if _trail.size() >= 2:
		for i: int in range(_trail.size() - 1):
			var p1: Vector2 = to_local(_trail[i])
			var p2: Vector2 = to_local(_trail[i + 1])
			var t: float = 1.0 - (float(i) / float(_trail.size()))
			var seg_col: Color = Color(_color.r, _color.g, _color.b, t * 0.58)
			draw_line(p1, p2, seg_col, core_w * 1.45 * t, true)

	# Outer additive-feel aura capsule
	draw_line(Vector2(-core_len * 0.7, 0.0), Vector2(core_len * 0.6, 0.0), Color(_color.r, _color.g, _color.b, 0.34), core_w * 3.1, true)
	# Main neon bolt
	draw_line(Vector2(-core_len * 0.55, 0.0), Vector2(core_len * 0.55, 0.0), _color, core_w * 1.35, true)
	# Hot white center
	draw_line(Vector2(-core_len * 0.35, 0.0), Vector2(core_len * 0.45, 0.0), Color(1.0, 1.0, 1.0, 0.98), core_w * 0.55, true)
	draw_circle(Vector2(core_len * 0.45, 0.0), core_w * 0.65, Color(1.0, 1.0, 1.0, 0.95))
