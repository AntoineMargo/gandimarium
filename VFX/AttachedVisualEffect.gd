extends VisualEffect
class_name AttachedVisualEffect

# Config

var id: String
var duration: float = 1.0
var default_anim: bool = false

# Runtime

var elapsed_time: float = 0.0
var is_playing: bool = false


func configure(config: AttachedVisualConfig) -> void:
	if not config:
		return

	if config.default_anim:
		default_anim = config.default_anim
		colour = config.colour
		return

	id = config.id
	duration = config.duration
	if duration == 0.0:
		duration = 86400

	apply_config(config)


func activate_particle_emitter(emitter: GPUParticles2D, config: ParticleConfig) -> void:
	super.activate_particle_emitter(emitter, config)

	if not config.one_shot:
		var timer: Timer = Timer.new()
		timer.name = "ParticlePulseTimer"
		timer.one_shot = true
		timer.wait_time = config.emission_duration
		add_child(timer)

		timer.timeout.connect(func() -> void:
			emitter.emitting = false
		)

		timer.start()


func play_default_animation(layer_coords: Vector2i) -> void:
	var wm = Global.world_manager
	if colour:
		wm.flash_tile_overlay(layer_coords, colour)
	else:
		var flash_colour: Color = Color(0.957, 0.459, 0.212, 1.0)
		wm.flash_tile_overlay(layer_coords, flash_colour)


func start(pos: Vector2, ctx: ActivityContext = null, tile: Vector4i = Vector4i(-1, -1, -1, -1)) -> void:
	global_position = pos + offset
	activity_context = ctx

	if default_anim:
		var layer_coords: Vector2i = Vector2i(tile.x, tile.y)
		play_default_animation(layer_coords)
		return

	if random_rotation:
		visual_sprite.rotation = randi() % 360
	else:
		visual_sprite.rotation = deg_to_rad(initial_rotation)

	elapsed_time = 0.0
	is_playing = true

	animate_visual(duration)


func finish() -> void:
	if not is_playing:
		return

	is_playing = false
	detach_particles()
	queue_free()


func _process(delta: float) -> void:
	if not is_playing:
		return

	elapsed_time += delta

	var progress: float = minf(elapsed_time / duration, 1.0)

	update_rotation(delta, progress)

	if elapsed_time >= duration:
		finish()
