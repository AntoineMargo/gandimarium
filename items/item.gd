extends Resource
class_name Item

@export var name: String
@export var id: String = "placeholder"
@export var description: String
@export var icon: Texture2D
@export var weight: float = 1.0
@export var value: int = 10
@export var activities = []
@export var conditions: Array[Condition] = []
@export var slot_type: Enums.SlotType = Enums.SlotType.NONE
@export var can_be_removed: bool = true
@export var conjured: bool = false

@export var brawn_req_1h: int = 4
@export var brawn_req_2h: int = 2

@export var strike: Dictionary[Enums.AttackType, ActivityVariant] = {
	Enums.AttackType.SLASH: null,
	Enums.AttackType.PIERCE: null,
	Enums.AttackType.CRUSH: null
}
@export var shoot: Dictionary[Enums.AttackType, ActivityVariant] = {
	Enums.AttackType.SLASH: null,
	Enums.AttackType.PIERCE: null,
	Enums.AttackType.CRUSH: null
}
@export var throw: Dictionary[Enums.AttackType, ActivityVariant] = {
	Enums.AttackType.SLASH: null,
	Enums.AttackType.PIERCE: null,
	Enums.AttackType.CRUSH: null
}

#@export_storage var uid: int = 0
#@export_storage var owner = null # Resource? Vector3i for Props?
#@export_storage var owner_uid: int = 0

func get_attack_variants(category: Enums.AttackCategory) -> Dictionary[Enums.AttackType, ActivityVariant]:
	match category:
		Enums.AttackCategory.STRIKE:
			return strike
		Enums.AttackCategory.SHOOT:
			return shoot
		Enums.AttackCategory.THROW:
			return throw
	return {}


## Returns the variant for the given attack type, falling back to the first available one.
func get_attack_variant(category: Enums.AttackCategory, attack_type) -> ActivityVariant:
	var variants: Dictionary[Enums.AttackType, ActivityVariant] = get_attack_variants(category)
	if attack_type != null and variants.get(attack_type) != null:
		return variants[attack_type]
	return get_first_available_attack_variant(category)


func get_first_available_attack_variant(category: Enums.AttackCategory) -> ActivityVariant:
	var variants: Dictionary[Enums.AttackType, ActivityVariant] = get_attack_variants(category)
	for attack_type in Enums.AttackType.values():
		if variants.get(attack_type) != null:
			return variants[attack_type]
	return null

#func destroy():
	#if owner_uid:
		#owner = Global.state_manager.get_creature_by_uid(owner_uid)
	#if owner and owner.has_method("remove_item"):
		#owner.remove_item(self)
