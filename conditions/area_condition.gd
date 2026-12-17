extends Condition
class_name AreaCondition

@export var applied_condition: Condition
@export var trigger: Enums.AreaConditionTrigger
@export var area_follows_target: bool = false
@export var tile_attached_visual_config: AttachedVisualConfig = null

@export_storage var uid: int
@export_storage var affected_tiles: Array[Vector4i] = []
@export_storage var linked_conditions: Array = []
@export_storage var affected_entities_uids_to_conditions: Dictionary[int, Condition] = {}

@export_storage var is_finalized: bool = false

@export_storage var area_spread: int = 0
@export_storage var area_LOS: bool = false

var affected_entities: Array[Entity] = []


func get_references_from_uids() -> void:
	if affected_entities.is_empty():
		for entity_uid in affected_entities_uids_to_conditions.keys():
			affected_entities.append(Global.state_manager.get_creature_by_uid(entity_uid))


func re_setup() -> void:
	get_references_from_uids()
	setup_signals()
	apply_vfx()
	apply_tile_vfx(affected_tiles)
	SignalBus.event.connect(handle_area_exit)


func apply_tile_vfx(tiles: Array[Vector4i]) -> void:
	if tile_attached_visual_config:
		
		var specific_hit_effect = Library.get_scene("attached_visual_effect")
		var ctx: ActivityContext = ActivityContext.new()
		
		for tile in tiles:
			var tile_attached_visual_instance = specific_hit_effect.duplicate()
			#var tile_map_layer: TileMapLayer = Global.map_manager.get_map_layer_from_layer_id(tile.z, map_id: String)
			var tile_map_layer: TileMapLayer = Global.world_manager.current_tile_map_layer
			tile_map_layer.add_child(tile_attached_visual_instance)
			
			tile_attached_visual_instance.global_position = Vector2(tile.x, tile.y)
			tile_attached_visual_instance.configure(tile_attached_visual_config)
			var pixel_pos: Vector2 = Global.world_manager.tile_to_pixels(tile)
			tile_attached_visual_instance.start(pixel_pos, ctx, tile)
			vfx_instances.append(tile_attached_visual_instance)



func initialize(ctx: Context) -> void:
	#print("INITIALIZE: ", get_instance_id(), " UID: ", uid)
	self.user = ctx.user
	if user is Creature:
		self.user_uid = user.data.uid
	self.target = ctx.target
	ctx.condition = self
	if ctx is ActivityContext:
		self.spell_rank = ctx.spell_rank
		if ctx.concentration:
			ctx.concentration.register_condition(self)

		if area_follows_target:
			area_spread = ctx.activity.spread
			area_LOS = ctx.activity.spread_requires_LOS
			target.data.following_area_conditions.append(self)

	start_time = Global.time_manager.get_total_seconds()
	if duration > 0:
		end_time = start_time + duration
		SignalBus.time_changed.connect(handle_time)
	SignalBus.event.connect(handle_area_exit)

	get_references_from_uids()


func finalize():
	if is_finalized:
		return

	is_finalized = true
	
	if affected_tiles.is_empty():
		return

	apply_vfx()


func register_linked_condition(condition: Condition):
	if not linked_conditions.has(condition):
		linked_conditions.append(condition)


func apply_to_entity(entity: Entity):

	if affected_entities.has(entity):
		return

	var ctx = Context.new()
	ctx.user = self.user
	ctx.target = entity
	ctx.condition = applied_condition

	if entity is Creature:
		var instance: Condition
		if not ctx.target.has_condition(applied_condition.id):
			instance = ctx.target.toggle_condition(ctx)
			linked_conditions.append(instance)
			instance.freeze()
			
			affected_entities.append(entity)
			var entity_uid: int = entity.get_uid()
			affected_entities_uids_to_conditions[entity_uid] = instance
			#print("APPLY")
			#print("AreaCondition instance: ", get_instance_id())
			#print("AreaCondition UID: ", uid)
			#print("Dictionary: ", affected_entities_uids_to_conditions)


func remove_from_entity(entity):
	if not affected_entities.has(entity):
		return
	
	var ctx = Context.new()
	ctx.user = self.user
	ctx.target = entity
	ctx.condition = applied_condition
	if ctx.target.has_condition(applied_condition.id):
		ctx.target.toggle_condition(ctx)
	
	affected_entities.erase(entity)
	var entity_uid: int = entity.get_uid()
	affected_entities_uids_to_conditions.erase(entity_uid)


func handle_area_exit(reaction_event: ReactionEvent):
	var event_entity: Entity = reaction_event.context.user
	if affected_entities.has(event_entity):
		var pos = event_entity.get_coords()
		if pos not in affected_tiles:
			if applied_condition.duration == -1:
				remove_from_entity(event_entity)
			else:
				var entity_uid: int = event_entity.get_uid()
				affected_entities_uids_to_conditions[entity_uid].unfreeze()
	
	# The event entity is in control of this area condition
	if area_follows_target and target == event_entity: 
		for entity in affected_entities:
			var entity_pos: Vector4i = entity.get_coords()
			if entity_pos not in affected_tiles:
				if applied_condition.duration == -1:
					remove_from_entity(entity)
				else:
					var entity_uid: int = entity.get_uid()
					affected_entities_uids_to_conditions[entity_uid].unfreeze()


func clear_tiles():
	var wm = Global.world_manager
	for i in range(affected_tiles.size() - 1, -1, -1):
		var tile = affected_tiles[i]
		var layer_tile = Vector2i(tile.x, tile.y)
		for element in wm.layers[tile.w][tile.z]["contents"][layer_tile]:
			if element is AreaCondition and element.id == self.id:
				wm.layers[tile.w][tile.z]["contents"][layer_tile].erase(element)
				break
		affected_tiles.remove_at(i)


func move_area(reaction_event: ReactionEvent) -> void:
	#var old_pos: Vector4i = reaction_event.context.origin
	var new_pos: Vector4i = reaction_event.context.target
	var new_tiles: Array[Vector4i] = WorldMath.get_burst_tiles(new_pos, area_spread, area_LOS)
	clear_tiles()
	for tile in new_tiles:
		add_tile(tile)


func add_tile(pos: Vector4i) -> void:
	print("ADD TILE: ", get_instance_id(), " UID: ", uid)
	var wm = Global.world_manager
	var layer_pos = Vector2i(pos.x, pos.y)
	if not wm.layers[pos.w][pos.z]["contents"].has(layer_pos):
		wm.layers[pos.w][pos.z]["contents"][layer_pos] = []
	wm.layers[pos.w][pos.z]["contents"][layer_pos].append(self)

	affected_tiles.append(pos)
	var entity_on_tile = wm.get_entity_at_pos(pos)
	wm.handle_tile_conditions(pos, entity_on_tile)


func dispose():
	#print("DISPOSE")
	#print("AreaCondition instance: ", get_instance_id())
	#print("AreaCondition UID: ", uid)
	#print("Dictionary: ", affected_entities_uids_to_conditions)
	destroy_children()
	clear_vfx()
	clear_tiles()
	for entity in affected_entities:
		remove_from_entity(entity)
	affected_entities.clear()
	if area_follows_target:
		target.data.following_area_conditions.erase(self)
