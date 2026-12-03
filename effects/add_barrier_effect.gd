extends Effect
class_name AddBarrierEffect

@export var barrier: Barrier = null

func apply_context(ctx: Context) -> bool:
	var instance = barrier.duplicate(true)
	ctx.target.add_barrier(instance, ctx)
	if ctx.condition:
		ctx.condition.linked_barriers.append(instance)
	return true
