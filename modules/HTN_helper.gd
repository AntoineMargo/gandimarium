class_name HTNHelper

const DIRS = [
	Vector4i(-1,0,0,0),
	Vector4i(1,0,0,0),
	Vector4i(0,-1,0,0),
	Vector4i(0,1,0,0),
]

static func enough_AP(entry: ActivityVariant, total_ap_cost: int, report: TacticalReport) -> bool:
	if entry.activity.AP_cost > (report.crisis.turn.starting_ap - total_ap_cost):
		return false
	return true

#static func enough_PP(activity: Activity, report: TacticalReport) -> bool:
	#if activity.PP_cost > report["remaining_PP"]:
		#return false
	#return true

#static func enough_EP(activity: Activity, report: TacticalReport) -> bool:
	#if activity.EP_cost > report["remaining_EP"]:
		#return false
	#return true


static func has_all_wanted_tags(wanted_act: WantedAct, entry: ActivityVariant) -> bool:
	var activity_tags = entry.ai_hint.act_tags
	var wanted_tags = wanted_act.wanted_tags

	for wanted_tag in wanted_tags:
		var activity_tag: ActTag = null 

		for tag in activity_tags:
			if wanted_tag.tag == tag.tag:
				activity_tag = tag
				break

		if not activity_tag:
			return false
		if activity_tag.value < wanted_tag.value:
			return false

	return true


static func has_unwanted_tag(wanted_act: WantedAct, entry: ActivityVariant) -> bool:
	var activity_tags = entry.ai_hint.act_tags
	var unwanted_tags = wanted_act.unwanted_tags

	for unwanted_tag in unwanted_tags:
		for tag in activity_tags:
			if unwanted_tag.tag == tag.tag and tag.value >= unwanted_tag.value:
				return true

	return false


static func calculate_overvalue(entry: ActivityVariant, wanted_act: WantedAct) -> float:
	var overvalue: float = 0
	
	var activity_tags = entry.ai_hint.act_tags
	var wanted_tags = wanted_act.wanted_tags
	var unwanted_tags = wanted_act.unwanted_tags

	for wanted_tag in wanted_tags:
		for tag in activity_tags:
			if wanted_tag.tag == tag.tag:
				var headroom: float = 100.0 - wanted_tag.value
				if headroom > 0.0:
					var excess_fraction: float = (tag.value - wanted_tag.value) / headroom
					overvalue += excess_fraction * wanted_tag.weight
				break

	for unwanted_tag in unwanted_tags:
		for tag in activity_tags:
			if unwanted_tag.tag == tag.tag:
				if unwanted_tag.value > 0.0:
					var safety_fraction: float = (unwanted_tag.value - tag.value) / unwanted_tag.value
					overvalue += safety_fraction * unwanted_tag.weight
				break

	return overvalue


static func choose_target(wanted_act: WantedAct, planned_act: PlannedAct, report: TacticalReport) -> void:
	var hint = planned_act.activity_variant.ai_hint
	match hint.targeting_type:
		Enums.Targeting.TILES:
			if wanted_act.requirement_to:
				var requirement_to = wanted_act.requirement_to
				for wanted_tag in wanted_act.wanted_tags:
					if wanted_tag.tag == Enums.ActivityTag.MOVEMENT:
						if not requirement_to.targets.is_empty():
							var origin = report.creature.get_coords()
							var target = requirement_to.targets[0]
							var wanted_distance: int = requirement_to.pre_executed.reach
							var current_distance: float = WorldMath.dist_weighted_3d(origin, target, 1)
							if wanted_distance > current_distance:
								var optimal_pos: Vector4i = find_optimal_pos_for_activity(origin, target, wanted_distance)
								planned_act.targets.append(optimal_pos)
								requirement_to.position = optimal_pos
							else:
								var path = Global.world_manager.path_to_target_adjacency(target, origin, wanted_distance)
								var in_range_tile: Vector4i = path[-1]
								planned_act.targets.append(in_range_tile)
								requirement_to.position = in_range_tile

		Enums.Targeting.ENTITIES, Enums.Targeting.CREATURES:
			match hint.category:
				Enums.ActivityCategory.HOSTILE:
					if report.crisis.closest_enemy:
						planned_act.targets.append(report.crisis.closest_enemy.get_coords())

				Enums.ActivityCategory.BENEFICIAL:
					if report.crisis.closest_ally:
						planned_act.targets.append(report.crisis.closest_ally.get_coords())
					else:
						planned_act.targets.append(report.creature.get_coords())


static func find_ideal_pos(origin_pos: Vector4i, target_pos: Vector4i, activity_reach: int) -> Vector4i:
	var current_distance = WorldMath.dist_weighted_3d(origin_pos, target_pos, 1)

	if current_distance <= activity_reach:
		return origin_pos
		
	var direction: Vector2 = Vector2(origin_pos.x - target_pos.x, origin_pos.y - target_pos.y).normalized()
	var ideal: Vector2 = Vector2(target_pos.x, target_pos.y) + direction * activity_reach

	return Vector4i(roundi(ideal.x), roundi(ideal.y), target_pos.z, target_pos.w)


static func flood_fill_to_optimal_pos(start_tile: Vector4i, target_tile: Vector4i, act_reach: int) -> Vector4i:

	var wm = Global.world_manager

	var queue: Array[Vector4i] = [start_tile]
	var visited: Dictionary[Vector4i, bool] = {}

	var forward: Vector2 = Vector2(start_tile.x - target_tile.x, start_tile.y - target_tile.y).normalized()

	#print("=== Flood fill ===")

	while !queue.is_empty():
		var current_tile = queue.pop_front()

		if visited.has(current_tile):
			continue

		visited[current_tile] = true

		#print("PROCESSING (%d, %d)" % [current_tile.x, current_tile.y])

		#var colour = Color(0.279, 0.923, 1.0, 1.0)
		#wm.flash_tile_overlay(Vector2i(current_tile.x, current_tile.y), colour)

		if not wm.get_tile_occupied(current_tile) \
		and WorldMath.line_of_sight_exists(current_tile, target_tile, true):
			#print("FOUND VALID POSITION: ", current_tile)
			return current_tile

		for dir in DIRS:
			var next_tile: Vector4i = current_tile + dir

			if visited.has(next_tile):
				#print("	New tile(%d, %d): already visited." % [next_tile.x, next_tile.y])
				continue

			# We don't search beyond the activity's range.
			if WorldMath.dist_weighted_3d(next_tile, target_tile, 1) > act_reach:
				#print("	New tile(%d, %d): out of range." % [next_tile.x, next_tile.y])
				continue

			# Don't search behind the target.
			var dir_to_next: Vector2 = Vector2(next_tile.x - target_tile.x, next_tile.y - target_tile.y).normalized()
			if forward.dot(dir_to_next) < 0.0:
				#print("	New tile(%d, %d): behind target." % [next_tile.x, next_tile.y])
				continue

			#print("	New tile(%d, %d): ACCEPTED." % [next_tile.x, next_tile.y])
			queue.append(next_tile)

	return Vector4i(-1, -1, -1, -1)

static func find_optimal_pos_for_activity(origin_pos: Vector4i, target_pos: Vector4i, activity_reach: int) -> Vector4i:
	var ideal_pos: Vector4i = find_ideal_pos(origin_pos, target_pos, activity_reach)
	var optimal_tile: Vector4i = flood_fill_to_optimal_pos(ideal_pos, target_pos, activity_reach)
	return optimal_tile
	

static func find_best_activity(wanted_act: WantedAct, total_ap_cost: int, report: TacticalReport) -> ActivityVariant:
	var entries = report.available_activities
	var best_entry: ActivityVariant = null
	var best_overvalue: float = 0.0
	var overvalue: float

	for entry in entries:
		if not entry.ai_hint:
			continue
		overvalue = 0.0
		
		if entry in report.crisis.buffs_used:
			continue
		if entry in report.crisis.debuffs_used:
			continue
		if has_unwanted_tag(wanted_act, entry):
			continue
		if not has_all_wanted_tags(wanted_act, entry):
			continue
		if not enough_AP(entry, total_ap_cost, report):
			continue
		#if not enough_PP(final_entry, report):
			#continue
		#if not enough_EP(final_entry, report):
			#continue

		overvalue = calculate_overvalue(entry, wanted_act)
		if overvalue >= best_overvalue:
			best_overvalue = overvalue
			best_entry = entry

	if best_entry == null:
		push_warning("Couldn't find any fitting activity!")
	return best_entry


static func update_positions(wanted_acts: Array[WantedAct], planned_acts: Array[PlannedAct], i: int) -> void:
	var wanted_act = wanted_acts[i]
	var planned_act = planned_acts[i]
	
	if planned_act.targets.is_empty():
		return
	
	var new_position: Vector4i = planned_act.targets[-1]
	
	i += 1
	while i < wanted_acts.size():
		wanted_act = wanted_acts[i]
		planned_act = planned_acts[i]
		
		planned_act.position = new_position
		
		if wanted_act.modifies_position:
			break
		
		i += 1


static func update_resource_costs(_wanted_act: WantedAct, planned_act: PlannedAct, report: TacticalReport) -> void:
	if not planned_act.pre_executed:
		return
	var activity: Activity = planned_act.pre_executed

	if activity.id == "act_move":
		var path = Global.world_manager.get_multi_level_path(planned_act.position, planned_act.targets[0], true)
		if path:
			var cost = Global.world_manager.calculate_path_cost_3D_simple(path)
			planned_act.MP_cost = cost
			
			var existing_mp: int = report.creature.get_stat("current_mp")
			var max_mp: int = report.creature.get_stat("max_mp")
			
			if cost <= existing_mp:
				planned_act.AP_cost = 0
			else:
				var missing_mp: float = cost - existing_mp
				planned_act.AP_cost = int(ceil(float(missing_mp) / max_mp))

			planned_act.PP_cost = activity.PP_cost
	else:
		planned_act.AP_cost = activity.AP_cost
		planned_act.PP_cost = activity.PP_cost

static func check_step_requirements(planned_acts: Array[PlannedAct], wanted_acts: Array[WantedAct], report: TacticalReport, i: int) -> bool:
	var all_clear: bool = true
	var activity: Activity = null
	
	var planned_act: PlannedAct = planned_acts[i]
	#var wanted_act: WantedAct = wanted_acts[i]
	
	if planned_act.pre_executed:
		activity = planned_act.pre_executed
	else:
		activity = planned_act.activity_variant.pre_execute(report.creature)

	var ctx = ActivityContext.new()
	ctx.activity = activity
	ctx.user = report.creature
	ctx.origin = planned_act.position
	ctx.target = planned_act.targets[0]

	if not WorldMath.activity_is_in_range(ctx):
		var new_wanted_act = WantedAct.new()
		new_wanted_act.requirement_to = planned_act
		var act_tag: ActTag = ActTag.new()
		act_tag.create(Enums.ActivityTag.MOVEMENT, 40)
		new_wanted_act.wanted_tags.append(act_tag)
		new_wanted_act.modifies_position = true
		wanted_acts.insert(i, new_wanted_act)
		planned_acts.insert(i, null)
		print("Inserting movement wanted_act at index %d" % [i])
		all_clear = false
		
	return all_clear


static func choose_optimal_attack_type(planned_act: PlannedAct, creature: Creature):
	var activity = planned_act.pre_executed
	if !activity or !activity.weapon:
		return

	var weapon_container: ItemContainer = creature.data.equipment.get_item(activity.weapon)
	if weapon_container == null:
		return

	var main_target = planned_act.targets[0]
	var entity = Global.world_manager.get_entity_at_pos(main_target)
	if entity is Creature:
		if entity.perceive_armour() is Armour:
			var variants: Dictionary = weapon_container.item.get_attack_variants(Enums.AttackCategory.STRIKE)
			for attack_type in Enums.AttackType.values():
				if variants.get(attack_type) == null:
					continue
				if attack_type == Enums.AttackType.PIERCE: # if activity's weapon has "pierce"
					weapon_container.selected_attacks[Enums.AttackCategory.STRIKE] = Enums.AttackType.PIERCE
				elif attack_type == Enums.AttackType.CRUSH: # if activity's weapon has "crush"
					weapon_container.selected_attacks[Enums.AttackCategory.STRIKE] = Enums.AttackType.CRUSH


static func generate_sequence(method: HTNMethod, report: TacticalReport) -> Array[PlannedAct]:
	var wanted_acts: Array[WantedAct] =  method.wanted_acts.duplicate()
	var planned_acts: Array[PlannedAct] = []
	var total_ap_cost: int = 0
	
	planned_acts.resize(wanted_acts.size())

	var i: int = 0
	while i < wanted_acts.size():
		var wanted_act = wanted_acts[i]
		var planned_act = planned_acts[i]
		
		if not planned_act:
			planned_act = PlannedAct.new()
			planned_acts[i] = planned_act
			planned_act.position = report.crisis.turn.starting_position
			if i > 0:
				var previous_planned_act: PlannedAct = planned_acts[i - 1]
				if previous_planned_act and previous_planned_act.position != Vector4i(-1, -1, -1, -1):
					planned_act.position = previous_planned_act.position
			planned_act.activity_variant = find_best_activity(wanted_act, total_ap_cost, report)
			if planned_act.activity_variant == null:
				if !wanted_act.optional and !report.crisis.turn.method_is_valid:
					return []
				i += 1
				continue
			
			planned_act.pre_executed = planned_act.activity_variant.pre_execute(report.creature)
			choose_target(wanted_act, planned_act, report)
			if wanted_act.modifies_position:
				update_positions(wanted_acts, planned_acts, i)
				
			choose_optimal_attack_type(planned_act, report.creature)
			update_resource_costs(wanted_act, planned_act, report)
			total_ap_cost += planned_act.AP_cost
			if !wanted_act.requirement_to and !wanted_act.optional:
				report.crisis.turn.method_is_valid = true
			if not check_step_requirements(planned_acts, wanted_acts, report, i):
				continue

		if i == (wanted_acts.size() - 1):
			if total_ap_cost < report.creature.get_stat("max_ap") and wanted_act.repeatable:
				wanted_acts.append(wanted_act.duplicate())
				planned_acts.append(null)
				print("Inserting repeatable wanted_act at index %d" % [i + 1])

		i += 1

	return planned_acts


static func utility_score_jitter(score: int, jitter_strength: int) -> int:
	score += randi_range(-jitter_strength, jitter_strength)
	score = clamp(score, 0, 100)
	return score


#static func generate_sequence(method: HTNMethod, report: TacticalReport) -> Array[PlannedAct]:
	#var wanted_acts: Array[WantedAct] =  method.wanted_acts.duplicate()
	#var planned_acts: Array[PlannedAct] = []
	#var total_ap_cost: int = 0
	#
	#planned_acts.resize(wanted_acts.size())
#
	#var i: int = 0
	#while i < wanted_acts.size():
		#var wanted_act = wanted_acts[i]
		#var planned_act = planned_acts[i]
		#
		#if not planned_act:
			#planned_act = PlannedAct.new()
			#planned_acts[i] = planned_act
			#planned_act.position = report.crisis.turn.starting_position
			#if i > 0:
				#var previous_planned_act: PlannedAct = planned_acts[i - 1]
				#if previous_planned_act and previous_planned_act.position != Vector4i(-1, -1, -1, -1):
					#planned_act.position = previous_planned_act.position
			#planned_act.activity_variant = find_best_activity(wanted_act, total_ap_cost, report)
			#if planned_act.activity_variant == null:
				#if !report.crisis.turn.method_is_valid:
					#return []
				#i += 1
				#continue
			#
			#planned_act.pre_executed = planned_act.activity_variant.pre_execute(report.creature)
			#choose_target(wanted_act, planned_act, report)
			#if wanted_act.modifies_position:
				#update_positions(wanted_acts, planned_acts, i)
				#
			#choose_optimal_attack_type(planned_act)
			#update_resource_costs(wanted_act, planned_act, report)
			#total_ap_cost += planned_act.AP_cost
			#if !wanted_act.requirement_to and !wanted_act.optional:
				#report.crisis.turn.method_is_valid = true
			#if not check_step_requirements(planned_acts, wanted_acts, report, i):
				#continue
#
		#if i == (wanted_acts.size() - 1):
			#if total_ap_cost < report.creature.get_stat("max_ap") and wanted_act.repeatable:
				#wanted_acts.append(wanted_act.duplicate())
				#planned_acts.append(null)
				#print("Inserting repeatable wanted_act at index %d" % [i + 1])
#
		#i += 1
#
	#return planned_acts



#static func choose_target(wanted_act: WantedAct, planned_act: PlannedAct, report: TacticalReport) -> void:
	#var hint = planned_act.activity_variant.ai_hint
	#match hint.targeting_type:
		#Enums.Targeting.TILES:
			#if wanted_act.requirement_to:
				#var requirement_to = wanted_act.requirement_to
				#for wanted_tag in wanted_act.wanted_tags:
					#if wanted_tag.tag == Enums.ActivityTag.MOVEMENT:
						#if not requirement_to.targets.is_empty():
							#var origin = report.creature.get_coords()
							#var target = requirement_to.targets[0]
							#var wanted_distance: int = requirement_to.pre_executed.reach
							#var current_distance: float = WorldMath.dist_weighted_3d(origin, target, 1)
							#
							#var path = Global.world_manager.path_to_target_adjacency(target, origin, wanted_distance)
							#var in_range_tile: Vector4i = path[-1]
							#planned_act.targets.append(in_range_tile)
							#requirement_to.position = in_range_tile
#
		#Enums.Targeting.ENTITIES, Enums.Targeting.CREATURES:
			#match hint.category:
				#Enums.ActivityCategory.HOSTILE:
					#if report.crisis.closest_enemy:
						#planned_act.targets.append(report.crisis.closest_enemy.get_coords())
#
				#Enums.ActivityCategory.BENEFICIAL:
					#if report.crisis.closest_ally:
						#planned_act.targets.append(report.crisis.closest_ally.get_coords())
					#else:
						#planned_act.targets.append(report.creature.get_coords())
#


#static func choose_target(wanted_act: WantedAct, planned_act: PlannedAct, report: TacticalReport):
	#var hint = planned_act.activity_variant.ai_hint
	#match hint.targeting_type:
		#Enums.Targeting.TILES:
			#if wanted_act.requirement_to:
				#var requirement_to = wanted_act.requirement_to
				#for wanted_tag in wanted_act.wanted_tags:
					#if wanted_tag.tag == Enums.ActivityTag.MOVEMENT:
						#if not requirement_to.targets.is_empty():
							#var target = requirement_to.targets[0]
							#var distance: int = requirement_to.pre_executed.reach
							#var origin = report.creature.get_coords()
							#var path = Global.world_manager.path_to_adjacency(target, origin, distance)
							#var in_range_tile: Vector4i = path[-1]
							#planned_act.targets.append(in_range_tile)
							#requirement_to.position = in_range_tile
#
		#Enums.Targeting.ENTITIES, Enums.Targeting.CREATURES:
			#match hint.category:
				#Enums.ActivityCategory.HOSTILE:
					#if report.crisis.closest_enemy:
						#planned_act.targets.append(report.crisis.closest_enemy.get_coords())
#
				#Enums.ActivityCategory.BENEFICIAL:
					#if report.crisis.closest_ally:
						#planned_act.targets.append(report.crisis.closest_ally.get_coords())
					#else:
						#planned_act.targets.append(report.creature.get_coords())
