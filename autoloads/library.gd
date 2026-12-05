extends Node

var _maps = {
	"empty_region": "res://locations/empty_location/region.scn",
	#"region2": "res://locations/test_location_2/region.scn",
	#"region3": "res://locations/test_location_3/region.scn",
	"pocket_dimension": "res://locations/pocket_dimension/pocket_dimension.scn"
}

var _items = {
	"ar_heavy": "res://resources/items/armours/ar_heavy.tres",
	"ar_light": "res://resources/items/armours/ar_light.tres",
	
	"wpn_fist": "res://resources/items/weapons/fist/wpn_fist.tres",
	"wpn_pollaxe": "res://resources/items/weapons/pollaxe/pollaxe.tres",
	"wpn_longsword": "res://resources/items/weapons/longsword/longsword.tres",
	"wpn_bow": "res://resources/items/weapons/wpn_bow.tres",
	"food_bread": "res://resources/items/food/bread.tres",
	#"wpn_battle_axe": "res://resources/items/weapons/wpn_battle_axe.tres",
	#"wpn_bow": "res://resources/items/weapons/wpn_bow.tres",
	#"wpn_dagger": "res://resources/items/weapons/wpn_dagger.tres",
	#"wpn_estoc": "res://resources/items/weapons/wpn_estoc.tres",
	#"wpn_falchion": "res://resources/items/weapons/wpn_falchion.tres",
	#"wpn_greatsword": "res://resources/items/weapons/wpn_greatsword.tres",
	#"wpn_great_axe": "res://resources/items/weapons/wpn_great_axe.tres",
	#"wpn_hand_axe": "res://resources/items/weapons/wpn_hand_axe.tres",
	#"wpn_knife": "res://resources/items/weapons/wpn_knife.tres",
	#"wpn_large_shield": "res://resources/items/weapons/wpn_large_shield.tres",
	#"wpn_light_shield": "res://resources/items/weapons/wpn_light_shield.tres",
	#"wpn_longspear": "res://resources/items/weapons/wpn_longspear.tres",
	#"wpn_longsword": "res://resources/items/weapons/wpn_longsword.tres",
	#"wpn_lucerne": "res://resources/items/weapons/wpn_lucerne.tres",
	#"wpn_mace": "res://resources/items/weapons/wpn_mace.tres",
	#"wpn_medium_shield": "res://resources/items/weapons/wpn_medium_shield.tres",
	#"wpn_partisan": "res://resources/items/weapons/wpn_partisan.tres",
	#"wpn_quarterstaff": "res://resources/items/weapons/wpn_quarterstaff.tres",
	#"wpn_saber": "res://resources/items/weapons/wpn_saber.tres",
	#"wpn_shortspear": "res://resources/items/weapons/wpn_shortspear.tres",
	#"wpn_shortsword": "res://resources/items/weapons/wpn_shortsword.tres",
	#"wpn_warhammer": "res://resources/items/weapons/wpn_warhammer.tres",
}

var _activities = {
	#"aura_condition": "res://resources/activities/aura_condition.tres",
	#"aura_damage": "res://resources/activities/aura_damage.tres",
	#"firebolt": "res://resources/activities/firebolt.tres",
	#"firebolt2A": "res://resources/activities/firebolt2A.tres",
	#"firebolt3A": "res://resources/activities/firebolt3A.tres",
	#"firebolts": "res://resources/activities/firebolts.tres",
	#"move": "res://resources/activities/move.tres",
	#"weapon_attack": "res://resources/activities/wpn_attack.tres"
}

var _talents = {
	"paragon_vigour": "res://resources/talents/paragon_vigour.tres",
}

var _archetypes = {
	"paragon": "res://resources/archetypes/paragon/paragon.tres"
}

var _abilities = {
	"degrade_defences": "res://resources/abilities/degrade_defences.tres",
	"firebolt": "res://resources/abilities/firebolt.tres",
	"fireball": "res://resources/abilities/fireball.tres",
	"fireray": "res://resources/abilities/fireray.tres"
}

#var _dmg_patterns = {
	#"default": "res://resources/damage_patterns/default.tres",
	#"slash": "res://resources/damage_patterns/slash.tres",
	#"pierce": "res://resources/damage_patterns/pierce.tres",
	#"crush" : "res://resources/damage_patterns/crush.tres",
	#"throw": "res://resources/damage_patterns/throw.tres"
#}

var _creatures = {
	"base_bandit": "res://resources/creatures/data_base_bandit.tres",
	"mage_bandit": "res://resources/creatures/data_mage_bandit.tres",
	"paragon_bandit": "res://resources/creatures/data_paragon_bandit.tres"
}

var _props = {
	"wooden_crate": "res://resources/props/wooden_crate.tres",
	"spell_wall": "res://resources/props/spell_wall.tres",
	"bed": "res://resources/props/bed.tres",
	"portal": "res://resources/props/portal.tres"
}

#var _props = {
	#"wooden_crate": "res://props/containers/crate.tscn",
	#"spell_wall": "res://props/magic/spell_wall.tscn"
	#
#}

var _conditions = {
	"bed_sleep" = "res://resources/conditions/bed_sleep.tres"
}

var _char_sprites = {
	
}

var _proj_sprites = {
	"bolt" = "res://art/objects/bolt.png",
	"big_bolt" = "res://art/objects/big_bolt.png",
	"magic_bolt" = "res://art/objects/mbolt.png"
}

#func get_map(id: String) -> Map:
	#var new_map_scene = load(_maps[id])
	#var new_map = new_map_scene.instantiate()
	#return new_map

func get_map(id: String) -> Map:
	if _maps.has(id):
		var ref = _maps[id]
		if ref is String:
			_maps[id] = load(ref)
		var new_map = _maps[id].instantiate()
		return new_map
	return null

func get_creature(id: String) -> Resource:
	return _get_from(_creatures, id)

func get_prop(id: String) -> Resource:
	return _get_from(_props, id)

func get_item(id: String) -> Resource:
	return _get_from(_items, id)

func get_activity(id: String) -> Resource:
	return _get_from(_activities, id)

func get_ability(id: String) -> Resource:
	return _get_from(_abilities, id)

func get_talent(id: String) -> Resource:
	return _get_from(_talents, id)

func get_archetype(id: String) -> Resource:
	return _get_from(_archetypes, id)

#func get_dmg_pattern(id: String) -> Resource:
	#return _get_from(_dmg_patterns, id)

func get_char_sprite(id: String) -> Resource:
	return _get_from(_char_sprites, id)
	
func get_proj_sprite(id: String) -> Resource:
	return _get_from(_proj_sprites, id)

func get_condition(id: String) -> Resource:
	return _get_from(_conditions, id)

func _get_from(dict: Dictionary, id: String) -> Resource:
	if dict.has(id):
		var ref = dict[id]
		if ref is String:
			dict[id] = load(ref)
		return dict[id]
	else:
		return null

var general_talents: Array[Talent]

func _load_resources_from_directory(path: String) -> Array[Resource]:
	var resources: Array[Resource] = []

	var dir := DirAccess.open(path)
	if dir == null:
		push_error("Could not open resource directory: " + path)
		return resources

	dir.list_dir_begin()
	var file_name := dir.get_next()

	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var resource: Resource = load(path + file_name) as Resource

			if resource:
				resources.append(resource)
			else:
				push_error("Failed to load resource: " + path + file_name)

		file_name = dir.get_next()

	dir.list_dir_end()
	return resources

func _ready() -> void:
	general_talents.assign(_load_resources_from_directory("res://resources/talents/general_talents/"))
