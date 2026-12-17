extends Resource
class_name Activity

@export var name: String = "placeholder"
@export var id: String = "placeholder"
@export var description: String = "This is a placeholder description."
@export var icon: Texture2D
@export var tags: Array[Enums.ActivityTag] = []
@export var AP_cost: int = 1
## Leave PP_cost at -1 for spells; it indicates to the program that it needs to be replaced with a rank appropriate cost.
@export var PP_cost: int = -1

@export var EP_cost: int = 0
@export var requires_concentration: bool = false
## By default, concentration reserves the PP_cost. Turn this to true in order to disable.
@export var concentration_PP_not_reserved: bool = false
@export var reach_requires_LOS: bool = true
@export var spread_requires_LOS: bool = true
@export var attacking_aptitude: Enums.Aptitude = Enums.Aptitude.WILL
@export var defending_aptitude: Enums.Aptitude = Enums.Aptitude.WILL
@export var reach: int = 1
@export var spread: int = 0
@export var delay: int = 0

@export var modifiers: Array[Modifier] = []
@export var self_filters: Array[Filter] = []
@export var self_prior_effects: Array[Effect] = []
@export var self_per_target_effects: Array[Effect] = []
@export var self_final_effects: Array[Effect] = []

@export var target_filters: Array[Filter] = []
@export var target_effects: Array[Effect] = []
@export var targeting_type: Enums.Targeting = Enums.Targeting.ENTITIES
@export var affected_type: Enums.Affected = Enums.Affected.ENTITIES
@export var shape: Enums.Shape = Enums.Shape.BURST
#@export var area_follows_target: bool = false

#@export var barrier_interaction: Enums.BarrierInteraction = Enums.BarrierInteraction.IGNORE
@export var can_only_hit_once: bool = true

@export var cast_effect_config: AttachedVisualConfig = null
@export var general_hit_effect_config: AttachedVisualConfig = null
@export var specific_hit_effect_config: AttachedVisualConfig = null
## Resorts to default tile flashing anim if there is no general_hit_effect_config set up.
@export var resort_to_default_anim: bool = false

@export var requires_crisis: bool = false
@export var requires_roll: bool = true
## This activity will not be visible in the player's interface.
@export var is_invisible: bool = false
@export var triggers_reaction: bool = true
#@export var is_spell: bool = false

@export var per_round_drain: bool = false
## This activity builds a condition on its target(s).
@export var builds_condition: bool = false
## This activity is meant to toggle on and off a condition.
@export var condition_toggle: bool = false

@export_group("Default Ranked System")
## Used by item and aspect abilities.
@export var uses_default_ranked_system: bool = false
## For items and aspects whose rank is not locked.
@export var rank_can_be_augmented: bool = false
## Default (free) rank for item and aspect abilities.
@export_range(1, 12) var default_rank: int = 1

var user = null
var user_pos: Vector4i
var concentration: Concentration = null
var weapon: ItemContainer = null
var condition_id: String = ""

var target_points: Array[Vector4i] = []
var target_entities: Array = []

var imported_context: ActivityContext = null


func play_default_hit_effect(affected_tiles: Array[Vector4i]) -> void:
	var wm = Global.world_manager
	for tile in affected_tiles:
		var layer_coords: Vector2i = Vector2i(tile.x, tile.y)
		var flash_colour: Color = Color(0.0, 0.753, 0.221, 1.0)
		wm.flash_tile_overlay(layer_coords, flash_colour)


func play_general_hit_effect(ctx: ActivityContext) -> void:
	var pos: Vector2 = Global.world_manager.tile_to_pixels(ctx.target)
	
	var visual_effect = Library.get_scene("attached_visual_effect")
	if visual_effect.has_method("configure"):
		Global.game_session.add_child(visual_effect)
		visual_effect.configure(general_hit_effect_config)
		visual_effect.start(pos)


func play_specific_hit_effect(ctx: ActivityContext) -> void:
	var affected_tiles: Array[Vector4i] = ctx.affected_tiles
	if affected_tiles.is_empty():
		return

	var base_effect = Library.get_scene("attached_visual_effect")
	# PROBLEM: Configuring animations seemingly requires being in the tree already...
	base_effect.configure(specific_hit_effect_config)
	base_effect.context = ctx

	for tile in affected_tiles:
		var visual_effect = base_effect.duplicate()
		var pixel_pos: Vector2 = Global.world_manager.tile_to_pixels(tile)

		visual_effect.global_position = pixel_pos
		Global.game_session.add_child(visual_effect)


func _setup_concentration():
	if requires_concentration:
		concentration = Concentration.new()
		concentration.setup(self, per_round_drain)


func _finalize_concentration(_context: ActivityContext):
	if requires_concentration:
		if concentration.linked_conditions.size() > 0:
			user.add_concentration(concentration)
			concentration.finalize_setup(PP_cost)
			
		else:
			concentration.cancel()


func calculate_distance(ctx: ActivityContext):
	ctx.distance = WorldMath.dist_sq_weighted_3d(ctx.user_pos, ctx.target_pos)


func _build_shared_context():
	var shared_ctx = SharedContext.new()
	return shared_ctx


func _import_context():
	if imported_context:
		user = imported_context.user
		user_pos = imported_context.user_pos
		if imported_context.concentration:
			concentration = imported_context.concentration


func _build_context(shared_ctx: SharedContext = null, target_pos: Vector4i = Vector4i(-1, -1, -1, -1), already_hit = null) -> ActivityContext:
	var ctx = ActivityContext.new()
	if shared_ctx:
		ctx.shared_context = shared_ctx
	ctx.activity = self
	ctx.id = id
	ctx.user = user
	ctx.user_pos = user.get_coords()

	if target_pos != Vector4i(-1, -1, -1, -1):
		ctx.target_pos = target_pos
		ctx.target = Global.world_manager.get_entity_at_pos(target_pos)

	ctx.already_hit = already_hit

	ctx.spell_rank = user.get_final_stat("current_spell_rank")
	ctx.concentration = concentration

	if ctx.target is Creature or ctx.target is Prop:
		ctx.tile_spawned_on = ctx.target.get_coords()

	ctx.user_stat = user.get_aptitude(attacking_aptitude)
	if ctx.target is Creature:
		ctx.target_stat = ctx.target.get_aptitude(defending_aptitude)
	else:
		ctx.target_stat = 0

	return ctx


func modify_value(value, value_type: Enums.ValueType, ctx: Context, stage: Enums.ActivityStage):
	for modifier in modifiers:
		if modifier is not ValueModifier:
			continue

		if not modifier.matches(value_type, stage):
			continue

		if not modifier.applies(ctx):
			continue

		value = modifier.modify(value, ctx)
	
	return value


func compute_reach() -> bool:
	if has_tag(Enums.ActivityTag.RANGED) or has_tag(Enums.ActivityTag.SPELL):
		var acuity = user.data.attributes.get_attribute(Enums.Attribute.ACUITY)
		reach *= acuity
		return true
	return false


func add_modifier(modifier: Modifier):
	modifiers.append(modifier)


func apply_effect_modifiers():
	for modifier in modifiers:
		if modifier is EffectModifier:
			modifier.modify(self)


func apply_filter_modifiers():
	for modifier in modifiers:
		if modifier is FilterModifier:
			modifier.modify(self)


func apply_misc_modifiers(ctx: Context):
	for modifier in modifiers:
		if modifier is SpellCostModifier:
			PP_cost = modifier.modify(PP_cost, ctx)
			return


func pre_execution_bundle_modify(ctx: Context):
	apply_filter_modifiers() # Apply modifiers that add filters to the activity.
	apply_effect_modifiers() # Apply modifiers that add effects to the activity.
	
	apply_misc_modifiers(ctx)

	AP_cost = modify_value(AP_cost, Enums.ValueType.AP_COST, ctx, Enums.ActivityStage.PRE_EXECUTION)
	PP_cost = modify_value(PP_cost, Enums.ValueType.PP_COST, ctx, Enums.ActivityStage.PRE_EXECUTION)
	EP_cost = modify_value(EP_cost, Enums.ValueType.EP_COST, ctx, Enums.ActivityStage.PRE_EXECUTION)
	
	attacking_aptitude = modify_value(attacking_aptitude, Enums.ValueType.ATTACKING_APTITUDE, ctx, Enums.ActivityStage.PRE_EXECUTION)
	defending_aptitude = modify_value(defending_aptitude, Enums.ValueType.DEFENDING_APTITUDE, ctx, Enums.ActivityStage.PRE_EXECUTION)
	
	reach = modify_value(reach, Enums.ValueType.REACH, ctx, Enums.ActivityStage.PRE_EXECUTION)
	spread = modify_value(spread, Enums.ValueType.SPREAD, ctx, Enums.ActivityStage.PRE_EXECUTION)
	delay = modify_value(delay, Enums.ValueType.DELAY, ctx, Enums.ActivityStage.PRE_EXECUTION)
	
	reach_requires_LOS = modify_value(reach_requires_LOS, Enums.ValueType.REACH_LOS, ctx, Enums.ActivityStage.PRE_EXECUTION)
	spread_requires_LOS = modify_value(spread_requires_LOS, Enums.ValueType.SPREAD_LOS, ctx, Enums.ActivityStage.PRE_EXECUTION)
	can_only_hit_once = modify_value(can_only_hit_once, Enums.ValueType.CAN_ONLY_HIT_ONCE, ctx, Enums.ActivityStage.PRE_EXECUTION)
	triggers_reaction = modify_value(triggers_reaction, Enums.ValueType.TRIGGERS_REACTION, ctx, Enums.ActivityStage.PRE_EXECUTION)
	
	shape = modify_value(shape, Enums.ValueType.SHAPE, ctx, Enums.ActivityStage.PRE_EXECUTION)
	user_pos = modify_value(user_pos, Enums.ValueType.ORIGIN, ctx, Enums.ActivityStage.PRE_EXECUTION)
	weapon = modify_value(weapon, Enums.ValueType.WEAPON, ctx, Enums.ActivityStage.PRE_EXECUTION)


func pre_roll_bundle_modify(ctx: ActivityContext):
	ctx.user_roll = modify_value(ctx.user_roll, Enums.ValueType.USER_ROLL, ctx, Enums.ActivityStage.PRE_ROLL)
	ctx.target_roll = modify_value(ctx.target_roll, Enums.ValueType.TARGET_ROLL, ctx, Enums.ActivityStage.PRE_ROLL)


func post_roll_bundle_modify(ctx: ActivityContext):
	ctx.user_roll = modify_value(ctx.user_roll, Enums.ValueType.USER_ROLL, ctx, Enums.ActivityStage.POST_ROLL)
	ctx.target_roll = modify_value(ctx.target_roll, Enums.ValueType.TARGET_ROLL, ctx, Enums.ActivityStage.POST_ROLL)


func post_resolution_bundle_modify(ctx: ActivityContext):
	ctx.result = modify_value(ctx.result, Enums.ValueType.RESULT_ROLL, ctx, Enums.ActivityStage.POST_RESOLUTION)
	ctx.degree = modify_value(ctx.degree, Enums.ValueType.DEGREE, ctx, Enums.ActivityStage.POST_RESOLUTION)
	
	if has_tag(Enums.ActivityTag.SPELL):
		ctx.spell_rank = modify_value(ctx.spell_rank, Enums.ValueType.SPELL_RANK, ctx, Enums.ActivityStage.POST_RESOLUTION)


func _roll(ctx):
	ctx.user_roll = BasicMath.standard_roll()
	ctx.target_roll = BasicMath.standard_roll()


func _resolve(ctx):
	if imported_context and imported_context.reuse_resolution:
		ctx.result = imported_context.result
		ctx.degree = imported_context.degree
	else:
		if ctx.target is Prop:
			ctx.degree = 2
		if ctx.target is Creature:
			ctx.result = BasicMath.make_opposed_check(ctx.user_stat, ctx.user_roll, ctx.target_stat, ctx.target_roll)
			ctx.degree = BasicMath.determine_degree_success(ctx.result)
			SignalBus.message.emit(
				"%s rolled %d against %s's %d." % [ctx.user.data.name, ctx.user_stat+ctx.user_roll, ctx.target.data.name, ctx.target_stat+ctx.target_roll])


func _has_enough_ap_and_pp(ctx):
	if not ctx.user.has_enough_ap(AP_cost):
		return false
	if not ctx.user.has_enough_pp(PP_cost):
		return false
	return true


func _consume_ap(ctx):
	ctx.user.consume_ap(AP_cost)


func _consume_pp(ctx):
	if PP_cost < 0:
		return
	ctx.user.consume_pp(PP_cost)
	if requires_concentration and not concentration_PP_not_reserved:
		ctx.user.reserve_pp(PP_cost)


func _get_spell_cost(ctx: ActivityContext) -> void:
	if has_tag(Enums.ActivityTag.SPELL) and PP_cost == -1:
		PP_cost = ctx.user.get_spell_cost(ctx.spell_rank)


func execute() -> void:
	pass


func can_execute() -> bool:
	for filter in self_filters:
		if filter is Filter:
			var ctx = _build_context(user)
			if not filter.is_satisfied(ctx):
				return false
	return true


func has_tag(tag: Enums.ActivityTag) -> bool:
	return tags.has(tag)


func process_barriers(ctx: ActivityContext) -> void:
	calculate_distance(ctx)
	
	if user and user.has_method("process_barriers"):
		if user.process_barriers(ctx):
			return
	
	var target = ctx.target
	if not target:
		return

	if target.has_method("process_barriers"):
		target.process_barriers(ctx)


func validate_condition_absence(entity) -> bool:
	if condition_id:
		if entity.get_condition_by_id(condition_id):
			return false
	return true


func is_valid_target_point(point: Vector4i, alt_user_pos: Vector4i = Vector4i(-1, -1, -1, -1)) -> bool:
	var source: Vector4i
	if alt_user_pos != Vector4i(-1, -1, -1, -1):
		source = alt_user_pos
	else:
		user_pos = user.get_coords()
		source = user_pos

	if not WorldMath.is_in_range(source, point, reach):
		return false

	if reach_requires_LOS and not WorldMath.has_line_of_sight_tile(source, point, false):
		return false

	return true


func remove_invalid_points(targets: Array[Vector4i]):
	for i in range(targets.size() - 1, -1, -1):
		if not is_valid_target_point(targets[i]):
			targets.remove_at(i)


func compute_affected_area(target_location: Vector4i) -> Array[Vector4i]:
	match shape:
		Enums.Shape.BURST:
			return WorldMath.get_burst_tiles(target_location, spread, spread_requires_LOS)
		Enums.Shape.CONE:
			return WorldMath.get_cone_tiles(user_pos, target_location, reach, spread, spread_requires_LOS)
		Enums.Shape.LINE:
			var tiles = WorldMath.get_line_tiles(user_pos, target_location, reach)
			tiles.pop_front()
			return tiles
	return WorldMath.get_burst_tiles(target_location, spread, spread_requires_LOS)


func get_condition_id() -> String:
	for effect in target_effects:
		if effect is AddConditionEffect:
			return effect.condition.id
	return ""
