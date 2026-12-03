extends Resource
class_name Condition

signal ended
signal info

# === Definition ===

@export var name: String = "placeholder"
@export var id: String = "placeholder"
@export var description: String = "This is a placeholder description."
@export var icon: Texture2D
## Survives entity's stats rebuild; not for anything spawned (items, props, creatures).
@export var persistent: bool = true
## Re-apply effects on each stats rebuilding (every time a Condition is added or removed for instance).
@export var re_apply_effects: bool = true
@export var apply_effects_at_intervals: bool = false
@export var filters: Array[Filter] = []
@export var effects: Array[Effect] = []
@export var triggers: Array[Trigger] = []
@export var end_requirements: Array[ConditionEndRequirement] = []
@export var supplanted: Array[Condition] = []
@export var duration: int = -1 # in seconds
#@export var toggle: bool = false
@export var is_visible: bool = true
@export var generate_semi_unique_id: bool = false
## AI should re-plan if this Condition is acquired during their turn.
@export var plan_disrupting: bool = false

@export var static_visual_configs: Array[AttachedVisualConfig] = []
@export var shader_effects: Array[ShaderEffect]
#@export var vfx_scenes: Array[PackedScene] # to be removed.

# === Runtime ===

var visual_effect_scene: PackedScene = preload("res://VFX/AttachedVisualEffect.tscn")
var vfx_instances: Array[Node] = []

var user = null
var target = null
var information: String = ""

@export var linked_items: Array[ItemContainer] = []
@export_storage var linked_props: Array[Prop] = []
@export_storage var linked_creatures: Array[Creature] = []
@export_storage var linked_maps: Array[MapData] = []
@export_storage var linked_modifiers: Array[Modifier] = []
@export_storage var linked_activities: Array[ActivityContainer] = []
@export_storage var linked_barriers: Array[Barrier] = []

@export_storage var user_uid: int = 0
@export_storage var target_uid: int = 0
@export_storage var tile_spawned_on: Vector3i = Vector3i(0, 0, 0)
@export_storage var spell_rank: int = 0
@export_storage var sources: Dictionary[String, int] = {}
#@export_storage var info = {}

@export_storage var frozen: bool = false
@export_storage var start_time: int
@export_storage var end_time: int
@export_storage var remaining_time: int


func re_setup() -> void:
	if !user:
		user = Global.state_manager.get_creature_by_uid(user_uid)
	if !target:
		target = Global.state_manager.get_creature_by_uid(target_uid)
	
	setup_signals()
	apply_vfx()
	#send_info()


func setup_signals() -> void:
	if duration > 0 or apply_effects_at_intervals:
		if duration > 0:
			end_time = start_time + duration
		SignalBus.time_changed.connect(handle_time)


func send_info() -> void:
	if information:
		info.emit(information)
	#var info: String = "Information!"



func apply_vfx() -> void:
	clear_vfx()
	
	if static_visual_configs.is_empty():
		return
	
	for config in static_visual_configs:
		if target and target.vfx_container:
			var vfx = visual_effect_scene.instantiate()
			vfx_instances.append(vfx)
			target.vfx_container.add_child(vfx)
			vfx.configure(config)
			var pos: Vector2 = target.vfx_container.global_position
			vfx.start(pos + config.offset)


func clear_vfx() -> void:
	for vfx_instance in vfx_instances:
		if is_instance_valid(vfx_instance):
			vfx_instance.queue_free()
			vfx_instance = null
	
	vfx_instances.clear()


func is_active() -> bool:
	return not sources.is_empty()


func initialize(ctx: Context) -> void:
	if ctx.condition_recipient:
		self.target = ctx.condition_recipient
		self.target_uid = ctx.condition_recipient.data.uid
	else:
		self.target = ctx.target
		self.target_uid = target.data.uid
	self.user = ctx.user
	if generate_semi_unique_id:
		id = make_semi_unique_id(id, ctx.condition_recipient)
	if user is Creature:
		self.user_uid = user.data.uid

	ctx.condition = self
	if ctx is ActivityContext:
		self.spell_rank = ctx.spell_rank
		if ctx.concentration:
			ctx.concentration.register_condition(self)

	apply_effects(ctx)
	apply_vfx()

	#for end_requirement in end_requirements:
		#end_requirement.setup(self)
	for i in end_requirements.size():
		var requirement: ConditionEndRequirement = end_requirements[i].duplicate(true)
		end_requirements[i] = requirement
		requirement.setup(self)
	start_time = Global.time_manager.get_total_seconds()
	#if duration > 0 or apply_effects_at_intervals:
		#if duration > 0:
			#end_time = start_time + duration
		#SignalBus.time_changed.connect(handle_time)
	
	setup_signals()
	#send_info()
	
	if plan_disrupting:
		target.interrupted = true
	
	target.rebuild_shader()


func apply_effects(ctx: Context = null) -> void:
	if not user and user_uid:
		user = Global.state_manager.get_creature_by_uid(user_uid)
	if not target and target_uid:
		target = Global.state_manager.get_creature_by_uid(target_uid)
		
	if not ctx:
		ctx = Context.new()
		ctx.user = user
		ctx.target = target
		if user:
			ctx.origin = user.get_coords()

		ctx.condition = self
	for filter in filters:
		if filter is Filter:
			if not filter.is_satisfied(ctx):
				dispose()
				return
	for effect in effects:
		if effect.has_method("apply_context"):
			effect.apply_context(ctx)
		else:
			effect.apply(self, ctx.target)


#func verify_expired(_days, _hours, _minutes, _seconds):
	#if frozen:
		#return
#
	#if Global.time_manager.get_total_seconds() >= end_time:
		#dispose()


func handle_time(_days, _hours, _minutes, _seconds) -> void:
	if apply_effects_at_intervals and not Global.crisis_manager.crisis_mode:
		apply_effects()
		if target == Global.selected_char:
			SignalBus.update_all_character_ui.emit()
	
	if frozen:
		return

	var current_time: int = Global.time_manager.get_total_seconds()

	if duration > 0 and current_time >= end_time:
		dispose()
		return


func request_cancel() -> void:
	ended.emit()
	dispose()


func freeze():
	if frozen:
		return
	
	frozen = true
	var current_time = Global.time_manager.get_total_seconds()
	remaining_time = end_time - current_time


func unfreeze():
	if not frozen:
		return
	
	var current_time = Global.time_manager.get_total_seconds()
	if end_time - current_time != remaining_time:
		end_time = current_time + remaining_time
	frozen = false


func make_semi_unique_id(base_id: String, entity) -> String:
	var i: int = 1
	var candidate: String = base_id

	while entity.has_condition(candidate):
		candidate = "%s_%d" % [base_id, i]
		i += 1
	return candidate


func dispose():
	if duration > 0 or apply_effects_at_intervals:
		if SignalBus.time_changed.is_connected(handle_time):
			SignalBus.time_changed.disconnect(handle_time)

	if plan_disrupting:
		target.interrupted = true

	if target_uid:
		target = Global.state_manager.get_creature_by_uid(target_uid)
	target.remove_condition(self)
	destroy_children()
	clear_vfx()
	ended.emit()

	if Global.selected_char == target:
		SignalBus.update_all_character_ui.emit()


func destroy_children():
	for i in range(linked_items.size() - 1, -1, -1):
		linked_items[i].destroy()
	for i in range(linked_props.size() - 1, -1, -1):
		linked_props[i].destroy_self()
	for i in range(linked_creatures.size() - 1, -1, -1):
		linked_creatures[i].destroy_self()
	for i in range(linked_modifiers.size() - 1, -1, -1):
		linked_modifiers[i].destroy()
	for i in range(linked_activities.size() - 1, -1, -1):
		linked_activities[i].destroy(target)
	for i in range(linked_barriers.size() - 1, -1, -1):
		linked_barriers[i].destroy()
	for i in range(linked_maps.size() - 1, -1, -1):
		linked_maps[i].destroy_self()
		#Global.map_manager.remove_map(linked_maps[i].id)


func add_source(identifier: String):
	if not sources.has(identifier):
		sources[identifier] = 1
	else:
		sources[identifier] += 1


func remove_source(identifier: String) -> void:
	if not sources.has(identifier):
		push_warning("Tried to remove unknown source: " + identifier)
		return

	sources[identifier] -= 1

	if sources[identifier] <= 0:
		sources.erase(identifier)
	if sources.is_empty():
		dispose()


func has_source(identifier: String) -> bool:
	return sources.has(identifier)


func has_sources() -> bool:
	return not sources.is_empty()
