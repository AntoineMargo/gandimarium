extends Node

class_name InputManager

var wm = null
var cm = null

func print_layers(element) -> void:
	var children = element.get_children()
	if !children:
		return
	for child in children:
		if child is TileMapLayer and child.get("id"):
			print("layer: %d" % [child.id])
		print_layers(child)

func BasicControls():
	if Input.is_action_just_pressed("Escape"):
		Global.game_session.toggle_pause()
		#get_tree().quit()

	if Input.is_action_just_pressed("F12"):
		Global.game_session.toggle_pause()

	if Input.is_action_just_pressed("PageUp"):
		wm.change_layer(1)
		#if wm.current_map:
			#for creature in wm.current_map.creatures:
				#print("Creature: %s" % [creature.data.name])
				#creature.visible = (creature.data.tile_z == wm.current_layer)
		
	if Input.is_action_just_pressed("PageDown"):
		wm.change_layer(-1)
		#if wm.current_map:
			#for creature in wm.current_map.creatures:
				#creature.visible = (creature.data.tile_z == wm.current_layer)

	if Input.is_action_just_pressed("F"):
		var coords = wm.get_tile_coords_under_cursor()
		var item: Item = Library.get_item("wpn_bow")
		var item_container: ItemContainer = ItemContainer.new(item, 1)
		wm.add_to_tile_contents(item_container, coords)
		wm.add_item_visual(coords)
		print("ItemContainer ID: ", item_container.get_instance_id())
		print("Resource path: ", item_container.resource_path)
		print("Local to scene: ", item_container.resource_local_to_scene)
		print("Is built-in: ", item_container.resource_path.is_empty())
		print("==============")
		print("Item ID: ", item.get_instance_id())
		print("Resource path: ", item.resource_path)
		print("Local to scene: ", item.resource_local_to_scene)
		print("Is built-in: ", item.resource_path.is_empty())

	if Input.is_action_just_pressed("G"):
		var _session = Global.game_session
		print("check me!")

	if Input.is_action_just_pressed("F5"):
		if Global.state_manager.save_game_state():
			SignalBus.message.emit("Game saved.")

	if Input.is_action_just_pressed("F9"):
		Global.game_root.start_session()

	if Input.is_action_just_pressed("R"):
		var coords = wm.get_tile_coords()
		if wm.layers[wm.get_current_map_uid()][wm.current_layer]["contents"].has(coords.vec2):
			var contents_copy = wm.layers[wm.get_current_map_uid()][wm.current_layer]["contents"][coords.vec2].duplicate()
			for element in contents_copy:
				if element is Item:
					wm.remove_from_tile_contents(element, coords.vec3)

	if Input.is_action_just_pressed("T"):
		var map = wm.current_map
		if not map:
			return
		var coords = wm.get_tile_coords_under_cursor()
		wm.spawn_creature_at_coords("res://saved/characters/Debug.tres", coords)

	if Input.is_action_just_pressed("Y"):
		var map = wm.current_map
		if not map:
			return
		var coords: Vector4i = wm.get_tile_coords_under_cursor()
		#var routine: String = "res://resources/routines/bandit_routine.tres"
		#wm.spawn_creature_at_coords(Library.get_creature("paragon_bandit"), coords, map.id)
		var n: int = randi() % 2
		match n:
			0:
				SignalBus.message.emit("Paragon bandit spawned.")
				wm.spawn_creature_at_coords("res://resources/creatures/data_paragon_bandit.tres", coords)
			1:
				SignalBus.message.emit("Mage bandit spawned.")
				wm.spawn_creature_at_coords("res://resources/creatures/data_mage_bandit.tres", coords)

	if Input.is_action_just_pressed("U"):
		var hovered_tile = Global.world_manager.get_hovered_tile()
		var layer_tile = Vector2i(hovered_tile.x, hovered_tile.y)
		var creature = wm.get_creature_at_pos(hovered_tile)
		if creature:
			print("check me!")
		SignalBus.message.emit("Tile: (%d, %d, %d)" % [hovered_tile.x, hovered_tile.y, hovered_tile.z])
		SignalBus.message.emit("Creature: %s" % [creature.data.name if creature else "None"])

		print("-= (%d:%d) =-" % [hovered_tile.x, hovered_tile.y])
		if wm.layers[hovered_tile.w][hovered_tile.z]["contents"].has(layer_tile):
			print("Contents: ")
			for element in wm.layers[hovered_tile.w][hovered_tile.z]["contents"][layer_tile]:
				if element is ItemContainer:
					print("	%s (item)" % element.item.name)
				elif element is Creature:
					print("	%s (creature)" % element.data.name)
				elif element is Prop:
					print("	%s (prop)" % element.data.id)
				elif element is AreaCondition:
					print("	%s (Condition)" % element.id)

		var pm: AStarGrid2D = wm.layers[wm.get_current_map_uid()][wm.current_layer]["path_map"]

		if not pm.is_in_boundsv(layer_tile):
			print("This tile is OUT OF BOUNDS (treated as solid)")
		elif pm.is_point_solid(layer_tile):
			print("This tile is SOLID!")
		else:
			print("This tile is free to move onto.")

	if Input.is_action_just_pressed("I"):
		if not Global.selected_char:
			return
		#SignalBus.update_all_character_ui.emit()
		SignalBus.update_character_info_page.emit()
		SignalBus.update_inventory.emit()
		SignalBus.update_spells_tab.emit()
		Global.game_session.all_info_window.tabs.set_current_tab(1)
		Global.game_session.all_info_window.visible = not Global.game_session.all_info_window.visible
		print("Toggling inventory.")

	if Input.is_action_just_pressed("C"):
		if not Global.selected_char:
			return
		#SignalBus.update_all_character_ui.emit()
		SignalBus.update_character_info_page.emit()
		SignalBus.update_inventory.emit()
		SignalBus.update_spells_tab.emit()
		var window = Global.game_session.all_info_window
		window.tabs.set_current_tab(0)
		if window.visible == false:
			window.visible = true
		else:
			window.visible = false

	#DEBUG
	if Input.is_action_just_pressed("O"):
		if not Global.selected_char:
			return
		var coords = wm.get_tile_coords_under_cursor()
		wm.teleport(Global.selected_char, coords)

	#DEBUG
	if Input.is_action_just_pressed("P"):
		if not Global.selected_char:
			return
		var coords = Global.selected_char.get_coords()
		var layer_coords = Vector2i(coords.x, coords.y)
		if wm.layers[coords.w][coords.z]["contents"].has(layer_coords):
			var contents_copy = wm.layers[coords.w][coords.z]["contents"][layer_coords].duplicate()
			for element in contents_copy:
				if element is Item:
					wm.remove_from_tile_contents(element, coords)
					Global.selected_char.data.inventory.add_item(element)
					SignalBus.update_inventory.emit()
					SignalBus.message.emit("Picked up %s." % element.name)

	#DEBUG
	if Input.is_action_just_pressed("K"):
		var coords = wm.get_tile_coords_under_cursor()
		print("Tile: (%d, %d, %d)" % [coords.x, coords.y, coords.z])
		wm.spawn_prop_at_pos_from_data(Library.get_prop("wooden_crate"), coords)
		#wm.spawn_prop_at_pos_from_data(Library.get_prop("spell_wall"), coords)
	
	#DEBUG
	if Input.is_action_just_pressed("H"):
		var creature = Global.selected_char
		if !creature:
			return
		for item_container in creature.data.inventory.list:
			print("ItemContainer ID: ", item_container.get_instance_id())
			print("Resource path: ", item_container.resource_path)
			print("Local to scene: ", item_container.resource_local_to_scene)
			print("Is built-in: ", item_container.resource_path.is_empty())
			print("==============")
			print("Item ID: ", item_container.item.get_instance_id())
			print("Resource path: ", item_container.item.resource_path)
			print("Local to scene: ", item_container.item.resource_local_to_scene)
			print("Is built-in: ", item_container.item.resource_path.is_empty())
			return

	if Input.is_action_just_pressed("J"):
		var coords = wm.get_tile_coords_under_cursor()
		var layer_coords = Vector2i(coords.x, coords.y)
		for layer in wm.current_map.get_children():
			if layer.id == wm.current_layer:
				layer.set_cell(layer_coords, 5, Vector2i(2, 11))
				var tile_data = layer.get_cell_tile_data(layer_coords)
				if tile_data and tile_data.get_custom_data("walkable") == false:
					wm.layers[coords.w][coords.z]["path_map"].set_point_solid(layer_coords, true)
				else:
					wm.layers[coords.w][coords.z]["path_map"].set_point_solid(layer_coords, false)
				SignalBus.message.emit("Tile changed.")
				return

	if Input.is_action_just_pressed("M"):
		if not Global.selected_char:
			return
		var character = Global.selected_char
		SignalBus.message.emit("Current AP: %s" % [character.data.current_ap])
		for modifier in character.data.activity_modifiers:
			SignalBus.message.emit("Modifier: %s" % [modifier.name])

	if Input.is_action_just_pressed("N"):
		var hovered_tile = Global.world_manager.get_hovered_tile()
		var targets = WorldMath.shape_burst_entities(hovered_tile, 6)
		SignalBus.message.emit("Targets found:")
		for target in targets:
			SignalBus.message.emit("	%s" % [target.data.name])

	if Input.is_action_just_pressed("E"):
		if not Global.selected_char:
			return
		var character = Global.selected_char
		character.rebuild_shader()
		SignalBus.message.emit("Shader for selected creature has been rebuilt!")

	if Input.is_action_just_pressed("X"):
		if not Global.selected_char:
			return
		var current_mp = Global.selected_char.get_stat("current_mp")
		SignalBus.message.emit("Current mp: %d" % current_mp)
		var current_ap = Global.selected_char.get_stat("current_ap")
		SignalBus.message.emit("Current ap: %d" % current_ap)

	if Input.is_action_just_pressed("L"):
		if not Global.selected_char:
			return
		Global.selected_char.data.level = 24
		while Global.selected_char.data.applied_level < 24:
			Global.selected_char.level_up()

	if Input.is_action_just_pressed("V"):
		if not Global.selected_char:
			return
		if Global.selected_char.data.level == Global.selected_char.data.applied_level:
			if Global.selected_char.data.level < 24:
				Global.selected_char.data.level += 1
		Global.selected_char.level_up()
		#Global.selected_char.restore_to_full()

	if Input.is_action_just_pressed("B"):
		var character = Global.selected_char
		if not character:
			return
		Global.bark_manager.display_bark(character)


	if Input.is_action_just_pressed("Backspace"):
		SignalBus.request_toggle_crisis.emit(Global.focus_char)

	if Input.is_action_just_pressed("Enter"):
			SignalBus.end_crisis_turn.emit()

	if Input.is_action_just_pressed("S"):
		if not Global.selected_char:
			return
		var window = Global.game_session.all_info_window
		window.tabs.set_current_tab(2)
		if window.visible == false:
			window.visible = true
		else:
			window.visible = false
			
	if Input.is_action_just_pressed("Inser"):
		Global.map_manager.change_map()
		print("map changed")


#func CharControls():
	#if not Global.focus_char:
		#return
#
	#if Input.is_action_just_pressed("Z"):
		#try_move_char_rel(0, -1)
#
	#if Input.is_action_just_pressed("S"):
		#try_move_char_rel(0, 1)
#
	#if Input.is_action_just_pressed("Q"):
		#try_move_char_rel(-1, 0)
#
	#if Input.is_action_just_pressed("D"):
		#try_move_char_rel(1, 0)

func _ready():
	wm = Global.world_manager
	cm = Global.crisis_manager
