extends Node
class_name MapManager

const MAP_SPACING: int = 1000

var next_map_index: int = 0

var maps: Dictionary[int, MapData] = {}
var current_map_index: int = 0


func get_all_maps() -> Array[Map]:
	var result: Array[Map] =[]
	for map in maps.values():
		result.append(map.root)
	return result


func get_all_map_data() -> Array[MapData]:
	return maps.values()


func change_map() -> void:
	var current_map = get_current_map()
	var next_map: Map = get_next_map()
	if current_map == next_map:
		return
	var next_layer_track: Array[int] = get_current_map_layer_ids()
	Global.world_manager.change_map(next_map, next_layer_track)

## Assumes the creature is on a loaded map at the moment of call.
func get_map_of_creature(creature: Creature) -> Map:
	var creature_map_id: String = creature.data.map_id
	for map_data in maps.values():
		if map_data.root.id == creature_map_id:
			return map_data.root
	return null


func get_map_data_from_index(index: int) -> MapData:
	return maps[index]


func get_map_data_from_map_id(id: String) -> MapData:
	var map_data_array: Array[MapData] = get_all_map_data()
	for map_data in map_data_array:
		if map_data.name == id:
			return map_data
	return null


func get_map_by_id(map_id: String) -> Map:
	var all_maps: Array[Map] = get_all_maps()
	for map in all_maps:
		if map.id == map_id:
			return map
	return null


## Takes the index (usually 0 1 2 or 3) and returns the corresponding map.
func get_map_from_index(index: int) -> Map:
	var map_data: MapData = maps.get(index)
	if not map_data:
		return null
	return map_data.root


func get_current_map_layer_ids() -> Array[int]:
	return maps[current_map_index].layer_ids


func get_map_layer_from_layer_id(layer_id: int, map_id: String) -> TileMapLayer:
	var map: Map = get_map_by_id(map_id)
	for layer in map.layers:
		if layer.id == layer_id:
			return layer
	return null


func get_map_index(coords: Vector3i) -> int:
	@warning_ignore("integer_division")
	return coords.z / 1000


func get_map_data_from_coords(coords: Vector3i) -> MapData:
	var map_index: int = get_map_index(coords)
	return get_map_data_from_index(map_index)


func get_map_from_coords(coords: Vector3i) -> Map:
	var map_index: int = get_map_index(coords)
	return get_map_from_index(map_index)


func get_current_map() -> Map:
	return maps[current_map_index].root


func get_current_map_data() -> MapData:
	return maps[current_map_index]


func get_next_map() -> Map:
	var map_keys: Array[int] = maps.keys()

	if map_keys.is_empty():
		return null

	var current_position: int = map_keys.find(current_map_index)

	current_position += 1
	if current_position >= map_keys.size():
		current_position = 0

	current_map_index = map_keys[current_position]
	return maps[current_map_index].root


func load_map(map_id: String) -> MapData:
	var new_map: Map = Library.get_map(map_id)
	Global.game_session.world_container.add_child(new_map)
	var map_data: MapData = setup_map(new_map)
	
	# We set this map as the current map IF there isn't one yet.
	if not Global.world_manager.current_map:
		Global.world_manager.current_map = new_map
		Global.world_manager.layer_track = get_current_map_layer_ids()
	
	Global.state_manager.load_map_state(map_data)
	return map_data


## Assuming we get here from something like Library.get_map("region2")
func setup_map(map: Map) -> MapData:
	var map_data: MapData = create_map_data(map)
	map.clear_data()
	Global.world_manager.add_map_data(map_data.root, map_data.layer_ids)
	#Global.world_manager.setup_ai_zones()
	Global.world_manager.determine_size(map)
	map.map_ready = true
	SignalBus.map_ready.emit(map)
	return map_data


func offset_layers(element: Node, offset: int) -> void:
	for child in element.get_children():
		if child is TileMapLayer:
			var child_id = child.get("id")
			if child_id:
				child.id += offset
		offset_layers(child, offset)


func create_map_data(map: Map) -> MapData:
	var new_map_data: MapData = MapData.new()

	new_map_data.id = next_map_index
	new_map_data.base_z = next_map_index * MAP_SPACING

	offset_layers(map, new_map_data.base_z)

	new_map_data.root = map
	new_map_data.name = map.id

	for child in map.get_children():
		if child is TileMapLayer and child.get("id"):
			new_map_data.layer_ids.append(child.id)

	maps[next_map_index] = new_map_data
	next_map_index += 1

	return new_map_data


func transfer_creature(creature: Creature, origin_map: Map, destination_map: Map) -> void:
	origin_map.unregister_creature(creature)
	destination_map.register_creature(creature)


func remove_map(map_id: int) -> void:
	var current_map_id = Global.world_manager.current_map.id
	
	var map_data: MapData = maps.get(map_id)
	if map_data == null:
		return

	Global.state_manager.save_map(map_data.root)

	var removed_map_id = map_data.root.id
	if removed_map_id == current_map_id:
		change_map()
	
	Global.world_manager.remove_map_data(map_data.layer_ids)

	map_data.root.free()

	maps.erase(map_id)


func _ready() -> void:
	pass # Replace with function body.
