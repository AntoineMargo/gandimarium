extends Effect
class_name DamageEffect

@export var dice_number: int = 2
@export var damage_die: int = 10
@export var damage_bonus: int = 0
@export var resistance: Enums.Resistance = Enums.Resistance.NONE
## Damage multiplier per degree of success (0: crit fail, 1: fail, 2: success, 3: crit success).
@export var damage_pattern: Array[int] = [0, 1, 2, 3]

func apply_context(ctx: Context) -> bool:
	var total_damage = BasicMath.determine_damage(
		dice_number, damage_die,
		damage_bonus, ctx.degree,
		damage_pattern)
	if ctx.target and ctx.target.has_method("take_damage"):
		ctx.target.take_damage(total_damage, resistance)
	return true

#func apply(_source, target, degree: int = 2) -> void:
	#if damage_pattern == null:
		#damage_pattern = Library.get_dmg_pattern("default")
	#var total_damage = BasicMath.determine_damage(
		#dice_number, damage_die,
		#damage_bonus, degree,
		#damage_pattern)
	#if target and target.has_method("take_damage"):
		#target.take_damage(total_damage, resistance)
