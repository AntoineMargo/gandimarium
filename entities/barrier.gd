extends Resource
class_name Barrier

@export var id: String = "default"
@export var priority: int = 1
@export var direction: Enums.BarrierDirection =  Enums.BarrierDirection.INBOUND
@export var durability: int = 1
@export var durability_type: Enums.BarrierDurabilityType = Enums.BarrierDurabilityType.HP_BLOCKING
@export var wanted_tags: Array[Enums.ActivityTag] = []
@export var unwanted_tags: Array[Enums.ActivityTag] = []

var parent_creature: Creature = null
var parent_condition: Condition
var original_target = null


func verify_intersection(ctx: ActivityContext) -> bool:
	if ctx.distance > 0:
		return true
	return false


func verify_direction(ctx: ActivityContext) -> bool:
	if direction == Enums.BarrierDirection.BOTH:
		return true
	if ctx.target == parent_creature:
		if direction == Enums.BarrierDirection.INBOUND:
			return true
	elif ctx.user == parent_creature:
		if direction == Enums.BarrierDirection.OUTBOUND:
			return true
	return false


func has_unwanted_tag(activity_tags: Array[Enums.ActivityTag]) -> bool:
	for unwanted_tag in unwanted_tags:
		for tag in activity_tags:
			if unwanted_tag == tag:
				return true

	return false


func has_all_wanted_tags(activity_tags: Array[Enums.ActivityTag]) -> bool:
	for tag in wanted_tags:
		if tag not in activity_tags:
			return false

	return true


func verify_tags(ctx: ActivityContext) -> bool:
	var activity_tags: Array[Enums.ActivityTag] = ctx.activity.tags

	if has_unwanted_tag(activity_tags):
		return false
	if not has_all_wanted_tags(activity_tags):
		return false

	return true


func verify_applicability(ctx: ActivityContext) -> bool:
	if !verify_intersection(ctx):
		return false
	if !verify_direction(ctx):
		return false
	if !verify_tags(ctx):
		return false
	return true


func handle_activity(ctx: ActivityContext) -> bool:
	original_target = null
	if verify_applicability(ctx):
		original_target = ctx.target
		ctx.target = self
		return true
	else:
		return false


func gather_info() -> void:
	var info: String = "Durability: %d" % [durability]
	parent_condition.information = info
	parent_condition.send_info()


func take_damage(damage: int, resistance: Enums.Resistance):
	var final_damage = damage
	if final_damage <= 0:
		final_damage = 0
		return
	else:
		if durability_type == Enums.BarrierDurabilityType.CHARGES:
			durability -= 1
			SignalBus.message.emit("%s absorbed %d damage for %s!" % [parent_condition.name, final_damage, original_target.data.name])
		else:
			durability -= final_damage
			var remaining_damage: int = abs(final_damage)
			if durability <= 0:
				SignalBus.message.emit("%s took %d damage instead of %s!" % [parent_condition.name, (final_damage - remaining_damage), original_target.data.name])
				if durability_type == Enums.BarrierDurabilityType.HP_NON_BLOCKING:
					original_target.take_damage(remaining_damage, resistance)
			else:
				SignalBus.message.emit("%s took %d damage instead of %s!" % [parent_condition.name, final_damage, original_target.data.name])
	if durability <= 0:
		parent_condition.dispose()
	else:
		gather_info()


func destroy() -> void:
	if parent_creature and parent_creature.has_method("remove_barrier"):
			parent_creature.remove_barrier(self)

#func setup -> void:
	#pass
