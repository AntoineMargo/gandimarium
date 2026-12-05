extends Effect
class_name WeaponDamageEffect

@export var die_number: int = 2
@export var die_size: int = 10
@export var damage_bonus: int = 0
@export var resistance: Enums.Resistance = Enums.Resistance.NONE
## Damage multiplier per degree of success (0: crit fail, 1: fail, 2: success, 3: crit success).
@export var damage_pattern: Array[int] = [0, 1, 2, 3]

func apply_context(ctx: Context) -> bool:
	damage_bonus += ctx.user.get_stat_enum(Enums.StatType.ATTRIBUTE, Enums.Attribute.BRAWN)
	
	var final_die_size = ctx.activity.modify_value(die_size, Enums.ValueType.DIE_SIZE, ctx, Enums.ActivityStage.EFFECT)
	var final_damage_bonus = ctx.activity.modify_value(damage_bonus, Enums.ValueType.BONUS_DAMAGE, ctx, Enums.ActivityStage.EFFECT)
	var final_resistance = ctx.activity.modify_value(resistance, Enums.ValueType.RESISTANCE, ctx, Enums.ActivityStage.EFFECT)
	var final_damage_pattern = ctx.activity.modify_value(damage_pattern, Enums.ValueType.DAMAGE_PATTERN, ctx, Enums.ActivityStage.EFFECT)
	var final_die_number = ctx.activity.modify_value(die_number, Enums.ValueType.DIE_NUMBER, ctx, Enums.ActivityStage.EFFECT)

	var total_damage = BasicMath.determine_damage(
		final_die_number, final_die_size,
		final_damage_bonus, ctx.degree,
		final_damage_pattern)
		
	var final_total_damage = ctx.activity.modify_value(total_damage, Enums.ValueType.TOTAL_DAMAGE, ctx, Enums.ActivityStage.EFFECT)

	if ctx.target and ctx.target.has_method("take_damage"):
		ctx.target.take_damage(final_total_damage, final_resistance)
	print("damage done (before armour): %d" % total_damage)
	return true
