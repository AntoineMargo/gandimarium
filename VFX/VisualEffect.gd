extends Node2D
class_name VisualEffect

# Config

var sprite_scale: float = 1.0
var offset: Vector2 = Vector2(0.0, 0.0)
var colour: Color = Color(1.0, 1.0, 1.0, 1.0)

var growth_curve: Curve = null
var scale_growth_per_second: float = 0.0
var fade_in_time: float = 0.0
var fade_out_time: float = 0.0

var random_rotation: bool = false
var initial_rotation: float = 0.0
var rotation_speed: float = 0.0
var rotation_curve: Curve

var activity_context: ActivityContext

# Runtime

@onready var visual_sprite: AnimatedSprite2D = $AnimatedSprite2D


## Applies every setting of VisualConfig shared by all visual effects.
func apply_config(config: VisualConfig) -> void:
	if not config:
		return

	visual_sprite.sprite_frames = config.sprite_frames
	visual_sprite.speed_scale = config.animation_speed
	visual_sprite.play()

	sprite_scale = config.sprite_scale
	offset = config.offset
	colour = config.colour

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

		visual_sprite.material = shader_material

	setup_particles(config)


func setup_particles(config: VisualConfig) -> void:
	for particle_config in config.particles:
		var emitter: GPUParticles2D = build_particle_emitter(particle_config)
		emitter.name = "ParticleEmitter_%d" % get_child_count()

		add_child(emitter)
		activate_particle_emitter(emitter, particle_config)


func build_particle_emitter(config: ParticleConfig) -> GPUParticles2D:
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

	return emitter


## Starts a freshly built emitter. Override to change activation (pulse, timed stop...).
func activate_particle_emitter(emitter: GPUParticles2D, _config: ParticleConfig) -> void:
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


## Tweens scale growth/curve and fade in/out over the given duration.
func animate_visual(duration: float) -> void:
	var base_alpha: float = colour.a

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
			base_alpha,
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


## Advances the sprite rotation for one frame, honouring rotation_curve.
func update_rotation(delta: float, progress: float) -> void:
	var rotation_multiplier: float = 1.0
	if rotation_curve:
		rotation_multiplier = rotation_curve.sample(progress)

	visual_sprite.rotation += deg_to_rad(
		rotation_speed * rotation_multiplier * delta
	)
