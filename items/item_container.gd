extends Resource
class_name ItemContainer

@export var item: Item = null
@export var amount: int = 1

## Which slash/pierce/crush variant is selected per attack category.
## Lives on the container (not the item) so shared item resources are never mutated per-owner.
var selected_attacks: Dictionary[Enums.AttackCategory, Enums.AttackType] = {}

@export_storage var owner_uid: int = 0

var owner = null # Resource? Vector3i for Props?

@export_storage var uid: int = 0

func _init(p_item: Item = null, p_amount: int = 1) -> void:
	item = p_item
	amount = p_amount


func get_uid() -> int:
	return uid


func get_selected_attack_variant(category: Enums.AttackCategory) -> ActivityVariant:
	if item == null:
		return null
	return item.get_attack_variant(category, selected_attacks.get(category))


func _first_available_attack_type(variants: Dictionary[Enums.AttackType, ActivityVariant]) -> Enums.AttackType:
	for attack_type in Enums.AttackType.values():
		if variants.get(attack_type) != null:
			return attack_type
	return Enums.AttackType.SLASH


func initialize_attack_modes():
	if item == null:
		return
	selected_attacks[Enums.AttackCategory.STRIKE] = _first_available_attack_type(item.strike)
	selected_attacks[Enums.AttackCategory.SHOOT] = _first_available_attack_type(item.shoot)
	selected_attacks[Enums.AttackCategory.THROW] = _first_available_attack_type(item.throw)


func can_stack_with(other_item: Item) -> bool:
	if item == null or other_item == null:
		return false
	return item.id == other_item.id


func can_stack_with_container(other_container: ItemContainer) -> bool:
	if other_container == null or other_container.item == null:
		return false
	if uid != 0 or other_container.uid != 0:
		return false
	return can_stack_with(other_container.item)


func is_empty() -> bool:
	return item == null or amount <= 0


func add(add_amount: int = 1) -> void:
	amount += add_amount


func remove(remove_amount: int = 1) -> int:
	var actual: int = mini(remove_amount, amount)
	amount -= actual
	return actual


func duplicate_container(split_amount: int = -1) -> ItemContainer:
	var count_to_copy: int = amount if split_amount < 0 else split_amount
	return ItemContainer.new(item, count_to_copy)


func split(split_amount: int) -> ItemContainer:
	var actual_amount: int = mini(split_amount, amount)
	amount -= actual_amount
	return ItemContainer.new(item, actual_amount)

func destroy():
	if owner_uid:
		owner = Global.state_manager.get_creature_by_uid(owner_uid)
	if owner and owner.has_method("remove_item_container"):
		owner.remove_item_container(self)
