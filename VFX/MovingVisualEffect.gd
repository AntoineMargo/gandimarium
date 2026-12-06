extends VisualEffect
class_name MovingVisualEffect

signal hit
signal finished

const PATH_SEGMENTS: int = 100

# Config

var speed: float = 800.0
var velocity_curve: Curve

var trajectory_arc: float = 0.0
var trajectory_randomness: float = 0.0
var trajectory_direction_randomness: float = 0.0
var wobble_amplitude: float = 0.0
var wobble_frequency: float = 3.0

var destination_offset: Vector2 = Vector2(0.0, 0.0)

var path_distances: PackedFloat32Array = PackedFloat32Array()
var total_path_length: float = 0.0
var distance_travelled: float = 0.0
var path_segment_index: int = 1

var target_tile: Vector3i

# Runtime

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
	speed = config.speed
	velocity_curve = config.velocity_curve
	trajectory_arc = config.trajectory_arc
	trajectory_randomness = config.trajectory_randomness
	trajectory_direction_randomness = config.trajectory_direction_randomness
	wobble_amplitude = config.wobble_amplitude
	wobble_frequency = config.wobble_frequency
	destination_offset = config.destination_offset

	apply_config(config)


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
	destination_position = to_pos + destination_offset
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
	animate_visual(total_path_length / speed)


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


func activate_particle_emitter(emitter: GPUParticles2D, config: ParticleConfig) -> void:
	if config.pulse_enabled:
		setup_pulse(emitter, config)
	else:
		emitter.emitting = true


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


func spawn_general_hit_effect(pos: Vector2, ctx: ActivityContext) -> void:
	if general_hit_effect_config:
		var general_hit_effect: Node = Library.get_scene("attached_visual_effect")

		if general_hit_effect == null:
			push_error("Failed to instantiate visual_effect_scene.")
			return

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
		var specific_hit_effect = Library.get_scene("attached_visual_effect")

		for tile in affected_tiles:
			if specific_hit_effect_config:
				var specific_hit_effect_instance = specific_hit_effect.duplicate()
				Global.game_session.add_child(specific_hit_effect_instance)
				specific_hit_effect_instance.global_position = Vector2(tile.x, tile.y)
				specific_hit_effect_instance.configure(specific_hit_effect_config)
				var pixel_pos: Vector2 = wm.tile_to_pixels(tile)
				specific_hit_effect_instance.start(pixel_pos, ctx, tile)

	var area_condition: AreaCondition = null
	if !ctx.shared_context.created_area_conditions.is_empty():
		area_condition = ctx.shared_context.created_area_conditions[0]
	if area_condition:
		area_condition.apply_tile_vfx(affected_tiles)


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

	distance_travelled += speed * velocity_multiplier * delta

	update_rotation(delta, progress)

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
