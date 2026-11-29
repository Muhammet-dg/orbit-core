class_name WaveManager
extends Node

signal spawn_enemy_requested(enemy_type: Enemy.EnemyType, wave: int, spawn_pos: Vector2)
signal boss_warning_started(wave: int)
signal supply_comet_requested(wave: int)
signal orbital_anomaly_requested(anomaly_type: int, wave: int)
signal wave_progress_changed(progress: float)
signal wave_cleared(wave: int)

var _active: bool = false
var _wave_number: int = 1
var _spawn_queue: Array[int] = []
var _total_wave_spawns: int = 0
var _killed_or_cleared: int = 0
var _living_enemies: int = 0
var _spawn_interval: float = 1.0
var _spawn_timer: float = 0.0
var _boss_intro_timer: float = 0.0
var _pending_boss_spawn: bool = false
var _pending_comet_spawn: bool = false
var _comet_spawn_timer: float = 0.0
var _pending_anomaly: bool = false
var _anomaly_trigger_timer: float = 0.0
var _pending_anomaly_type: int = GameManager.OrbitalAnomaly.NONE
var _clear_delay_timer: float = -1.0


func reset() -> void:
	_active = false
	_spawn_queue.clear()
	_total_wave_spawns = 0
	_killed_or_cleared = 0
	_living_enemies = 0
	_boss_intro_timer = 0.0
	_pending_boss_spawn = false
	_pending_comet_spawn = false
	_comet_spawn_timer = 0.0
	_pending_anomaly = false
	_anomaly_trigger_timer = 0.0
	_pending_anomaly_type = GameManager.OrbitalAnomaly.NONE
	_clear_delay_timer = -1.0
	wave_progress_changed.emit(0.0)


func start_wave(wave: int) -> void:
	_wave_number = maxi(1, wave)
	_spawn_queue = _build_wave_queue(_wave_number)
	_total_wave_spawns = _spawn_queue.size()
	_killed_or_cleared = 0
	_living_enemies = 0
	_clear_delay_timer = -1.0
	_active = true

	var is_boss_wave: bool = GameManager.is_boss_wave(_wave_number)
	var target_duration: float = clampf(14.5 + float(_wave_number) * 0.75, 14.5, 22.5)
	_spawn_interval = target_duration / maxf(1.0, float(_spawn_queue.size()))
	_spawn_timer = 0.45

	if is_boss_wave:
		_total_wave_spawns += 1
		_pending_boss_spawn = true
		_boss_intro_timer = 1.75
		boss_warning_started.emit(_wave_number)
	else:
		_pending_boss_spawn = false
		_boss_intro_timer = 0.0

	# Every 3rd wave spawns a golden Supply Comet tangent flyby!
	if (_wave_number % 3) == 0:
		_pending_comet_spawn = true
		_comet_spawn_timer = randf_range(4.2, 6.2)
	else:
		_pending_comet_spawn = false
		_comet_spawn_timer = 0.0

	# From Wave 4+, schedule a dynamic 8-10s Orbital Anomaly (guaranteed on Wave 4, 65% thereafter)
	_pending_anomaly = false
	_anomaly_trigger_timer = 0.0
	_pending_anomaly_type = GameManager.OrbitalAnomaly.NONE
	if _wave_number >= 4 and (_wave_number == 4 or randf() < 0.65):
		var choices: Array[int] = [
			GameManager.OrbitalAnomaly.METEOR_SHOWER,
			GameManager.OrbitalAnomaly.SOLAR_STORM,
			GameManager.OrbitalAnomaly.EMP_FIELD,
		]
		if choices.has(GameManager.last_anomaly_type):
			choices.erase(GameManager.last_anomaly_type)
		choices.shuffle()
		_pending_anomaly = true
		_pending_anomaly_type = choices[0]
		_anomaly_trigger_timer = randf_range(3.4, 5.6)

	wave_progress_changed.emit(0.0)


func register_extra_enemy() -> void:
	_total_wave_spawns += 1
	_living_enemies += 1


func notify_enemy_removed() -> void:
	_living_enemies = maxi(0, _living_enemies - 1)
	_killed_or_cleared += 1
	_update_progress()


func _process(delta: float) -> void:
	if not _active or GameManager.state != GameManager.GameState.PLAYING or GameManager.current_hp <= 0.0:
		return

	if _clear_delay_timer >= 0.0:
		_clear_delay_timer -= delta
		if _clear_delay_timer <= 0.0:
			_active = false
			_clear_delay_timer = -1.0
			wave_cleared.emit(_wave_number)
		return

	if _pending_boss_spawn:
		_boss_intro_timer -= delta
		if _boss_intro_timer <= 0.0:
			_pending_boss_spawn = false
			_living_enemies += 1
			var boss_pos: Vector2 = _get_top_boss_spawn_position()
			spawn_enemy_requested.emit(Enemy.EnemyType.BOSS, _wave_number, boss_pos)
		return

	if _pending_comet_spawn:
		_comet_spawn_timer -= delta
		if _comet_spawn_timer <= 0.0:
			_pending_comet_spawn = false
			supply_comet_requested.emit(_wave_number)

	if _pending_anomaly:
		_anomaly_trigger_timer -= delta
		if _anomaly_trigger_timer <= 0.0:
			_pending_anomaly = false
			orbital_anomaly_requested.emit(_pending_anomaly_type, _wave_number)

	if not _spawn_queue.is_empty():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_next_from_queue()
			_spawn_timer = _spawn_interval * randf_range(0.76, 1.24)
	elif _living_enemies <= 0:
		# Pull every crystal on screen to the Core and celebrate briefly
		for node: Node in get_tree().get_nodes_in_group("crystals"):
			if node is Crystal:
				(node as Crystal).force_collect = true
		wave_progress_changed.emit(1.0)
		AudioManager.play_wave_clear()
		_clear_delay_timer = 0.85


func _spawn_next_from_queue() -> void:
	if _spawn_queue.is_empty():
		return
	var next_type: Enemy.EnemyType = _spawn_queue.pop_front() as Enemy.EnemyType
	var pos: Vector2 = _get_edge_spawn_position()
	_living_enemies += 1
	spawn_enemy_requested.emit(next_type, _wave_number, pos)

	# Occasionally spawn a paired Swarm wingman in formation from the top
	if next_type == Enemy.EnemyType.SWARM and not _spawn_queue.is_empty() and _spawn_queue[0] == Enemy.EnemyType.SWARM and _wave_number >= 2 and randf() < 0.45:
		var wing_type: Enemy.EnemyType = _spawn_queue.pop_front() as Enemy.EnemyType
		var vis_size: Vector2 = get_viewport().get_visible_rect().size
		var half_w: float = maxf(460.0, vis_size.x * 0.5)
		var wing_x: float = clampf(pos.x + randf_range(-115.0, 115.0), -half_w + 72.0, half_w - 72.0)
		var wing_pos: Vector2 = Vector2(wing_x, pos.y - randf_range(36.0, 70.0))
		_living_enemies += 1
		spawn_enemy_requested.emit(wing_type, _wave_number, wing_pos)


func _update_progress() -> void:
	var remaining_spawns: int = _spawn_queue.size() + (1 if _pending_boss_spawn else 0)
	var denom: float = maxf(1.0, float(_total_wave_spawns))
	var spawned_and_dead: float = clampf(float(_total_wave_spawns - remaining_spawns - _living_enemies), 0.0, denom)
	wave_progress_changed.emit(clampf(spawned_and_dead / denom, 0.0, 1.0))


func _build_wave_queue(wave: int) -> Array[int]:
	var queue: Array[int] = []
	var is_boss_wave: bool = GameManager.is_boss_wave(wave)

	if wave == 1:
		for _i: int in range(14):
			queue.append(Enemy.EnemyType.SWARM)
		return queue

	if wave == 2:
		if is_boss_wave:
			for _i: int in range(8):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(2):
				queue.append(Enemy.EnemyType.TANK)
		else:
			for _i: int in range(15):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(3):
				queue.append(Enemy.EnemyType.TANK)
		queue.shuffle()
		return queue

	if wave == 3:
		if is_boss_wave:
			for _i: int in range(6):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(2):
				queue.append(Enemy.EnemyType.TANK)
			for _i: int in range(3):
				queue.append(Enemy.EnemyType.SPLITTER)
		else:
			for _i: int in range(14):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(3):
				queue.append(Enemy.EnemyType.TANK)
			for _i: int in range(5):
				queue.append(Enemy.EnemyType.SPLITTER)
		queue.shuffle()
		return queue

	if wave == 4:
		if is_boss_wave:
			for _i: int in range(5):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(2):
				queue.append(Enemy.EnemyType.TANK)
			for _i: int in range(2):
				queue.append(Enemy.EnemyType.SPLITTER)
			for _i: int in range(3):
				queue.append(Enemy.EnemyType.ORBITER)
		else:
			for _i: int in range(13):
				queue.append(Enemy.EnemyType.SWARM)
			for _i: int in range(3):
				queue.append(Enemy.EnemyType.TANK)
			for _i: int in range(4):
				queue.append(Enemy.EnemyType.SPLITTER)
			for _i: int in range(6):
				queue.append(Enemy.EnemyType.ORBITER)
		queue.shuffle()
		return queue

	var total: int = mini(58, 16 + wave * 3)
	if is_boss_wave:
		total = mini(26, 8 + wave)

	var tank_count: int = maxi(2, int(round(float(total) * 0.14)))
	var splitter_count: int = maxi(2, int(round(float(total) * 0.20)))
	var orbiter_count: int = maxi(3, int(round(float(total) * 0.22)))
	var swarm_count: int = maxi(4, total - tank_count - splitter_count - orbiter_count)

	for _i: int in range(swarm_count):
		queue.append(Enemy.EnemyType.SWARM)
	for _i: int in range(tank_count):
		queue.append(Enemy.EnemyType.TANK)
	for _i: int in range(splitter_count):
		queue.append(Enemy.EnemyType.SPLITTER)
	for _i: int in range(orbiter_count):
		queue.append(Enemy.EnemyType.ORBITER)

	queue.shuffle()
	return queue


func _get_edge_spawn_position() -> Vector2:
	var vis_size: Vector2 = get_viewport().get_visible_rect().size
	if vis_size.x <= 10.0 or vis_size.y <= 10.0:
		vis_size = Vector2(1080.0, 1920.0)
	var half_w: float = vis_size.x * 0.5
	var half_h: float = vis_size.y * 0.5
	# Spawn cleanly across the TOP perimeter for vertical space shooter waves
	var spawn_x: float = randf_range(-half_w + 78.0, half_w - 78.0)
	return Vector2(spawn_x, -(half_h + 84.0))


func _get_top_boss_spawn_position() -> Vector2:
	var vis_size: Vector2 = get_viewport().get_visible_rect().size
	if vis_size.x <= 10.0 or vis_size.y <= 10.0:
		vis_size = Vector2(1080.0, 1920.0)
	return Vector2(0.0, -(vis_size.y * 0.5 + 130.0))
