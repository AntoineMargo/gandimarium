extends Resource
class_name ActivityVariant

@export var activity: Activity
@export var modifiers: Array[Modifier] = []
@export var ai_hint: AIHint


func pre_execute(user) -> Activity:
	var instance: Activity = null
	if activity is DerivedActivity:
		instance = activity.pre_execute(user)
	else:
		instance = activity.duplicate(true)

	var instance_modifiers = instance.modifiers
	instance.user = user

	if activity.weapon:
		instance.weapon = activity.weapon

	for modifier in user.data.activity_modifiers:
		instance.add_modifier(modifier)
		#instance_modifiers.append(modifier)
	
	for modifier in modifiers:
		instance.add_modifier(modifier)
		#instance_modifiers.append(modifier)
	
	var pre_ctx = instance._build_context()
	if instance is TargetedActivity:
		instance.compute_reach() # Could be after pre_execution_bundle_modify()
	instance.pre_execution_bundle_modify(pre_ctx)
	
	if instance_modifiers:
		for i in range(instance_modifiers.size() - 1, -1, -1):
			if instance_modifiers[i] is EffectModifier:
				instance_modifiers.remove_at(i)
			elif instance_modifiers[i] is ValueModifier and instance_modifiers[i].stage == Enums.ActivityStage.PRE_EXECUTION:
				instance_modifiers.remove_at(i)

	return instance


func produce(user) -> Activity:
	var instance: Activity = activity.duplicate(true)
	
	#var instance_modifiers = instance.modifiers
	instance.user = user

	if activity.weapon:
		instance.weapon = activity.weapon

	for modifier in user.data.activity_modifiers:
		instance.add_modifier(modifier)
		#instance_modifiers.append(modifier)
	
	if modifiers:
		for modifier in modifiers:
			instance.add_modifier(modifier)
			#instance_modifiers.append(modifier)

	if instance is TargetedActivity:
		instance.compute_reach()

	return instance


func execute(user: Creature, targets: Array[Vector3i] = []) -> void:
	var instance = produce(user)
	if targets:
		instance.target_points.append_array(targets)

	instance.execute()


func _init(a: Activity = null, m: Array[Modifier] = []):
	self.activity = a
	self.modifiers.append_array(m)
	# No AI hint...
