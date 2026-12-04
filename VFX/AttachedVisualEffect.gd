extends Node2D
class_name AttachedVisualEffect

# Config

var id: String

var sprite_scale: float = 1.0
var offset: Vector2 = Vector2(0.0, 0.0)
var colour: Color = Color(1.0, 1.0, 1.0, 1.0)
var duration: float = 1.0

var growth_curve: Curve = null
var scale_growth_per_second: float = 0.0
var fade_in_time: float = 0.0
var fade_out_time: float = 0.0

var random_rotation: bool = false
var initial_rotation: float = 0.0
var rotation_speed: float = 0.0
var rotation_curve: Curve

#var target_tile: Vector3i
var activity_context: ActivityContext
var default_anim: bool = false

# Runtime

@onready var visual_sprite: AnimatedSprite2D = $AnimatedSprite2D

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

		#if config.shader_texture:
			#shader_material.set_shader_parameter("Texture", config.shader_texture)

		visual_sprite.material = shader_material

	setup_particles(config)


func setup_particles(hit_effect_config: VisualConfig) -> void:
	for config in hit_effect_config.particles:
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
		emitter.emitting = true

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


func detach_particles() -> void:
	for child in get_children():
		if child is Timer and child.name == "ParticleEmissionTimer":
			child.stop()
			child.queue_free()

		elif child is GPUParticles2D:
			child.emitting = false
			child.reparent(Global.game_session, true)
			get_tree().create_timer(child.lifetime).timeout.connect(child.queue_free)


func play_default_animation(layer_coords: Vector2i) -> void:
	var wm = Global.world_manager
	if colour:
		wm.flash_tile_overlay(layer_coords, colour)
	else:
		var flash_colour: Color = Color(0.957, 0.459, 0.212, 1.0)
		wm.flash_tile_overlay(layer_coords, flash_colour)


func start(pos: Vector2, ctx: ActivityContext = null, tile: Vector3i = Vector3i(-1, -1, -1)) -> void:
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

	animate_visual()


func animate_visual() -> void:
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

	var rotation_multiplier: float = 1.0
	if rotation_curve:
		rotation_multiplier = rotation_curve.sample(progress)

	visual_sprite.rotation += deg_to_rad(
		rotation_speed * rotation_multiplier * delta
	)

	if elapsed_time >= duration:
		finish()


#@export var colour: Color = Color(0.957, 0.459, 0.212, 1.0)
#
#var context: ActivityContext
#
#func configure(config: Dictionary) -> void:
	#if config.has("colour"):
		#colour = config["colour"]
#
#func apply() -> void:
	#var wm = Global.world_manager
	##var centre_tile = context.target
	#
	#var tiles: Array[Vector3i] = context.affected_tiles
	#for tile in tiles:
		#var layer_tile: Vector2i = Vector2i(tile.x, tile.y)
		#wm.flash_tile_overlay(layer_tile, colour)
#
#
## Called when the node enters the scene tree for the first time.
#func _ready() -> void:
	#apply()
#
#
## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(_delta: float) -> void:
	#pass
