extends VisualEffect
class_name MovingVisualEffect

signal hit
signal finished

const PATH_SEGMENTS: int = 100

# Config

#var sprite: Texture2D
var sprite_scale: float = 1.0
var offset: Vector2 = Vector2(0.0, 0.0)
var colour: Color = Color(1.0, 1.0, 1.0, 1.0)
var speed: float = 800.0
var velocity_curve: Curve

var trajectory_arc: float = 0.0
var trajectory_randomness: float = 0.0
var trajectory_direction_randomness: float = 0.0
var wobble_amplitude: float = 0.0
var wobble_frequency: float = 3.0

var growth_curve: Curve = null
var scale_growth_per_second: float = 0.0
var fade_in_time: float = 0.0
var fade_out_time: float = 0.0

var path_distances: PackedFloat32Array = PackedFloat32Array()
var total_path_length: float = 0.0
var distance_travelled: float = 0.0
var path_segment_index: int = 1

var random_rotation: bool = false
var initial_rotation: float = 0.0
var rotation_speed: float = 0.0
var rotation_curve: Curve

var target_tile: Vector3i
var activity_context: ActivityContext

# Runtime

#@onready var visual_sprite: Sprite2D = $Sprite2D
@onready var visual_sprite: AnimatedSprite2D = $AnimatedSprite2D

#var hit_effect_scene: PackedScene = null
var general_hit_effect_scene: PackedScene = preload("res://VFX/AttachedVisualEffect.tscn")
var specific_hit_effect_scene: PackedScene = preload("res://VFX/AttachedVisualEffect.tscn")

var general_hit_effect_config: AttachedVisualConfig = null
var specific_hit_effect_config: AttachedVisualConfig = null

var target = null
var payload: Array[Callable] = []
var activity_already_hit = null
var proj_already_hit: Dictionary = {}
var prev_position: Vector2

var launch_position: Vector2
var destination_position: Vector2
var trajectory_offset: Vector2
var trajectory_progress: float = 0.0
var trajectory_duration: float = 0.0
var wobble_phase: float = 0.0

var is_flying: bool = false


func configure(config: MovingVisualConfig) -> void:
	visual_sprite.sprite_frames = config.sprite_frames
	visual_sprite.speed_scale = config.animation_speed
	visual_sprite.play()

	sprite_scale = config.sprite_scale
	offset = config.offset
	colour = config.colour
	speed = config.speed
	velocity_curve = config.velocity_curve
	trajectory_arc = config.trajectory_arc
	trajectory_randomness = config.trajectory_randomness
	trajectory_direction_randomness = config.trajectory_direction_randomness
	wobble_amplitude = config.wobble_amplitude
	wobble_frequency = config.wobble_frequency

	growth_curve = config.growth_curve
	scale_growth_per_second = config.scale_growth_per_second
	fade_in_time = config.fade_in_time
	fade_out_time = config.fade_out_time

	random_rotation = config.random_rotation
	initial_rotation = config.initial_rotation
	rotation_speed = config.rotation_speed
	rotation_curve = config.rotation_curve

	# Sprite appearance
	visual_sprite.modulate = colour
	visual_sprite.scale = Vector2.ONE * sprite_scale
	
	if config.shader_material:
		var shader_material: ShaderMaterial = config.shader_material.duplicate()

		#if config.shader_texture:
			#shader_material.set_shader_parameter("Texture", config.shader_texture)

		visual_sprite.material = shader_material

	setup_particles(config)


## Starting method - omitting configure() - of the class, which calls launch().
func launch_with_payload(ctx: ActivityContext):
	target = ctx.target
	payload = ctx.delayed_calls
	if ctx.already_hit != null:
		activity_already_hit = ctx.already_hit
	if target is Object and target.has_method("get_coords"):
		launch(ctx.user.get_coords(), ctx.target.get_coords(), ctx)
	elif target is Barrier:
		launch(ctx.user.get_coords(), ctx.target.parent_creature.get_coords(), ctx)
	else:
		launch(ctx.user.get_coords(), ctx.target, ctx)


func launch(from_tile: Vector3i, to_tile: Vector3i, ctx: ActivityContext) -> void:
	var wm = Global.world_manager
	var from_pos: Vector2 = wm.tile_to_pixels(from_tile)
	var to_pos: Vector2 = wm.tile_to_pixels(to_tile)

	launch_position = from_pos + offset
	destination_position = to_pos
	global_position = launch_position

	target_tile = to_tile
	activity_context = ctx

	var direction: Vector2 = (destination_position - launch_position).normalized()
	var perpendicular: Vector2 = Vector2(-direction.y, direction.x)

	var arc_magnitude: float = trajectory_arc

	if trajectory_randomness > 0.0:
		arc_magnitude *= randf_range(
			1.0 - trajectory_randomness,
			1.0 + trajectory_randomness
		)

	if randf() < trajectory_direction_randomness:
		arc_magnitude *= -1.0

	trajectory_offset = perpendicular * arc_magnitude
	wobble_phase = randf() * TAU

	look_at(destination_position)

	visual_sprite.rotation = deg_to_rad(initial_rotation)

	build_path_lookup()

	distance_travelled = 0.0
	path_segment_index = 1

	if total_path_length <= 0.0:
		update_trajectory(1.0)
		_on_hit(target_tile, activity_context)
		return

	is_flying = true
	animate_projectile_visual(total_path_length / speed)


#func launch(from_tile: Vector3i, to_tile: Vector3i, ctx: ActivityContext) -> void:
	#var wm = Global.world_manager
	#var from_pos: Vector2 = wm.tile_to_pixels(from_tile)
	#var to_pos: Vector2 = wm.tile_to_pixels(to_tile)
#
	#launch_position = from_pos
	#destination_position = to_pos
	#global_position = from_pos
#
	#target_tile = to_tile
	#activity_context = ctx
#
	#var direction: Vector2 = (to_pos - from_pos).normalized()
	#var perpendicular: Vector2 = Vector2(-direction.y, direction.x)
#
	#var arc_magnitude: float = trajectory_arc
#
	#if trajectory_randomness > 0.0:
		#arc_magnitude *= randf_range(
			#1.0 - trajectory_randomness,
			#1.0 + trajectory_randomness
		#)
#
	#if randf() < trajectory_direction_randomness:
		#arc_magnitude *= -1.0
#
	#trajectory_offset = perpendicular * arc_magnitude
	#wobble_phase = randf() * TAU
#
	#look_at(to_pos)
#
	#visual_sprite.rotation = deg_to_rad(initial_rotation)
#
	#build_path_lookup()
#
	#distance_travelled = 0.0
	#path_segment_index = 1
#
	#if total_path_length <= 0.0:
		#update_trajectory(1.0)
		#_on_hit(target_tile, activity_context)
		#return
#
	#is_flying = true
	#animate_projectile_visual(total_path_length / speed)


func get_trajectory_position(progress: float) -> Vector2:
	var control_point: Vector2 = (
		launch_position
		+ (destination_position - launch_position) * 0.5
		+ trajectory_offset
	)

	var p: Vector2 = (
		(1.0 - progress) * (1.0 - progress) * launch_position
		+ 2.0 * (1.0 - progress) * progress * control_point
		+ progress * progress * destination_position
	)

	if wobble_amplitude > 0.0:
		var direction: Vector2 = (
			destination_position - launch_position
		).normalized()

		var perpendicular: Vector2 = Vector2(
			-direction.y,
			direction.x
		)

		var wobble: float = (
			sin(progress * wobble_frequency * TAU + wobble_phase)
			* sin(progress * PI)
			* wobble_amplitude
		)

		p += perpendicular * wobble

	return p


func animate_projectile_visual(duration: float) -> void:
	# Scale expansion.
	if scale_growth_per_second != 0.0:
		var initial_scale: Vector2 = visual_sprite.scale
		var final_scale: Vector2 = initial_scale + Vector2.ONE * scale_growth_per_second * duration

		var scale_tween = create_tween()
		scale_tween.tween_property(
			visual_sprite,
			"scale",
			final_scale,
			duration
		).set_trans(Tween.TRANS_LINEAR)

	# Scale animation.
	if growth_curve:
		var initial_scale: Vector2 = visual_sprite.scale

		var scale_tween = create_tween()
		scale_tween.tween_method(
			func(progress: float) -> void:
				visual_sprite.scale = initial_scale * growth_curve.sample(progress),
			0.0,
			1.0,
			duration
		).set_trans(Tween.TRANS_LINEAR)

	# Fade in.
	if fade_in_time > 0.0:
		var fade_in_duration: float = min(fade_in_time, duration)

		visual_sprite.modulate.a = 0.0

		var fade_in_tween = create_tween()
		fade_in_tween.tween_property(
			visual_sprite,
			"modulate:a",
			1.0,
			fade_in_duration
		).set_trans(Tween.TRANS_LINEAR)

	# Fade out.
	if fade_out_time > 0.0:
		var fade_duration: float = min(fade_out_time, duration)
		var fade_start: float = duration - fade_duration

		var fade_out_tween = create_tween()
		fade_out_tween.tween_property(
			visual_sprite,
			"modulate:a",
			0.0,
			fade_duration
		).set_delay(fade_start).set_trans(Tween.TRANS_LINEAR)


func setup_pulse(emitter: GPUParticles2D, config: ParticleConfig) -> void:
	var timer: Timer = Timer.new()
	timer.name = "ParticlePulseTimer"
	timer.one_shot = true
	timer.set_meta("pulse_emitter", emitter)
	timer.set_meta("pulse_config", config)

	add_child(timer)

	emitter.set_meta("pulse_active", false)

	timer.timeout.connect(_on_pulse_timer_timeout.bind(emitter, config, timer))

	if is_inside_tree():
		if config.pulse_start_delay > 0.0:
			timer.wait_time = config.pulse_start_delay
			timer.start()
		else:
			start_pulse(emitter, config, timer)


func start_pulse(
	emitter: GPUParticles2D,
	config: ParticleConfig,
	timer: Timer
) -> void:
	emitter.set_meta("pulse_active", true)
	emitter.emitting = true

	timer.wait_time = config.pulse_on_time
	timer.start()


func _on_pulse_timer_timeout(emitter: GPUParticles2D, config: ParticleConfig, timer: Timer) -> void:
	var pulse_active: bool = emitter.get_meta("pulse_active")

	if pulse_active:
		# End the pulse.
		emitter.set_meta("pulse_active", false)
		emitter.emitting = false

		timer.wait_time = config.pulse_off_time
	else:
		# Begin the next pulse.
		emitter.set_meta("pulse_active", true)
		emitter.emitting = true

		timer.wait_time = config.pulse_on_time

	timer.start()


func setup_particles(proj_config: MovingVisualConfig) -> void:
	for config in proj_config.particles:
		var emitter: GPUParticles2D = GPUParticles2D.new()
		@warning_ignore("shadowed_variable_base_class")
		var material: ParticleProcessMaterial = ParticleProcessMaterial.new()

		emitter.texture = config.texture
		emitter.amount = config.amount
		emitter.lifetime = config.lifetime
		emitter.one_shot = config.one_shot
		emitter.modulate = config.colour
		emitter.explosiveness = config.explosiveness

		material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
		material.direction = Vector3(
			config.direction.x,
			config.direction.y,
			0.0
		)
		material.spread = config.spread

		material.initial_velocity_min = config.velocity_min
		material.initial_velocity_max = config.velocity_max

		material.gravity = Vector3(
			config.gravity.x,
			config.gravity.y,
			0.0
		)

		material.scale_min = config.scale_min
		material.scale_max = config.scale_max

		if config.fade:
			var gradient: Gradient = Gradient.new()
			gradient.set_color(0, Color.WHITE)
			gradient.set_color(1, Color(1, 1, 1, 0))

			var ramp: GradientTexture1D = GradientTexture1D.new()
			ramp.gradient = gradient

			material.color_ramp = ramp

		emitter.process_material = material
		emitter.name = "ParticleEmitter_%d" % get_child_count()

		add_child(emitter)

		if config.pulse_enabled:
			setup_pulse(emitter, config)
		else:
			emitter.emitting = true


func detach_particles() -> void:
	for child in get_children():
		if child is Timer and child.name == "ParticlePulseTimer":
			child.stop()
			child.queue_free()

		elif child is GPUParticles2D:
			child.emitting = false
			child.reparent(Global.game_session, true)
			get_tree().create_timer(child.lifetime).timeout.connect(child.queue_free)


func spawn_general_hit_effect(pos, ctx: ActivityContext):
	if general_hit_effect_config:
		var general_hit_effect = general_hit_effect_scene.instantiate()
		general_hit_effect.activity_context = ctx
		general_hit_effect.global_position = pos
		Global.game_session.add_child(general_hit_effect)
		general_hit_effect.configure(general_hit_effect_config)
		general_hit_effect.start(pos, ctx)


func spawn_specific_hit_effects(ctx: ActivityContext):
	var wm = Global.world_manager
	
	var affected_tiles: Array[Vector3i] = ctx.affected_tiles
	if affected_tiles.is_empty():
		return
	
	if specific_hit_effect_config:
		
		var specific_hit_effect = specific_hit_effect_scene.instantiate()
		
		for tile in affected_tiles:
			if specific_hit_effect_config:
				var specific_hit_effect_instance = specific_hit_effect.duplicate()
				Global.game_session.add_child(specific_hit_effect_instance)
				#specific_hit_effect_instance.activity_context = ctx
				specific_hit_effect_instance.global_position = Vector2(tile.x, tile.y)
				specific_hit_effect_instance.configure(specific_hit_effect_config)
				var pixel_pos: Vector2 = wm.tile_to_pixels(tile)
				specific_hit_effect_instance.start(pixel_pos, ctx, tile)
				#area_condition.vfx_instances.append(specific_hit_effect_instance)

	var area_condition: AreaCondition = null
	if !ctx.shared_context.created_area_conditions.is_empty():
		area_condition = ctx.shared_context.created_area_conditions[0]
	if area_condition:
		area_condition.apply_tile_vfx(affected_tiles)


#func spawn_specific_hit_effects(ctx: ActivityContext):
	#var wm = Global.world_manager
	#
	#var area_condition: AreaCondition = null
	#var tile_attached_visual_config: AttachedVisualConfig = null
#
	#if !ctx.shared_context.created_area_conditions.is_empty():
		#area_condition = ctx.shared_context.created_area_conditions[0]
		#if area_condition.tile_attached_visual_config:
			#tile_attached_visual_config = area_condition.tile_attached_visual_config
	#
	#if specific_hit_effect_config or tile_attached_visual_config:
		#var affected_tiles: Array[Vector3i] = ctx.affected_tiles
		#if affected_tiles.is_empty():
			#return
		#
		#var specific_hit_effect = specific_hit_effect_scene.instantiate()
		#
		#for tile in affected_tiles:
			#if specific_hit_effect_config:
				#var specific_hit_effect_instance = specific_hit_effect.duplicate()
				#Global.game_session.add_child(specific_hit_effect_instance)
				##specific_hit_effect_instance.activity_context = ctx
				#specific_hit_effect_instance.global_position = Vector2(tile.x, tile.y)
				#specific_hit_effect_instance.configure(specific_hit_effect_config)
				#var pixel_pos: Vector2 = wm.tile_to_pixels(tile)
				#specific_hit_effect_instance.start(pixel_pos, ctx, tile)
				##area_condition.vfx_instances.append(specific_hit_effect_instance)
			#
			#if tile_attached_visual_config:
				#var tile_attached_visual_instance = specific_hit_effect.duplicate()
				#Global.game_session.add_child(tile_attached_visual_instance)
				##specific_hit_effect_instance.activity_context = ctx
				#tile_attached_visual_instance.global_position = Vector2(tile.x, tile.y)
				#tile_attached_visual_instance.configure(tile_attached_visual_config)
				#var pixel_pos: Vector2 = wm.tile_to_pixels(tile)
				#tile_attached_visual_instance.start(pixel_pos, ctx, tile)
				#area_condition.vfx_instances.append(tile_attached_visual_instance)


#func spawn_specific_hit_effects(ctx: ActivityContext):
	#var wm = Global.world_manager
	#
	#if specific_hit_effect_config:
		#var affected_tiles: Array[Vector3i] = ctx.affected_tiles
		#if affected_tiles.is_empty():
			#return
		#
		#var specific_hit_effect = specific_hit_effect_scene.instantiate()
		#
		#for tile in affected_tiles:
			#var specific_hit_effect_instance = specific_hit_effect.duplicate()
			#Global.game_session.add_child(specific_hit_effect_instance)
			#specific_hit_effect_instance.activity_context = ctx
			#specific_hit_effect_instance.global_position = Vector2(tile.x, tile.y)
			#specific_hit_effect_instance.configure(specific_hit_effect_config)
			#var pixel_pos: Vector2 = wm.tile_to_pixels(tile)
			#specific_hit_effect_instance.start(pixel_pos, ctx, tile)
			#
			#var area_condition: AreaCondition = null
			#if !ctx.shared_context.created_area_conditions.is_empty():
				#area_condition = ctx.shared_context.created_area_conditions[0]
			#
			#if area_condition:
				#area_condition.vfx_instances.append(specific_hit_effect_instance)


func _on_hit(target_pos, ctx: ActivityContext):
	var wm = Global.world_manager
	var pixel_pos: Vector2 = wm.tile_to_pixels(target_pos)
	spawn_general_hit_effect(pixel_pos, ctx)
	spawn_specific_hit_effects(ctx)

	detach_particles()

	if activity_already_hit != null and activity_already_hit.has(target):
		finished.emit()
		queue_free()
		return

	if activity_already_hit:
		activity_already_hit[target] = true

	if payload:
		for effect_call in payload:
			effect_call.call()

	hit.emit(target)
	finished.emit()
	queue_free()


func update_trajectory(progress: float) -> void:
	trajectory_progress = progress
	global_position = get_trajectory_position(progress)


func build_path_lookup() -> void:
	path_distances.resize(PATH_SEGMENTS + 1)
	path_distances[0] = 0.0

	var previous_position: Vector2 = get_trajectory_position(0.0)
	var accumulated_distance: float = 0.0

	for i in range(1, PATH_SEGMENTS + 1):
		var progress: float = float(i) / float(PATH_SEGMENTS)
		var current_position: Vector2 = get_trajectory_position(progress)

		accumulated_distance += previous_position.distance_to(current_position)
		path_distances[i] = accumulated_distance

		previous_position = current_position

	total_path_length = accumulated_distance


func _process(delta: float) -> void:
	if not is_flying:
		return

	var progress: float = distance_travelled / total_path_length

	var velocity_multiplier: float = 1.0
	if velocity_curve:
		velocity_multiplier = maxf(0.0, velocity_curve.sample(progress))

	var rotation_multiplier: float = 1.0
	if rotation_curve:
		rotation_multiplier = rotation_curve.sample(progress)

	distance_travelled += speed * velocity_multiplier * delta

	visual_sprite.rotation += deg_to_rad(
		rotation_speed * rotation_multiplier * delta
	)

	if distance_travelled >= total_path_length:
		distance_travelled = total_path_length
		update_trajectory(1.0)
		is_flying = false
		_on_hit(target_tile, activity_context)
		return

	# Find the lookup-table segment containing the current distance.
	while (
		path_segment_index < PATH_SEGMENTS
		and path_distances[path_segment_index] < distance_travelled
	):
		path_segment_index += 1

	var previous_distance: float = path_distances[path_segment_index - 1]
	var next_distance: float = path_distances[path_segment_index]

	var segment_progress: float = (
		(distance_travelled - previous_distance)
		/ (next_distance - previous_distance)
	)

	var previous_t: float = (
		float(path_segment_index - 1) / float(PATH_SEGMENTS)
	)
	var next_t: float = (
		float(path_segment_index) / float(PATH_SEGMENTS)
	)

	var trajectory_parameter: float = lerpf(
		previous_t,
		next_t,
		segment_progress
	)

	update_trajectory(trajectory_parameter)


func _ready() -> void:
	for child in get_children():
		if child is Timer and child.name == "ParticlePulseTimer":
			var emitter: GPUParticles2D = child.get_meta("pulse_emitter")
			var config: ParticleConfig = child.get_meta("pulse_config")

			if config.pulse_start_delay > 0.0:
				child.wait_time = config.pulse_start_delay
				child.start()
			else:
				start_pulse(emitter, config, child)
