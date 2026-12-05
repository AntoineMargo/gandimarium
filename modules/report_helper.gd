class_name ReportHelper

static func produce_report(report: TacticalReport, creature: Creature):

	if report.needs_update:
		report.creature = creature
		get_all_activity_entries(report)

	# Crisis
	identify_specific_enemies(report)
	#get_enemy_positions(report)
	#report.crisis.closest_ally = find_closest_ally()
	#report.crisis.most_vulnerable_ally = find_weakest_ally()

	# Turn
	setup_turn_information(report)


static func list_allies(report: TacticalReport) -> void:
	for id in report.creature.data.relationships._cooperative_ids.keys():
		report.crisis.allies.append(Global.state_manager.get_creature_by_uid(id))

static func list_enemies(report: TacticalReport) -> void:
	for id in report.creature.data.relationships._hostile_ids.keys():
		report.crisis.enemies.append(Global.state_manager.get_creature_by_uid(id))

static func identify_specific_enemies(report: TacticalReport) -> void:
	report.crisis.closest_enemy = find_closest_enemy(report)
	report.crisis.strongest_enemy = find_strongest_enemy(report)
	report.crisis.most_vulnerable_enemy = find_frailest_enemy(report)


static func setup_turn_information(report: TacticalReport):
	report.crisis.turn.starting_position = report.creature.get_coords()
	
	report.crisis.turn.starting_ap = report.creature.get_stat("max_ap")
	report.crisis.turn.starting_pp = report.creature.get_stat("max_pp")
	report.crisis.turn.starting_mp = report.creature.get_stat("max_mp")


static func get_all_activity_entries(report: TacticalReport):
	add_weapon_entries(report)
	add_activity_entries(report)
	add_spell_entries(report)
	#add_default_entries(report)


static func add_weapon_entries(report: TacticalReport):
	var weapons = report.creature.get_weapons()
	for i in range(weapons.size()):
		var container: ItemContainer = weapons[i]
		if container == null or container.item == null:
			continue
		var item_container: ItemContainer = container
		var copy: ActivityVariant = null
		var shoot_variant: ActivityVariant = container.get_selected_attack_variant(Enums.AttackCategory.SHOOT)
		var throw_variant: ActivityVariant = container.get_selected_attack_variant(Enums.AttackCategory.THROW)
		var strike_variant: ActivityVariant = container.get_selected_attack_variant(Enums.AttackCategory.STRIKE)
		if shoot_variant:
			copy = shoot_variant.duplicate(true)
		elif throw_variant and throw_variant.activity.reach > 1:
			copy = throw_variant.duplicate(true)
		elif strike_variant:
			copy = strike_variant.duplicate(true)
		if copy:
			report.available_activities.append(copy)
			copy.activity.weapon = item_container


static func add_activity_entries(report: TacticalReport):
	for activity_container in report.creature.data.activities:
		for activity_variant in activity_container.activities:
			if activity_variant.ai_hint:
				report.available_activities.append(activity_variant)


static func add_spell_entries(report: TacticalReport):
	for spell_container in report.creature.data.spells_ready:
		for activity_variant in spell_container.activities:
			if activity_variant.ai_hint:
				report.available_activities.append(activity_variant)


static func find_closest_enemy(report: TacticalReport) -> Creature:
	var closest_enemy: Creature = null
	var best_cost: float = INF

	for id in report.creature.data.relationships._hostile_ids.keys():
		var enemy = Global.state_manager.get_creature_by_uid(id)
		if enemy == null or not enemy.data.state == Enums.State.CONSCIOUS:
			continue

		var path = Global.world_manager.path_to_target_adjacency(report.creature, enemy, 1)
		if path:
			var cost = Global.world_manager.calculate_path_cost_3D_simple(path)
			if best_cost > cost:
				best_cost = cost
				closest_enemy = enemy

	return closest_enemy


static func find_strongest_enemy(report: TacticalReport) -> Creature:
	var strongest_enemy: Creature = null
	var lowest_level: int = 100

	for id in report.creature.data.relationships._hostile_ids.keys():
		var enemy = Global.state_manager.get_creature_by_uid(id)
		if enemy == null or not enemy.data.state == Enums.State.CONSCIOUS:
			continue

		if strongest_enemy == null or enemy.data.level > strongest_enemy.perceive_level():
			strongest_enemy = enemy
		if enemy.data.level < lowest_level:
			lowest_level = enemy.perceive_level()

	return strongest_enemy


static func find_frailest_enemy(report: TacticalReport) -> Creature:
	var frailest_enemy: Creature = null

	for id in report.creature.data.relationships._hostile_ids.keys():
		var enemy = Global.state_manager.get_creature_by_uid(id)
		if enemy == null or not enemy.data.state == Enums.State.CONSCIOUS:
			continue

		if frailest_enemy == null or enemy.perceive_health() < frailest_enemy.perceive_health():
			frailest_enemy = enemy
	return frailest_enemy


static func update_report_on_activity(planned_act: PlannedAct, report: TacticalReport) -> void:
	var activity_tags = planned_act.activity_variant.ai_hint.act_tags
	for activity_tag in activity_tags:
		match activity_tag.tag: 
			Enums.ActivityTag.BUFF, Enums.ActivityTag.SUMMON, Enums.ActivityTag.SHAPE:
				report.crisis.preparation_utility -= activity_tag.value
				if activity_tag.tag == Enums.ActivityTag.BUFF:
					report.crisis.buffs_used.append(planned_act.activity_variant)
			Enums.ActivityTag.DEBUFF:
				report.crisis.debuffs_used.append(planned_act.activity_variant)


#static func get_preparation_value(wanted_acts: Array[WantedAct]) -> int:
	#var preparation_value: int = 0
	#
	#for wanted_act in wanted_acts:
		#var wanted_tags = wanted_act.wanted_tags
#
		#for wanted_tag in wanted_tags:
			#match wanted_tag.tag: 
				#Enums.ActivityTag.BUFF, Enums.ActivityTag.SUMMON, Enums.ActivityTag.SHAPE:
					#preparation_value += wanted_tag.value
#
	#return preparation_value


#static func add_default_entries(report: TacticalReport):
	#return report


#static func get_enemy_positions(report: TacticalReport) -> void:
	#report.crisis.enemy_positions = {}
	#for id in report.creature.data.relationships._hostile_ids.keys():
		#var enemy = Global.state_manager.get_creature_by_uid(id)
		#if enemy == null:
			#continue
#
		#var data = enemy.data
		#report.crisis.enemy_positions[enemy] = Vector3i(data.tile_x, data.tile_y, data.tile_z)


#static func find_best_ranged_attack(report: TacticalReport) -> ActivityVariant:
	#var favored_ranged_attack: ActivityVariant = null
	#var highest_brawn_requirement: int = 0
#
	#for entry in report.available_activities:
		#if entry.activity.weapon and entry.activity.triggers_reaction:
			#if entry.activity.weapon.brawn_req_2h > highest_brawn_requirement:
				#favored_ranged_attack = entry
				#highest_brawn_requirement = entry.activity.weapon.brawn_req_2h
		#else:
			#break
	#return favored_ranged_attack
#
#
#static func find_best_melee_attack(report: TacticalReport) -> ActivityVariant:
	#var favored_melee_attack: ActivityVariant = null
	#var highest_brawn_requirement: int = 0
#
	#for entry in report.available_activities:
		#if entry.activity.weapon and not entry.activity.triggers_reaction:
			#if entry.activity.weapon.brawn_req_2h >= highest_brawn_requirement:
				#favored_melee_attack = entry
				#highest_brawn_requirement = entry.activity.weapon.brawn_req_2h
		#else:
			#break
	#return favored_melee_attack
