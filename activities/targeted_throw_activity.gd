extends TargetedActivity
class_name TargetedThrowActivity

var final_reach: int = 0

func handle_hover(tile: Vector4i) -> void:
	var tiles = compute_affected_area(tile)
	wm.clear_visualization(wm.preview_visualized_rects, wm.preview_visualized_lines)
	if shape == Enums.Shape.BURST:
		if not is_valid_target_point(tile):
			wm.visualize_area(tiles, wm.preview_visualized_rects, wm.preview_visualized_lines, Color(255, 0, 0, 255))
			return
	wm.visualize_area(tiles, wm.preview_visualized_rects, wm.preview_visualized_lines)

func execute() -> void:
	cm = Global.crisis_manager
	wm = Global.world_manager
	_import_context()
	user_pos = user.get_coords()
	final_reach = reach * user.data.attributes.get_attribute(Enums.Attribute.BRAWN)
	var pre_ctx = _build_context()
	_get_spell_cost(pre_ctx)
	pre_execution_bundle_modify(pre_ctx)
	if target_points:
		resolve_with_targets(target_points)
	else:
		Global.game_session.last_hovered_tile = Vector4i(-1,-1,-1,-1)
		resolve_ui()

func drop_item_on_target(target):
	var item_in_inventory: bool = false
	for item_container in user.get_inventory():
		if item_container.item.id == weapon.item.id:
			user.data.inventory.remove_item(item_container)
			item_in_inventory = true
			break
	if not item_in_inventory:
		user.data.equipment.remove_item(weapon)
	wm.add_to_tile_contents(weapon, target)
	wm.add_item_visual(target)

func resolve_with_targets(targets: Array[Vector4i]) -> void:
	remove_invalid_points(targets)
	if targets.is_empty():
		_cleanup()
		return

	_setup_concentration()
	var shared_ctx = _build_shared_context()
	var self_ctx = _build_context(shared_ctx, user.get_coords())

	var already_hit = {}

	if not _has_enough_ap_and_pp(self_ctx):
		return

	for filter in self_filters:
		if filter is Filter:
			if not filter.is_satisfied(self_ctx):
				_cleanup()
				return
				
	SignalBus.event.emit(ReactionEvent.activity_started(self_ctx))

	for effect in self_prior_effects:
		if effect is Effect:
			if effect.has_method("apply_context"):
				effect.apply_context(self_ctx)
			else:
				effect.apply(self, self_ctx.user, self_ctx.degree)

	for target in targets:
		var batch_payload: Array[Callable] = []
		var batch_ctx = _build_context(shared_ctx, target, already_hit)
		batch_ctx.delayed_calls = batch_payload
		
		var affected_tiles = compute_affected_area(target)
		var final_targets = []
		
		match affected_type:
			Enums.Affected.ENTITIES:
				final_targets.append_array(WorldMath.get_entities_from_tiles(affected_tiles))
			Enums.Affected.TERRAIN:
				final_targets.append_array(affected_tiles)

		for final_target in final_targets:
			var target_pos: Vector4i = final_target.get_coords() if final_target is Entity else final_target
			var ctx = null
			if can_only_hit_once:
				ctx = _build_context(shared_ctx, target_pos, already_hit)
			else:
				ctx = _build_context(shared_ctx, target_pos)
			var passes_all_filters = true
			for filter in target_filters:
				if filter is Filter:
					if not filter.is_satisfied(ctx):
						passes_all_filters = false
						break
			if not passes_all_filters:
				continue

			pre_roll_bundle_modify(ctx)
			_roll(ctx)
			post_roll_bundle_modify(ctx)
			if requires_roll:
				_resolve(ctx)
			post_resolution_bundle_modify(ctx)
			
			process_barriers(ctx)
			
			var frozen_ctx = ctx

			for effect in target_effects:
				if effect is Effect:
					if effect.has_method("apply_context"):
						frozen_ctx.delayed_calls.append(func(): effect.apply_context(frozen_ctx))
					else:
						frozen_ctx.delayed_calls.append(func(): effect.apply(self, frozen_ctx.target, frozen_ctx.degree))

			for effect in self_per_target_effects:
				if effect is Effect:
					if effect.has_method("apply_context"):
						frozen_ctx.delayed_calls.append(func(): effect.apply_context(frozen_ctx))
					else:
						frozen_ctx.delayed_calls.append(func(): effect.apply(self, frozen_ctx.user, frozen_ctx.degree))

			if projectile_config:
				if shape == Enums.Shape.BURST:
					if projectile_batch_mode:
						for delayed_call in frozen_ctx.delayed_calls:
							# adding the call (effects to target) to the batch
							batch_payload.append(delayed_call)
					else:
						# firing the projectile at that target
						launch_projectile(frozen_ctx)
						await Global.game_session.get_tree().create_timer(0.15).timeout
				elif shape == Enums.Shape.LINE:
					var call_delay = compute_hit_delay(frozen_ctx.target, batch_ctx, projectile_config)

					for delayed_call in frozen_ctx.delayed_calls:
						_schedule_call(delayed_call, call_delay, already_hit, frozen_ctx.target)
			else:
				for delayed_call in frozen_ctx.delayed_calls:
					delayed_call.call()

		if projectile_config and projectile_batch_mode:
			if shape == Enums.Shape.BURST:
				# firing a single projectile for all the calls (effects to targets) loaded into batch_ctx
				launch_projectile(batch_ctx)
			elif shape == Enums.Shape.LINE:
				# firing the "empty" projectile (calls are delayed separately and already)
				launch_projectile(batch_ctx)
		elif not projectile_config:
			if general_hit_effect_config:
				play_general_hit_effect(batch_ctx)
			else:
				if resort_to_default_anim:
					play_default_hit_effect(affected_tiles)

		drop_item_on_target(target)

	for effect in self_final_effects:
		if effect is Effect:
			if effect.has_method("apply_context"):
				effect.apply_context(self_ctx)
			else:
				effect.apply(self, self_ctx.user, self_ctx.degree)

	_consume_ap(self_ctx)
	_consume_pp(self_ctx)
	_finalize_concentration(self_ctx)
	_cleanup()
	#SignalBus.message.emit("Activity effects released.")
	
	SignalBus.event.emit(ReactionEvent.activity_completed(self_ctx))
