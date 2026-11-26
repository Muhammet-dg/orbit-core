class_name EffectsManager
extends Node2D

var camera: Camera2D

var _particle_texture: ImageTexture
var _additive_mat: CanvasItemMaterial
var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _hitstop_remaining_real: float = 0.0
var _last_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()
	_particle_texture = _create_diamond_texture()
	_additive_mat = CanvasItemMaterial.new()
	_additive_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	GameManager.screen_shake_requested.connect(trigger_shake)
	GameManager.hitstop_requested.connect(trigger_hitstop)


func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now_usec

	# Manage hitstop safely in real wall-clock time
	if _hitstop_remaining_real > 0.0:
		if GameManager.state != GameManager.GameState.PLAYING or get_tree().paused:
			_hitstop_remaining_real = 0.0
			Engine.time_scale = 1.0
		else:
			_hitstop_remaining_real -= real_delta
			if _hitstop_remaining_real <= 0.0:
				_hitstop_remaining_real = 0.0
				Engine.time_scale = 1.0

	# Camera trauma shake
	if camera != null:
		if _shake_timer > 0.0 and not get_tree().paused:
			_shake_timer = maxf(0.0, _shake_timer - real_delta)
			var ratio: float = _shake_timer / maxf(_shake_duration, 0.001)
			var amp: float = _shake_intensity * ratio * ratio
			camera.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		else:
			camera.offset = camera.offset.lerp(Vector2.ZERO, minf(1.0, real_delta * 20.0))


func trigger_shake(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.05, duration)
		_shake_timer = _shake_duration
	else:
		_shake_intensity = maxf(_shake_intensity, intensity)
		_shake_timer = maxf(_shake_timer, duration)


func trigger_hitstop(time_scale: float, duration: float) -> void:
	if GameManager.state != GameManager.GameState.PLAYING or get_tree().paused:
		return
	Engine.time_scale = minf(Engine.time_scale, clampf(time_scale, 0.08, 1.0))
	_hitstop_remaining_real = maxf(_hitstop_remaining_real, duration)


func reset_effects() -> void:
	_hitstop_remaining_real = 0.0
	Engine.time_scale = 1.0
	_shake_timer = 0.0
	_shake_intensity = 0.0
	if camera != null:
		camera.offset = Vector2.ZERO
	for child: Node in get_children():
		child.queue_free()


func spawn_shockwave(world_pos: Vector2, start_r: float, end_r: float, color: Color, duration: float = 0.34, width: float = 6.0, fill_alpha: float = 0.0) -> void:
	var ring: ShockwaveRing = ShockwaveRing.new()
	ring.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ring)
	ring.setup(world_pos, start_r, end_r, color, duration, width, fill_alpha)


func spawn_explosion(world_pos: Vector2, color: Color, amount: int = 18, speed: float = 300.0, scale_mult: float = 1.0) -> void:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.process_mode = Node.PROCESS_MODE_PAUSABLE
	particles.global_position = world_pos
	particles.texture = _particle_texture
	particles.material = _additive_mat
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.amount = amount
	particles.lifetime = 0.44 * clampf(scale_mult, 0.8, 1.65)
	particles.spread = 180.0
	particles.direction = Vector2.RIGHT
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = speed * 0.42
	particles.initial_velocity_max = speed * 1.15
	particles.damping_min = speed * 1.15
	particles.damping_max = speed * 1.85
	particles.scale_amount_min = 0.45 * scale_mult
	particles.scale_amount_max = 1.25 * scale_mult
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.angular_velocity_min = -240.0
	particles.angular_velocity_max = 240.0

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.22, Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 0.95))
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	particles.color_ramp = grad

	add_child(particles)
	var cleanup_delay: float = particles.lifetime + 0.15
	var tween: Tween = particles.create_tween()
	tween.tween_interval(cleanup_delay)
	tween.tween_callback(particles.queue_free)


func spawn_impact_sparks(world_pos: Vector2, color: Color, is_crit: bool = false) -> void:
	spawn_explosion(world_pos, color, 10 if is_crit else 6, 250.0 if is_crit else 170.0, 0.72 if is_crit else 0.48)
	if is_crit:
		spawn_shockwave(world_pos, 6.0, 52.0, Color(1.6, 1.3, 0.35, 1.0), 0.18, 4.0)


func spawn_crystal_collect_burst(world_pos: Vector2, color: Color) -> void:
	spawn_explosion(world_pos, color, 5, 130.0, 0.4)


func _create_diamond_texture() -> ImageTexture:
	var size: int = 16
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half: float = float(size) * 0.5
	for y: int in range(size):
		for x: int in range(size):
			var dx: float = absf((float(x) + 0.5 - half) / half)
			var dy: float = absf((float(y) + 0.5 - half) / half)
			var d: float = dx + dy
			if d <= 1.0:
				var alpha: float = clampf(pow(1.0 - d, 0.65), 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)
