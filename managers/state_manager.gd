extends Node
class_name StateManager

var wm = null

var game_state: GameState = null
#var current_map_id = ""


func next_uid(type: Enums.UIDType) -> int:
	if type == Enums.UIDType.CREATURE:
		return game_state.uid_state.get_creature_next()
	elif type == Enums.UIDType.ROOM:
		return game_state.uid_state.get_room_next()
	elif type == Enums.UIDType.BUILDING:
		return game_state.uid_state.get_building_next()
	elif type == Enums.UIDType.PARTY:
		return game_state.uid_state.get_party_next()
	elif type == Enums.UIDType.CONDITION:
		return game_state.uid_state.get_condition_next()
	elif type == Enums.UIDType.ITEM:
		return game_state.uid_state.get_item_next()
	elif type == Enums.UIDType.PROP:
		return game_state.uid_state.get_prop_next()
	push_error("Error: ID could not be successfully produced.")
	return -1


func register_party_to_state(party: Party) -> void:
	if not game_state:
		return
	var uid: int = party.get_uid()
	var existing: Party = game_state.get_party(uid)
	if existing:
		return
	game_state.parties_by_uid[uid] = party


func register_creature_to_state(creature: Creature) -> void:
	if not game_state:
		return
	var uid: int = creature.get_uid()
	var existing: Creature = game_state.get_creature(uid)
	if existing:
		return
	game_state.creatures_by_uid[uid] = creature


func register_prop_to_state(prop: Prop) -> void:
	if not game_state:
		return
	var uid: int = prop.get_uid()
	var existing: Prop = game_state.get_prop(uid)
	if existing:
		return
	game_state.props_by_uid[uid] = prop


func unregister_party_from_state(party: Party) -> void:
	if not game_state:
		return
	var uid: int = party.get_uid()
	game_state.parties_by_uid.erase(uid)


func unregister_creature_from_state(creature: Creature) -> void:
	if not game_state:
		return
	var uid: int = creature.get_uid()
	game_state.creatures_by_uid.erase(uid)


func unregister_prop_from_state(prop: Prop) -> void:
	if not game_state:
		return
	var uid: int = prop.get_uid()
	game_state.props_by_uid.erase(uid)


func get_creature_by_uid(uid: int) -> Creature:
	return game_state.get_creature(uid)


func get_party_by_uid(uid: int) -> Party:
	return game_state.get_party(uid)


func get_prop_by_uid(uid: int) -> Prop:
	return game_state.get_prop(uid)


func get_game_state() -> GameState:
	return game_state


func get_map_state(map_uid: int) -> MapState:
	if not game_state:
		push_warning("No game state!")
		return null
	if not game_state.map_states.has(map_uid):
		game_state.map_states[map_uid] = MapState.new(map_uid)
	return game_state.map_states[map_uid]
	

#func get_map_state(map_id: String) -> MapState:
	#if not game_state:
		#push_warning("No game state!")
		#return null
	#if not game_state.map_states.has(map_id):
		#game_state.map_states[map_id] = MapState.new()
	#return game_state.map_states[map_id]


#func get_map_delta(map_id: String) -> MapDelta:
	#var map_state = get_map_state(map_id)
	#if !map_state:
		#return null
	#var map_delta: MapDelta = map_state.map_delta
	#if map_delta:
		#return map_delta
	#else:
		#return null


## Registers the item batch to state.
func register_item_container(item_container: ItemContainer) -> void:
	if not game_state:
		return
	var uid: int = item_container.uid
	var state_ref_array = game_state.get_item_container(uid)
	if !state_ref_array:
		game_state.item_containers_by_uid[uid] = []
	game_state.item_containers_by_uid[uid].append(item_container)


## Registers the creature to both map and state.
func register_creature(creature: Creature) -> void:
	#wm.current_map.register_creature(creature)
	var map: Map = Global.map_manager.get_map_from_uid(creature.get_coords().w)
	map.register_creature(creature)
	register_creature_to_state(creature)


## Registers the prop to both map and state.
func register_prop(prop: Prop) -> void:
	var map: Map = Global.map_manager.get_map_from_uid(prop.get_coords().w)
	map.register_prop(prop)
	register_prop_to_state(prop)


func unregister_creature(creature: Creature) -> void:
	var map: Map = Global.map_manager.get_map_from_uid(creature.get_coords().w)
	map.unregister_creature(creature)
	unregister_creature_from_state(creature)


func unregister_prop(prop: Prop) -> void:
	var map: Map = Global.map_manager.get_map_from_uid(prop.get_coords().w)
	map.unregister_prop(prop)
	unregister_prop_from_state(prop)


func handle_prop_node(prop_node: PropNode) -> Prop:
	var map_state: MapState = get_map_state(prop_node.map.uid)
	var pos: Vector4i = Global.world_manager.pixels_to_tile(prop_node.global_position, prop_node.tilemap.id, prop_node.map.uid)
	var prop: Prop = map_state.original_prop_registry.get(pos) 
	
	if !prop:
		prop = Prop.new()
	prop.node = prop_node

	if !prop.data:
		prop.data = Library.get_prop(prop_node.prop_id).duplicate(true)
	else:
		if prop.data.current_hp <= 0:
			prop.destroy_self()
		else:
			if prop.data.pos != pos:
				prop_node.global_position = Global.world_manager.tile_to_pixels(pos)
	
	prop_node.data = prop.data
	prop_node.prop = prop
	
	map_state.original_prop_registry[pos] = prop
	prop.general_setup()
	prop.runtime_setup()
	register_prop(prop)
	return prop


#const SAVE_DIR: String = "user://saved/game_state"
const SAVE_DIR: String = "res://saved/game_state"
const SAVE_PREFIX: String = "game_state_"
const MAX_SAVES: int = 10


func save_time() -> void:
	var time: Vector4i = Global.time_manager.get_time()
	var time_state: TimeState = game_state.time_state
	
	time_state.days = time[0]
	time_state.hours = time[1]
	time_state.minutes = time[2]
	time_state.seconds = time[3]


func save_map_layers(map_data: MapData, map_state: MapState) -> void:
	var runtime_layers: Dictionary = Global.world_manager.layers
	var saved_layers: Array[SavedLayer] = map_state.layers

	saved_layers.clear()

	for layer_id in map_data.layer_ids:
		var runtime_layer: Dictionary = runtime_layers.get(map_data.root.uid, {}).get(layer_id, {})
		var contents: Dictionary = runtime_layer.get("contents", {})

		var saved_layer: SavedLayer = null

		for tile_pos in contents:
			var tile_contents: Array = contents[tile_pos]
			if !tile_contents.is_empty():
				var entry: SavedTileContents = SavedTileContents.new()
				entry.pos = tile_pos

				for element in tile_contents:
					if element is Entity:
						continue
					
					if element is Resource:
						entry.contents.append(element)
						#entry.contents.append(element.duplicate())

				if !entry.contents.is_empty():
					if !saved_layer:
						saved_layer = SavedLayer.new(layer_id)

					saved_layer.tiles.append(entry)

		if saved_layer:
			saved_layers.append(saved_layer)


func save_map(map: Map) -> MapState:
	var map_state: MapState = get_map_state(map.uid)
	map_state.creature_uids.clear()
	for creature in map.creatures:
		var uid: int = creature.get_uid()
		map_state.creature_uids.append(uid)
	map_state.prop_uids.clear()
	for prop in map.props:
		var uid: int = prop.get_uid()
		map_state.prop_uids.append(uid)
	return map_state


func save_game_state() -> bool:
	save_time()
	
	for map_data: MapData in Global.map_manager.get_all_map_data():
		var map: Map = map_data.root
		var map_state: MapState = save_map(map)
		save_map_layers(map_data, map_state)


	var err = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if err != OK:
		push_error("Failed to create save directory: %s" % err)
		return false

	var path = "%s/%s%d.tres" % [SAVE_DIR, SAVE_PREFIX, int(Time.get_unix_time_from_system())]
	err = ResourceSaver.save(game_state, path)
	if err != OK:
		push_error("Failed to save game state: %s" % err)
		return false

	print("GAME STATE SAVED: ", ProjectSettings.globalize_path(path))
	_prune_old_saves()
	return true


func _list_saves() -> Array[String]:
	var saves: Array[String] = []
	for file in DirAccess.get_files_at(SAVE_DIR):
		if file.begins_with(SAVE_PREFIX) and file.ends_with(".tres"):
			saves.append(file)
	saves.sort()  # oldest first
	return saves


func _prune_old_saves() -> void:
	var saves = _list_saves()
	while saves.size() > MAX_SAVES:
		DirAccess.remove_absolute(SAVE_DIR + "/" + saves.pop_front())


func load_time() -> void:
	var time: TimeState = game_state.time_state
	Global.time_manager.set_time(time.days, time.hours, time.minutes, time.seconds)


func load_game_state() -> bool:
	var saves = _list_saves()
	if saves.is_empty():
		print("No save file found.")
		return false

	var path = SAVE_DIR + "/" + saves.back()
	var loaded = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if loaded is not GameState:
		push_error("Failed to load a GameState from %s" % path)
		return false

	game_state = loaded
	print("GAME STATE LOADED: ", path)
	
	load_time()
	return true


const DIRS = [
	Vector4i(-1,0,0,0),
	Vector4i(1,0,0,0),
	Vector4i(0,-1,0,0),
	Vector4i(0,1,0,0),
]

const DIRS_3D = [
	Vector4i(-1,0,0,0),
	Vector4i(1,0,0,0),
	Vector4i(0,-1,0,0),
	Vector4i(0,1,0,0),
	Vector4i(0,0,-1,0),
	Vector4i(0,0,1,0)
]

func get_layer_by_id(id: int):
	var layers: Array[Node] = wm.current_map.get_children()
	for layer: Node in layers:
		if layer is TileMapLayer and layer.id == id:
			return layer
	return null


#func get_layer_by_id(id: int) -> TileMapLayer:
	#for layer in wm.current_map.get_children():
		#if layer.id == id:
			#return layer
	#return null


func build_buildings(map_uid: int) -> void:
	var map_state: MapState = get_map_state(map_uid)
	for room_uid in map_state.rooms:
		var room = map_state.rooms[room_uid]

		if room.building_uid != -1:
			continue

		_create_building_from_room(map_state, room_uid)


func _create_building_from_room(map_state: MapState, original_room_uid: int) -> void:
	var building_uid = next_uid(Enums.UIDType.BUILDING)

	var building: Building = Building.new()
	building.uid = building_uid
	building.rooms = []

	var visited: Dictionary[Vector4i, bool] = {}
	var stack: Array[Vector4i] = []
	var building_tiles = building.tiles

	# We start the building by appending a single tile from a room
	stack.append(map_state.rooms[original_room_uid].tiles[0])

	while stack.size() > 0:
		var tile: Vector4i = stack.pop_back()

		if visited.has(tile):
			continue
		visited[tile] = true

		var tile_data = wm.get_tile_data(tile)
		if not tile_data or not tile_data.get_custom_data("constructed"):
			continue

		building_tiles.append(tile)

		for dir in DIRS_3D:
			stack.append(tile + dir)

	map_state.buildings[building_uid] = building
	add_all_rooms_to_building(map_state, building)


func add_all_rooms_to_building(map_state: MapState, building: Building):

	var perimeter_uid = next_uid(Enums.UIDType.ROOM)

	var perimeter: Room = Room.new()
	perimeter.uid = perimeter_uid
	perimeter.owner_uid = -1
	perimeter.building_uid = building.uid
	perimeter.state = Enums.ConstructionState.INTACT
	perimeter.room_type = Enums.RoomType.PERIMETER
	perimeter.prop_locations = []
	perimeter.value = 0

	var added_rooms: Dictionary[int, bool] = {}

	for tile in building.tiles:
		if not map_state.tile_to_rooms.has(tile):
			perimeter.tiles.append(tile)
			map_state.tile_to_rooms[tile] = [perimeter_uid]
		else:
			for room_uid in map_state.tile_to_rooms[tile]:
				var room = map_state.rooms[room_uid]

				if room.building_uid == -1:
					room.building_uid = building.uid

				if not added_rooms.has(room_uid):
					added_rooms[room_uid] = true
					building.rooms.append(room_uid)

	if not perimeter.tiles.is_empty():
		map_state.rooms[perimeter_uid] = perimeter
		building.rooms.append(perimeter_uid)


func build_rooms(map_uid: int, start_layer_id: int) -> void:
	var map_state: MapState = get_map_state(map_uid)
	var current_layer_id: int = start_layer_id
	var current_layer: TileMapLayer = get_layer_by_id(start_layer_id)

	if _add_rooms_to_state_in_layer(map_state, current_layer):
		while true:
			current_layer_id += 1
			current_layer = get_layer_by_id(current_layer_id)
			if not current_layer or not _add_rooms_to_state_in_layer(map_state, current_layer):
				break

		current_layer_id = start_layer_id

		while true:
			current_layer_id -= 1
			current_layer = get_layer_by_id(current_layer_id)
			if not current_layer or not _add_rooms_to_state_in_layer(map_state, current_layer):
				break


func _add_rooms_to_state_in_layer(map_state: MapState, layer: TileMapLayer) -> bool:
	var layer_has_rooms: bool = false
	var tile_to_rooms = map_state.tile_to_rooms

	for x in range(wm.map_width):
		for y in range(wm.map_height):
			#var map_uid: int = layer.get_parent().uid if layer.get_parent() is Map else 0
			var map_uid: int = map_state.uid
			var start_tile: Vector4i = Vector4i(x, y, layer.id, map_uid)
			var tile_data = layer.get_cell_tile_data(Vector2i(x, y))

			if tile_data \
			and tile_data.get_custom_data("constructed") == true \
			and tile_data.get_custom_data("cover") == 0:

				var prop = wm.get_prop_at_pos(start_tile)

				if not tile_to_rooms.has(start_tile) and not (prop is Door):
					_add_room_to_state(map_state, layer, start_tile)
					layer_has_rooms = true

	return layer_has_rooms


func _add_room_to_state(map_state: MapState, layer: TileMapLayer, start_tile: Vector4i) -> void:
	var room_tiles: Array[Vector4i] = _flood_room(layer, start_tile)

	if room_tiles.is_empty():
		return

	var room_uid = next_uid(Enums.UIDType.ROOM)

	var room: Room = Room.new()
	room.uid = room_uid
	room.tiles = room_tiles
	room.owner_uid = -1
	room.building_uid = -1
	room.state = Enums.ConstructionState.INTACT
	room.room_type = Enums.RoomType.UNDEFINED
	room.prop_locations = []
	room.value = 0

	map_state.rooms[room_uid] = room

	for tile in room_tiles:
		var tile_data = layer.get_cell_tile_data(Vector2i(tile.x, tile.y))
		if not tile_data:
			continue

		var cover = tile_data.get_custom_data("cover")

		if cover == 0:
			# floor tiles are exclusive
			map_state.tile_to_rooms[tile] = [room_uid]
		else:
			# wall tiles can be shared
			if not map_state.tile_to_rooms.has(tile):
				map_state.tile_to_rooms[tile] = []
			map_state.tile_to_rooms[tile].append(room_uid)


func _flood_room(chosen_layer, start_tile: Vector4i) -> Array[Vector4i]:
	var start_data = chosen_layer.get_cell_tile_data(Vector2i(start_tile.x, start_tile.y))
	if not start_data or start_data.get_custom_data("cover") != 0:
		return []
	
	var stack = [start_tile]
	var visited: Dictionary[Vector4i, bool] = {}
	var result: Array[Vector4i] = []

	while stack.size() > 0:
		var tile = stack.pop_back()

		if visited.has(tile):
			continue
		visited[tile] = true

		var tile_2d: Vector2i = Vector2i(tile.x, tile.y)
		var tile_data = chosen_layer.get_cell_tile_data(tile_2d)
		if not tile_data:
			continue

		if not tile_data.get_custom_data("constructed"):
			continue

		var cover = tile_data.get_custom_data("cover")
		var prop = wm.get_prop_at_pos(tile)

		if cover == 0:
			result.append(tile)

			if prop is Door:
				continue

			for dir in DIRS:
				stack.append(tile + dir)

		elif cover > 0:
			result.append(tile)

	return result


func load_map_layers(map_data: MapData, map_state: MapState) -> void:
	var runtime_layers: Dictionary = Global.world_manager.layers
	for saved_layer: SavedLayer in map_state.layers:
		var runtime_layer: Dictionary = runtime_layers.get(map_data.root.uid, {}).get(saved_layer.layer_id, {})
		if runtime_layer.is_empty():
			continue
		for entry: SavedTileContents in saved_layer.tiles:
			runtime_layer["contents"][entry.pos] = entry.contents
			for element in entry.contents:
				if element is ItemContainer:
					var pos: Vector4i = Vector4i(entry.pos.x, entry.pos.y, saved_layer.layer_id, map_data.root.uid)
					Global.world_manager.add_item_visual(pos)


## Called by the map_manager on loading a map.
func load_map_state(map_data: MapData) -> void:
	var map: Map = map_data.root
	var map_uid: int = map.uid
	var map_state: MapState = get_map_state(map_uid)
	if map_state.data_dirty:
		var default_layer: int = 0
		build_rooms(map_uid, default_layer)
		build_buildings(map_uid)
		print("Rooms and buildings added to state.")
		map_state.data_dirty = false
	
	if map_state.initialized:
		load_map_layers(map_data, map_state)
		for creature_uid in map_state.creature_uids:
			var creature: Creature = get_creature_by_uid(creature_uid)
			if creature:
				Global.world_manager.spawner.spawn_creature(creature)
		for prop_uid in map_state.prop_uids:
			var prop: Prop = get_prop_by_uid(prop_uid)
			if prop:
				Global.world_manager.spawn_prop_from_handle(prop)



		for area_condition in map_state.area_conditions.values():
			area_condition.re_setup()
			#print("STATE AREA CONDITION")
			#print(area_condition.get_instance_id())
			#print(area_condition.uid)
			#print(area_condition.resource_path)


func create_new_game_state() -> void:
	game_state = GameState.new()
	if not game_state.uid_state:
		game_state.uid_state = UIDState.new()
	if not game_state.time_state:
		game_state.time_state = TimeState.new()


func _ready():
	wm = Global.world_manager
	if load_game_state():
		print("Loaded previous game.")
	else:
		create_new_game_state()
		print("Starting new game.")
