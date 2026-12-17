extends Node
class_name WorldManager

var layers: Dictionary = {}
var layer_links: Dictionary = {}
var ai_zones: Dictionary = {}

var layer_track: Array[int] = []
var current_layer: int = 0

var current_tile_map_layer: TileMapLayer = null
var current_map: Map = null
var map_width: int
var map_height: int

#var map_state = null
#var map_ready: bool = false

var spawner: Spawner


var target_highlights = []

var PathPreviewScene = preload("res://interface/local_map/path_preview.tscn")
var path_preview: Node2D = null

var preview_visualized_rects: Array[ColorRect] = []
var preview_visualized_lines: Array[Line2D] = []

var committed_visualized_rects: Array[ColorRect] = []
var committed_visualized_lines: Array[Line2D] = []

var VFX_scenes: Array = []

@onready var selection_highlight = load("res://interface/local_map/selection_highlight/selection_highlight.tscn").instantiate()
@onready var hover_tile = load("res://interface/local_map/hover_tile_indicator/hover_tile_indicator.tscn").instantiate()

enum ElementPriority {
	CREATURE = 4,
	ITEM = 3,
	PROP = 2,
	AREA_CONDITION = 1
}

func _process(_delta):
	if get_viewport().gui_get_hovered_control():
		hover_tile.stop_drawing()
		path_preview.clear_all()
		return

	if not current_map:
		return

	hover_tile.start_drawing()
	var tile_under_cursor = get_hovered_tile()
	Global.game_session.handle_world_hover(tile_under_cursor)
	if Global.game_session.activity_handler:
		return
	if Global.crisis_manager.crisis_mode and Global.selected_char == Global.focus_char:
		preview_path(tile_under_cursor)


func get_current_map_id() -> String:
	if not current_map:
		return ""
	
	return current_map.id


func get_current_map_uid() -> int:
	if not current_map:
		return 0
	return current_map.uid


func get_current_layer() -> int:
	return current_layer



#func spawn_prop(prop: Prop) -> Prop:
	#for layer in current_map.get_children():
		#print("layer id: %d" % layer.id)
		#if layer.id == prop.pos.z:
			#layer.props.add_child(prop)
			#prop.global_position = tile_to_pixels(prop.pos)
			#prop.initialize()
			#break
#
	#return prop
#
#
#func spawn_prop_at_pos(prop: Prop, pos: Vector4i) -> Prop:
	#prop.is_runtime = true
	#prop.pos = pos
#
	#for layer in current_map.get_children():
		#print("layer id: %d" % layer.id)
		#if layer.id == pos.z:
			#layer.props.add_child(prop)
			#prop.global_position = tile_to_pixels(pos)
			#prop.initialize()
			#break
#
	#Global.state_manager.add_prop_to_delta(prop)
	#return prop


#func register_prop(prop: Prop) -> void:
	#current_map.register_prop(prop)
	#Global.state_manager.register_prop(prop)


func spawn_prop_from_handle(prop: Prop) -> Prop:
	if !prop.data:
		push_error("Missing data inside prop.")
		return
	if !prop.data.is_runtime:
		return
	var prop_scene = preload("res://entities/props/prop.tscn")
	var prop_node: PropNode = prop_scene.instantiate()
	prop.node = prop_node
	prop_node.prop = prop
	prop_node.data = prop.data
	
	var pos = prop.data.pos

	for layer in current_map.get_children():
		print("layer id: %d" % layer.id)
		if layer.id == pos.z:
			layer.add_child(prop_node)
			prop_node.global_position = tile_to_pixels(pos)
			break

	prop.runtime_setup()
	Global.state_manager.register_prop(prop)

	return prop


func spawn_prop_at_pos_from_data(prop_data: PropData, pos: Vector4i, ctx: Context = null) -> Prop:
	var prop: Prop = Prop.new()
	var prop_scene = preload("res://entities/props/prop.tscn")
	var prop_node: PropNode = prop_scene.instantiate()
	var prop_data_inst: PropData = prop_data.duplicate()
	
	prop.data = prop_data_inst
	prop.node = prop_node
	prop_data_inst.is_runtime = true
	prop_data_inst.pos = pos
	prop_node.prop = prop
	prop_node.data = prop_data_inst

	for layer in current_map.get_children():
		print("layer id: %d" % layer.id)
		if layer.id == pos.z:
			layer.add_child(prop_node)
			prop_node.global_position = tile_to_pixels(pos)
			break
	
	prop.general_setup(ctx)
	prop.runtime_setup()
	Global.state_manager.register_prop(prop)

	return prop


func get_entity_at_pos(pos: Vector4i):
	var layer_pos = Vector2i(pos.x, pos.y)
	var pos_contents = layers[pos.w][pos.z]["contents"].get(layer_pos)
	if pos_contents:
		for element in pos_contents:
			if element is Creature:
				return element
			if element is Prop:
				return element
	return null


func get_prop_at_pos(pos: Vector4i) -> Prop:
	var layer_pos = Vector2i(pos.x, pos.y)
	if layers[pos.w][pos.z]["contents"].has(layer_pos):
		for element in layers[pos.w][pos.z]["contents"][layer_pos]:
			if element is Prop:
				return element
	return null

func get_creature_at_pos(coords: Vector4i) -> Creature:
	var layer_coords = Vector2i(coords.x, coords.y)
	if layers[coords.w][coords.z]["contents"].has(layer_coords):
		var tile: Array = layers[coords.w][coords.z]["contents"][layer_coords]
		for element in tile:
			if element is Creature:
				return element
	return null


#func move_prop(old_pos: Vector4i, new_pos: Vector4i):
	#var old_prop = get_prop_at_pos(old_pos)
	#var new_prop = spaw(old_prop.scene, new_pos)
	#new_prop.current_hp = old_prop.current_hp
	#new_prop.is_active = old_prop.is_active
	#old_prop.destroy_self()

func determine_size(map: Map):
	for child in map.get_children():
		if child is TileMapLayer:
			var tile_map_limits = child.get_used_rect()
			map_width = tile_map_limits.size.x
			map_height = tile_map_limits.size.y
			return

func get_tile_data(tile: Vector4i):
	return layers[tile.w][tile.z]["tile_map"].get_cell_tile_data(Vector2i(tile.x, tile.y))

func set_tile_move_cost(tile: Vector4i, cost: float) -> void:
	layers[tile.w][tile.z]["move_cost"][Vector2i(tile.x, tile.y)].set(cost)

func get_tile_move_cost(tile: Vector4i) -> float:
	return layers[tile.w][tile.z]["move_cost"].get(Vector2i(tile.x, tile.y), 1)

func get_tile_contents(tile: Vector4i) -> Array:
	var layer_tile = Vector2i(tile.x, tile.y)
	var contents = layers[tile.w][tile.z]["contents"]

	var result = contents.get(layer_tile)
	if result == null:
		result = []
		contents[layer_tile] = result

	return result


func change_tile_move_cost(tile: Vector4i, new_cost: float) -> void:
	var layer_tile = Vector2i(tile.x, tile.y)
	layers[tile.w][tile.z]["move_cost"][layer_tile] = new_cost


func clear_data() -> void:
	current_map.map_ready = false
	layers.clear()
	layer_links.clear()
	ai_zones.clear()


func add_map_data(map: Map, layer_ids: Array[int]) -> void:
	setup_layers(map)
	setup_ramps(map.uid, layer_ids)


func remove_map_data(map_uid: int, layer_ids: Array[int]) -> void:
	remove_layers(map_uid, layer_ids)
	remove_layer_links(map_uid, layer_ids)


func remove_layers(map_uid: int, layer_ids: Array[int]) -> void:
	if not layers.has(map_uid):
		return
	for layer_id in layers[map_uid].keys():
		if layer_id in layer_ids:
			layers[map_uid].erase(layer_id)
	if layers[map_uid].is_empty():
		layers.erase(map_uid)


func remove_layer_links(map_uid: int, layer_ids: Array[int]) -> void:
	if not layer_links.has(map_uid):
		return
	for layer_id in layer_links[map_uid].keys():
		if layer_id in layer_ids:
			layer_links[map_uid].erase(layer_id)
	if layer_links[map_uid].is_empty():
		layer_links.erase(map_uid)


func can_fit_at(anchor: Vector2i, entity_size: Vector2i, map_rect: Rect2i, base_astar: AStarGrid2D) -> bool:
	for x in range(entity_size.x):
		for y in range(entity_size.y):
			var tile: Vector2i = anchor + Vector2i(x, y)

			if not map_rect.has_point(tile):
				return false

			if base_astar.is_point_solid(tile):
				return false

	return true


func build_astar_array(layer: TileMapLayer) -> Array[AStarGrid2D]:
	var path_maps: Array[AStarGrid2D] = []

	#for size in range(6):
	for size in range(2):
		var astar: AStarGrid2D = AStarGrid2D.new()

		astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		astar.region = layer.get_used_rect()
		astar.cell_size = Vector2(Global.TILE_SIZE, Global.TILE_SIZE)
		astar.update()

		path_maps.append(astar)
		
	return path_maps


func setup_layers(map: Map):
	if not layers.has(map.uid):
		layers[map.uid] = {}
	for child in map.get_children():
		if child is TileMapLayer:
			var layer = child
			var id = layer.id
			var contents = {};
			var occupied = {};
			var cover = {};
			var move_cost = {};
			var hit_points = {};
			var item_visual = {};
			var path_maps: Array[AStarGrid2D] = build_astar_array(layer)

			layers[map.uid][id] = {
				"tile_map": layer,
				"noise_map": path_maps[0],
				"path_map": path_maps[1],
				#"path_map_2": path_maps[2],
				#"path_map_3": path_maps[3],
				#"path_map_4": path_maps[4],
				#"path_map_5": path_maps[5],

				"contents": contents,
				"occupied": occupied,
				"cover": cover,
				"move_cost": move_cost,
				"hit_points": hit_points,
				"item_visual": item_visual
			}

			var rect: Rect2i = layer.get_used_rect()

			for x in range(rect.position.x, rect.position.x + rect.size.x):
				for y in range(rect.position.y, rect.position.y + rect.size.y):
					var coords = Vector2i(x, y)
					var source_id: int = layer.get_cell_source_id(coords)

					if source_id != -1 and not layer.tile_set.has_source(source_id):
						print("Invalid tile reference: layer=", layer.name, " coords=", coords, " source_id=", source_id)
						continue

					var tile_data = layer.get_cell_tile_data(coords)
					if tile_data:
						var tile_cover = tile_data.get_custom_data("cover")
						if tile_cover == 4:
							layers[map.uid][id]["cover"][coords] = Enums.Cover.FULL
							path_maps[0].set_point_weight_scale(coords, 10.0) # noise map
							path_maps[1].set_point_solid(coords, true) # 1x1 path map

			#for size in range(2, 5): # writing the path maps for larger entity sizes
				#var size_astar: AStarGrid2D = path_maps[size]
#
				#for x in range(rect.position.x, rect.position.x + rect.size.x):
					#for y in range(rect.position.y, rect.position.y + rect.size.y):
						#var anchor: Vector2i = Vector2i(x, y)
#
						#if not can_fit_at(anchor, Vector2i(size, size), rect, path_maps[1]):
							#size_astar.set_point_solid(anchor, true)

	if not layers.is_empty() and not current_tile_map_layer:
		current_layer = 0
		current_tile_map_layer = layers[map.uid][current_layer]["tile_map"]


func setup_ramps(map_uid: int, layer_ids: Array[int]) -> void:
	if not layer_links.has(map_uid):
		layer_links[map_uid] = {}
	for z in layer_ids:
		var layer: TileMapLayer = layers[map_uid][z]["tile_map"]
		var used_rect: Rect2i = layer.get_used_rect()
		layer_links[map_uid][z] = {}

		for x in range(used_rect.position.x, used_rect.end.x):
			for y in range(used_rect.position.y, used_rect.end.y):
				var pos: Vector2i = Vector2i(x, y)
				var source_id: int = layer.get_cell_source_id(pos)

				if source_id == -1:
					continue

				if not layer.tile_set.has_source(source_id):
					print("Invalid tile source in ramp setup: layer=", layer.name,
						" z=", z,
						" pos=", pos,
						" source_id=", source_id)
					continue

				var tile_data = layer.get_cell_tile_data(pos)
				if tile_data == null:
					continue

				if tile_data.get_custom_data("ramp_up"):
					var up_z: int = z + 1
					if layers.has(map_uid) and layers[map_uid].has(up_z):
						if not layer_links[map_uid][z].has(pos):
							layer_links[map_uid][z][pos] = []
						layer_links[map_uid][z][pos].append([up_z, pos])

				if tile_data.get_custom_data("ramp_down"):
					var down_z: int = z - 1
					if layers.has(map_uid) and layers[map_uid].has(down_z):
						if not layer_links[map_uid][z].has(pos):
							layer_links[map_uid][z][pos] = []
						layer_links[map_uid][z][pos].append([down_z, pos])


func setup_ai_zones():
	if not ai_zones.has(current_map.uid):
		ai_zones[current_map.uid] = {}
	for layer in current_map.get_children():
		if layer is TileMapLayer:
			var id = layer.id
			for child in layer.get_children():
				if child is ZonePainter:
					ai_zones[current_map.uid][id] = child.zones


func get_reachable_tiles_3D_with_diagonals(start: Vector4i, max_cost: float) -> Array[Vector4i]:
	var visited: Dictionary = {}
	var reachable: Array[Vector4i] = []
	var open := [ { "pos": start, "cost": 0.0 } ]

	var cardinal_dirs := [
		Vector2i.LEFT,
		Vector2i.RIGHT,
		Vector2i.UP,
		Vector2i.DOWN
	]
	var diagonal_dirs := [
		Vector2i(-1, -1),
		Vector2i(-1, 1),
		Vector2i(1, -1),
		Vector2i(1, 1)
	]

	while open.size() > 0:
		var current = open.pop_front()
		var pos: Vector4i = current.pos
		var cost: float = current.cost

		if visited.has(pos) and visited[pos] <= cost:
			continue

		visited[pos] = cost
		reachable.append(pos)

		var z := pos.z
		var xy: Vector2i = Vector2i(pos.x, pos.y)
		var astar := layers[pos.w][pos.z]["path_map"] as AStarGrid2D

		# Cardinal neighbors (1.0x cost)
		for dir in cardinal_dirs:
			var neighbor_xy = xy + dir
			var neighbor: Vector4i = Vector4i(neighbor_xy.x, neighbor_xy.y, z, pos.w)

			if not astar.region.has_point(neighbor_xy):
				continue
			if astar.is_point_solid(neighbor_xy):
				continue

			var move_cost := astar.get_point_weight_scale(neighbor_xy)
			if move_cost <= 0:
				continue

			var new_cost := cost + move_cost
			if new_cost <= max_cost:
				open.append({ "pos": neighbor, "cost": new_cost })

		# Diagonal neighbors (1.5x cost)
		for dir in diagonal_dirs:
			var neighbor_xy = xy + dir
			var neighbor: Vector4i = Vector4i(neighbor_xy.x, neighbor_xy.y, z, pos.w)

			if not astar.region.has_point(neighbor_xy):
				continue
			if astar.is_point_solid(neighbor_xy):
				continue

			var side1: Vector2i = Vector2i(dir.x, 0)
			var side2: Vector2i = Vector2i(0, dir.y)
			if astar.is_point_solid(xy + side1) or astar.is_point_solid(xy + side2):
				continue

			var move_cost := astar.get_point_weight_scale(neighbor_xy)
			if move_cost <= 0:
				continue

			var new_cost := cost + move_cost * 1.5
			if new_cost <= max_cost:
				open.append({ "pos": neighbor, "cost": new_cost })

		# Vertical ramps/stairs
		if layer_links.has(pos.w) and layer_links[pos.w].has(pos.z) and layer_links[pos.w][pos.z].has(xy):
			for link in layer_links[pos.w][pos.z][xy]:
				var new_z = link[0]
				var new_xy = link[1]
				var neighbor: Vector4i = Vector4i(new_xy.x, new_xy.y, new_z, pos.w)

				var new_astar = layers[neighbor.w][neighbor.z]["path_map"]
				if not new_astar.region.has_point(new_xy):
					continue
				if new_astar.is_point_solid(new_xy):
					continue

				var move_cost = new_astar.get_point_weight_scale(new_xy)
				if move_cost <= 0:
					continue

				var new_cost = cost + move_cost  # Optional: stairs might be more expensive
				if new_cost <= max_cost:
					open.append({ "pos": neighbor, "cost": new_cost })

	reachable.erase(start)
	return reachable


## @deprecated: use get_tile_occupied(tile: Vector4i) instead
func is_tile_occupied(coords):
	if layers[get_current_map_uid()][current_layer]["occupied"][coords.vec2]:
		return true


#func show_reachable_tiles():
	#if not Global.selected_char:
		#return
	#var character = Global.selected_char
	#for coords in character.reachable_tiles:
		#if coords.z != current_layer:
			#continue
		#var coords_2d = Vector2i(coords[0], coords[1])
		#var painted_scene = preload("res://interface/local_map/painted_tile_effect.tscn")
		#var painted_instance = painted_scene.instantiate()
		#painted_instance.add_to_group("reachable_overlay")
		#
		#var tilemap = layers[get_current_map_uid()][current_layer]["tile_map"]
		#var world_pos = tilemap.map_to_local(coords_2d)
		#painted_instance.position = world_pos
		#
		#tilemap.add_child(painted_instance)


#func clear_reachable_tiles():
	#for node in get_tree().get_nodes_in_group("reachable_overlay"):
		#node.queue_free()


#func build_reachable_tiles():
	#if not Global.focus_char:
		#return
	#var char = Global.focus_char
	#var size = char.get_stat("current_mp")
	#var coords = get_char_coords(char)
	##char.data.reachable_tiles = get_reachable_tiles_with_diagonals(layers[coords.vec3.z]["path_map"], coords.vec2, size)
	#char.reachable_tiles = get_reachable_tiles_3D_with_diagonals(coords.vec3, size)


func add_item_visual(coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	if not layers[coords.w][coords.z]["item_visual"].has(layer_coords): # Meaning there's no visual (it's not an array!)
		var visual_scene = preload("res://items/item_scene.tscn")
		var visual_instance = visual_scene.instantiate()
		visual_instance.position = current_tile_map_layer.map_to_local(layer_coords)
		current_tile_map_layer.add_child(visual_instance)
		layers[coords.w][coords.z]["item_visual"][layer_coords] = visual_instance


func update_layer_visibility():
	var map_uid: int = get_current_map_uid()
	for key in layers.keys():
		for layer_id in layers[key].keys():
			var layer_data = layers[key][layer_id]
			if layer_data:
				layer_data["tile_map"].visible = (key == map_uid and layer_id == current_layer)


func change_map(next_map: Map, next_layer_track: Array[int]) -> void:
	current_map = next_map
	layer_track = next_layer_track
	current_layer = 0
	change_layer(0)
	SignalBus.update_visibility.emit(current_map.uid, current_layer)


func change_layer(direction: int):
	if layers.is_empty():
		return
		
	var index = layer_track.find(current_layer)
	if index == -1:
		index = 0
	
	index = clamp(index + direction, 0, layer_track.size() - 1)
	current_layer = layer_track[index]
	current_tile_map_layer = layers[get_current_map_uid()][current_layer]["tile_map"]
	update_layer_visibility()
	#creatures_visible_if_on_layer()
	print("Layer %d" % current_layer)
	SignalBus.message.emit("Layer %d" % current_layer)
	SignalBus.update_visibility.emit(current_map.uid, current_layer)
	selection_highlight.update_selection_highlight()


#func change_layer(direction: int):
	#if layers.is_empty():
		#return
		#
	#var ids = layers.keys()
	#ids.sort()
#
	#var index = ids.find(current_layer)
	#if index == -1:
		#index = 0
	#
	#index = clamp(index + direction, 0, ids.size() - 1)
	#current_layer = ids[index]
	#update_layer_visibility()
	#current_tile_map_layer = layers[get_current_map_uid()][current_layer]["tile_map"]
	#selection_highlight.update_selection_highlight()
	#print("Layer %d" % current_layer)
	#SignalBus.message.emit("Layer %d" % current_layer)


func turn_path_from_pixels_to_tiles(path: Array[Vector4i], tile_size: int = Global.TILE_SIZE):
	var tile_path = []
	for element in path:
		@warning_ignore("integer_division")
		tile_path.append(Vector4i(element.x / tile_size, element.y / tile_size, element.z, element.w))
	
	return tile_path


func calculate_path_cost_3D_simple(path) -> float:
	if path.size() <= 1:
		return 0.0
	
	var total_cost = 0.0

	for i in range(1, path.size()):
		var prev = path[i - 1]
		var curr = path[i]

		var prev_tile = Vector2i(prev.x, prev.y)
		var curr_tile = Vector2i(curr.x, curr.y)
		var delta = curr_tile - prev_tile

		var step_cost: float = get_tile_move_cost(curr)
		var is_diagonal = abs(delta.x) == 1 and abs(delta.y) == 1 and prev.z == curr.z
		if is_diagonal:
			step_cost *= 1.5

		# vertical movement
		elif prev.z != curr.z:
			step_cost *= 2.0

		total_cost += step_cost
	
	return total_cost


## Returns an array of floats: movement cost per segment
func turn_path_array_into_cost_array(path: Array) -> Array:
	
	var segment_costs: Array = []

	if path.size() <= 1:
		return segment_costs

	for i in range(1, path.size()):
		var prev = path[i - 1]
		var curr = path[i]

		var prev_tile = Vector2i(prev.x, prev.y)
		var curr_tile = Vector2i(curr.x, curr.y)
		var delta = curr_tile - prev_tile

		var step_cost: float = get_tile_move_cost(curr)
		var is_diagonal = abs(delta.x) == 1 and abs(delta.y) == 1 and prev.z == curr.z
		if is_diagonal:
			step_cost *= 1.5

		# vertical movement
		elif prev.z != curr.z:
			step_cost *= 2.0

		segment_costs.append(step_cost)

	return segment_costs


func find_path_index_by_cost(path, move_budget):
	"takes a path array, a movement budget, and returns the indice of the portion of the path that can be paid for"
	if move_budget <= 0:
		return 0

	var accumulated_cost = 0.0
	for i in range(path.size() - 1):
		var current_tile = path[i]
		var next_tile = path[i + 1]

		var dx = abs(next_tile[0] - current_tile[0])
		var dy = abs(next_tile[1] - current_tile[1])
		var step_cost = 1.5 if (dx > 0 and dy > 0) else 1.0 # should modify and centralize this logic when I introduce difficult terrain
		
		if accumulated_cost + step_cost > move_budget:
			return i
		accumulated_cost += step_cost
	
	return path.size() - 1


func path_to_adjacency(origin: Vector4i, goal: Vector4i, distance: int):
	var layer_origin = Vector2i(origin.x, origin.y)
	var layer_goal = Vector2i(goal.x, goal.y)
	
	var origin_path_map = layers[origin.w][origin.z]["path_map"]
	var goal_path_map = layers[goal.w][goal.z]["path_map"]
	
	# making characters non-blocking since Godot 4.6 doesn't like that anymore
	origin_path_map.set_point_solid(layer_origin, false)
	goal_path_map.set_point_solid(layer_goal, false)
	
	var path = null
	@warning_ignore("unused_variable")
	var tile_path = null
	path = get_multi_level_path(origin, goal, true)
	#tile_path = turn_path_from_pixels_to_tiles(path)
	
	# making characters blocking again
	origin_path_map.set_point_solid(layer_origin, true)
	goal_path_map.set_point_solid(layer_goal, true)
	
	if path.is_empty():
		print("No path found!")
		return

	path.reverse()
	for i in range(distance):
		path.pop_back()

	return path


## finds best path from creature to a tile/entity at X distance of target.
## o(rigin) and t(arget) can both be either Vector3 or Entity.
func path_to_target_adjacency(o, t, distance):
	var origin_solid: bool = false
	var target_solid: bool = false

	var origin: Vector4i
	var target: Vector4i

	if o is Vector4i:
		origin = o
	elif o.has_method("get_coords"):
		origin = o.get_coords()
	else:
		return
	
	if t is Vector4i:
		target = t
	elif t.has_method("get_coords"):
		target = t.get_coords()
	else:
		return
	
	var layer_origin = Vector2i(origin.x, origin.y)
	var layer_target = Vector2i(target.x, target.y)
	
	var origin_path_map = layers[origin.w][origin.z]["path_map"]
	var target_path_map = layers[target.w][target.z]["path_map"]
	

	if origin_path_map.is_point_solid(layer_origin):
		origin_solid = true
	if target_path_map.is_point_solid(layer_target):
		target_solid = true
	
	# Making characters non-blocking.
	if origin_solid:
		origin_path_map.set_point_solid(layer_origin, false)
	if target_solid:
		target_path_map.set_point_solid(layer_target, false)
	
	var path = null
	# We look for a path from the target to the origin.
	path = get_multi_level_path(origin, target, true)
	
	# Making characters blocking again.
	if origin_solid:
		origin_path_map.set_point_solid(layer_origin, true)
	if target_solid:
		target_path_map.set_point_solid(layer_target, true)
	
	if path.is_empty():
		print("No path found!")
		return

	# We reverse the path so we have one that starts from the origin to the target, and remove the distance.
	path.reverse()
	var size: int = path.size()
	for i in range(distance):
		if i > 0:
			var to_be_accessed: int = -i - 1
			if -to_be_accessed > size:
				break
			if not WorldMath.has_line_of_sight_tile(path[to_be_accessed], path[-1], true):
				break
			#if not WorldMath.has_line_of_sight_tile(path[-i - 1], path[-1], true):
				#break
		path.pop_back()
		size -= 1

	return path

### finds best path from creature to a tile/entity at X distance of target
#func path_to_target_adjacency(creature, target, distance):
	#var origin_solid: bool = false
	#var goal_solid: bool = false
#
	#var goal = creature.get_coords()
	#var origin: Vector4i
	#if target is Vector4i:
		#origin = target
	#elif target is Entity:
		#origin = target.get_coords()
	#else:
		#return
	#
	#var layer_goal = Vector2i(goal.x, goal.y)
	#var layer_origin = Vector2i(origin.x, origin.y)
	#
	#var origin_path_map = layers[origin.w][origin.z]["path_map"]
	#var goal_path_map = layers[goal.w][goal.z]["path_map"]
	#
#
	#if origin_path_map.is_point_solid(layer_origin):
		#origin_solid = true
	#if goal_path_map.is_point_solid(layer_origin):
		#goal_solid = true
	#
	## making characters non-blocking
	#if origin_solid:
		#origin_path_map.set_point_solid(layer_origin, false)
	#if goal_solid:
		#goal_path_map.set_point_solid(layer_goal, false)
	#
	#var path = null
	#path = get_multi_level_path(origin, goal, true)
	#
	## making characters blocking again
	#if origin_solid:
		#origin_path_map.set_point_solid(layer_origin, true)
	#if goal_solid:
		#goal_path_map.set_point_solid(layer_goal, true)
	#
	#if path.is_empty():
		#print("No path found!")
		#return
#
	#path.reverse()
	#for i in range(distance):
		#path.pop_back()
#
	#return path


func get_multi_level_path_for_creature(creature: Creature, goal: Vector4i, allow_occupied_goal: bool = false, easy_doors: bool = false) -> Array[Vector4i]:
	if easy_doors:
		Global.door_manager.prepare_doors_for_pathfinding()
	var coords = creature.get_coords()
	#var layer_coords = Vector2i(coords.x, coords.y)
	#layers[coords.w][coords.z]["path_map"].set_point_solid(layer_coords, false)
	var path: Array[Vector4i] = get_multi_level_path(coords, goal, allow_occupied_goal)
	#layers[coords.w][coords.z]["path_map"].set_point_solid(layer_coords, true)
	if easy_doors:
		Global.door_manager.reset_doors_to_previous_state()
	return path


## returns path array of steps to goal tile by tile in Vector4i format.
func get_multi_level_path(start: Vector4i, goal: Vector4i, allow_occupied_goal: bool = false) -> Array[Vector4i]:
	
	var start_was_occupied: bool = false
	var goal_was_occupied: bool = false
	var start_xy: Vector2i = Vector2i(start.x, start.y)
	var goal_xy: Vector2i = Vector2i(goal.x, goal.y)

	if layers[start.w][start.z]["path_map"].is_point_solid(start_xy):
		start_was_occupied = true
		layers[start.w][start.z]["occupied"][start_xy] = false
		layers[start.w][start.z]["path_map"].set_point_solid(start_xy, false)

	if allow_occupied_goal and layers[goal.w][goal.z]["path_map"].is_point_solid(goal_xy):
		goal_was_occupied = true
		layers[goal.w][goal.z]["occupied"][goal_xy] = false
		layers[goal.w][goal.z]["path_map"].set_point_solid(goal_xy, false)

	var path_array: Array = []
	var visited: Dictionary = {}
	var success = _find_recursive_path(start, goal, path_array, visited)

	if start_was_occupied:
		layers[start.w][start.z]["occupied"][start_xy] = true
		layers[start.w][start.z]["path_map"].set_point_solid(start_xy, true)

	if goal_was_occupied:
		layers[goal.w][goal.z]["occupied"][goal_xy] = true
		layers[goal.w][goal.z]["path_map"].set_point_solid(goal_xy, true)

	if not success:
		return []

	var full_path: Array[Vector4i] = []
	for segment in path_array:
		full_path.append_array(segment)

	return full_path


## Returns if a tile is occupied or not
func get_tile_occupied(tile: Vector4i) -> bool:
	var tile_coords: Vector2i = Vector2i(tile.x, tile.y)
	var layer = layers.get(tile.w, {}).get(tile.z)
	
	if layer == null:
		push_error("no layer")
		return false
	
	var occupied = layer.get("occupied")
	if occupied == null:
		return false
	
	return occupied.get(tile_coords, false)


func get_hovered_tile() -> Vector4i:
	if not current_tile_map_layer:
		return Vector4i(0, 0, 0, 0)
	var screen_mouse_pos = get_viewport().get_mouse_position()
	var canvas_transform = get_viewport().get_canvas_transform()
	var world_mouse_pos = canvas_transform.affine_inverse() * screen_mouse_pos
	var coords_2d = Vector2i(current_tile_map_layer.local_to_map(world_mouse_pos))
	return Vector4i(coords_2d.x, coords_2d.y, current_layer, get_current_map_uid())


func get_tile_coords_under_cursor() -> Vector4i:
	if not current_tile_map_layer:
		return Vector4i(0, 0, 0, 0)
	var screen_mouse_pos = get_viewport().get_mouse_position()
	var canvas_transform = get_viewport().get_canvas_transform()
	var world_mouse_pos = canvas_transform.affine_inverse() * screen_mouse_pos
	var coords_2d = Vector2i(current_tile_map_layer.local_to_map(world_mouse_pos))
	return Vector4i(coords_2d[0], coords_2d[1], current_layer, get_current_map_uid())


## @deprecated: use "get_hovered_tile"
func get_tile_coords() -> Dictionary:
	var screen_mouse_pos = get_viewport().get_mouse_position()
	var canvas_transform = get_viewport().get_canvas_transform()
	var world_mouse_pos = canvas_transform.affine_inverse() * screen_mouse_pos
	var coords_2d = Vector2i(current_tile_map_layer.local_to_map(world_mouse_pos))
	var coords_3d = Vector4i(coords_2d[0], coords_2d[1], current_layer, get_current_map_uid())
	return {
		"vec3": coords_3d,
		"vec2": coords_2d
	}

## @deprecated: use get_coords(character) from Creature instead
func get_char_coords(character) -> Dictionary:
	var pos_3d = character.data.coords
	return {
		"vec3": pos_3d,
		"vec2": Vector2i(pos_3d.x, pos_3d.y)
	}


func add_to_tile_contents(element, coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	if not layers[coords.w][coords.z]["contents"].has(layer_coords):
		layers[coords.w][coords.z]["contents"][layer_coords] = []
	layers[coords.w][coords.z]["contents"][layer_coords].append(element)
	@warning_ignore("unused_variable")
	var tile: Array = layers[coords.w][coords.z]["contents"][layer_coords]
	print("test")



func remove_from_tile_contents(element, coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	if layers[coords.w][coords.z]["contents"].has(layer_coords):
		var contents = layers[coords.w][coords.z]["contents"][layer_coords]
		if element in contents:
			contents.erase(element)
			
			var still_has_items = false
			for other in contents:
				if other is ItemContainer:
					still_has_items = true
			if not still_has_items and layers[coords.w][coords.z]["item_visual"].has(layer_coords):
				remove_item_visual(coords)


func remove_item_visual(coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	var visual = layers[coords.w][coords.z]["item_visual"].get(layer_coords)
	if visual:
		visual.queue_free()
		layers[coords.w][coords.z]["item_visual"].erase(layer_coords)


func flash_tile_overlay(tile_pos: Vector2i, colour: Color = Color(0.0, 1.0, 0.0, 1.0)) -> void:
	var flash_scene = preload("res://interface/local_map/flash_tile_effect.tscn")
	var flash_instance = flash_scene.instantiate()
	
	var tilemap = layers[get_current_map_uid()][current_layer]["tile_map"]
	var world_pos = tilemap.map_to_local(tile_pos)
	flash_instance.position = world_pos
	
	tilemap.add_child(flash_instance)
	flash_instance.colour_rect.color = colour
	flash_instance.get_node("AnimationPlayer").play("flash")


func spawn_creature_at_coords(data_file: String, coords: Vector4i, routine: String = "") -> Creature:
	return spawner.spawn_creature_at_coords(data_file, coords, routine)


## takes a tile's coords in either Vector4i or Vector2i format and returns them in pixel format
func tile_to_pixels(coords) -> Vector2:
	if coords is Vector4i:
		coords = Vector2i(coords.x, coords.y)
	elif coords is Vector2i:
		pass
	else:
		push_warning("Error: Invalid type")
		return Vector2(-1.0, -1.0)
	return Vector2((coords.x * Global.TILE_SIZE + Global.TILE_SIZE * 0.5), (coords.y * Global.TILE_SIZE + Global.TILE_SIZE * 0.5))


## takes a tile's coords in pixel format and returns it in Vector4i format
## second parameter is optional: the z-level of the location, current_layer by default
## third parameter is optional: the map uid, current map by default
func pixels_to_tile(coords: Vector2, level: int = current_layer, map_uid: int = -1) -> Vector4i:
	if map_uid == -1:
		map_uid = get_current_map_uid()
	@warning_ignore("narrowing_conversion")
	return Vector4i(coords.x / Global.TILE_SIZE, coords.y / Global.TILE_SIZE, level, map_uid)


func _find_recursive_path(start: Vector4i, goal: Vector4i, path_array: Array, visited: Dictionary) -> bool:
	var key = str(start)
	if visited.has(key):
		return false
	visited[key] = true
	if start.z == goal.z:
		var path2D: PackedVector2Array = layers[start.w][start.z]["path_map"].get_point_path(Vector2i(start.x, start.y), Vector2i(goal.x, goal.y))
		if path2D.is_empty():
			return false
		var path_3d: Array[Vector4i] = []
		for p in path2D:
			# Convert from world coordinates to grid coordinates
			@warning_ignore("integer_division")
			path_3d.append(Vector4i(int(p.x) / Global.TILE_SIZE, int(p.y) / Global.TILE_SIZE, start.z, start.w))
		path_array.append(path_3d)
		return true
	# Look for ramps on this level
	if not (layer_links.has(start.w) and layer_links[start.w].has(start.z)):
		print("	not layer_links.has(start.z)")
		return false
	for ramp_xy in layer_links[start.w][start.z].keys():
		var pm = layers[start.w][start.z]["path_map"]
		var start_2d = Vector2i(start.x, start.y)
		var was_solid = pm.is_point_solid(start_2d)
		if was_solid:
			pm.set_point_solid(start_2d, false)
		var path2ramp = pm.get_point_path(start_2d, ramp_xy, true)
		if path2ramp.is_empty():
			continue
		# FIX: Godot 4.6 returns world coordinates, convert back to grid coordinates
		@warning_ignore("integer_division")
		var last_pos = Vector2i(int(path2ramp[-1].x) / Global.TILE_SIZE, int(path2ramp[-1].y) / Global.TILE_SIZE)
		#print("path2ramp last =", last_pos, " expected =", ramp_xy)
		if last_pos != ramp_xy:
			continue
		var path_3d: Array[Vector4i] = []
		for p in path2ramp:
			# Convert from world coordinates to grid coordinates
			@warning_ignore("integer_division")
			path_3d.append(Vector4i(int(p.x) / Global.TILE_SIZE, int(p.y) / Global.TILE_SIZE, start.z, start.w))
		path_array.append(path_3d)
		for link in layer_links[start.w][start.z][ramp_xy]:
			var next_z: int = link[0]
			var next_pos: Vector2i = link[1]
			var new_start = Vector4i(next_pos.x, next_pos.y, next_z, start.w)
			if _find_recursive_path(new_start, goal, path_array, visited):
				return true
		# Backtrack if this ramp path didn't work out
		path_array.pop_back()
	return false


func _apply_step_side_effects(creature: Creature, current_tile: Vector4i, next_tile: Vector4i):
	handle_tile_conditions(next_tile, creature)
	selection_highlight.update_selection_highlight()

	SignalBus.sight_check.emit(next_tile, Global.map_manager.get_map_of_creature(creature))
	SignalBus.event.emit(ReactionEvent.movement(Context.movement(creature, current_tile, next_tile)))

	flash_path([current_tile])


func _apply_step_state(creature: Creature, current_tile: Vector4i, next_tile: Vector4i):
	var layer_current_tile = Vector2i(current_tile.x, current_tile.y)
	var layer_next_tile = Vector2i(next_tile.x, next_tile.y)

	layers[current_tile.w][current_tile.z]["cover"][layer_current_tile] = Enums.Cover.NONE
	layers[current_tile.w][current_tile.z]["occupied"][layer_current_tile] = false
	layers[current_tile.w][current_tile.z]["path_map"].set_point_solid(layer_current_tile, false)
	remove_from_tile_contents(creature, current_tile)

	creature.data.coords = next_tile

	layers[next_tile.w][next_tile.z]["cover"][layer_next_tile] = Enums.Cover.QUARTER
	layers[next_tile.w][next_tile.z]["occupied"][layer_next_tile] = true
	layers[next_tile.w][next_tile.z]["path_map"].set_point_solid(layer_next_tile, true)
	add_to_tile_contents(creature, next_tile)

	creature.visible = (creature.data.coords.z == current_layer)
	creature.global_position = layers[next_tile.w][next_tile.z]["tile_map"].map_to_local(layer_next_tile)
	creature.mover.position = Vector2.ZERO

func get_step_cost(current_tile: Vector4i, next_tile: Vector4i) -> float:
	var current = Vector2i(current_tile.x, current_tile.y)
	var next = Vector2i(next_tile.x, next_tile.y)
	var delta = next - current

	var step_cost: float = get_tile_move_cost(next_tile)
	var is_diagonal = abs(delta.x) == 1 and abs(delta.y) == 1 and current_tile.z == next_tile.z
	if is_diagonal:
		step_cost *= 1.5

	# vertical movement
	elif current_tile.z != next_tile.z:
		step_cost *= 2.0
	
	return step_cost

func move_char_along_path(creature: Creature, path: Array[Vector4i], step_speed: float) -> bool:
	path_preview.make_inactive()

	creature.interrupted = false

	Global.game_session.begin_async_operation()
	for i in range(path.size() - 1):
		if creature.interrupted:
			path_preview.get_char_data()
			path_preview.make_active()
			Global.game_session.end_async_operation()
			return false
		
		var current_tile = path[i]
		var next_tile = path[i + 1]
		
		var step_cost: float = get_step_cost(current_tile, next_tile)
		if creature.consume_mp(step_cost, true):
			_apply_step_state(creature, current_tile, next_tile)
			_apply_step_side_effects(creature, current_tile, next_tile)
			await get_tree().create_timer(step_speed).timeout
		else:
			break

	path_preview.get_char_data()
	path_preview.make_active()
	Global.game_session.end_async_operation()
	return true

func move_char_to_tile(creature: Creature, origin: Vector4i, target: Vector4i):
	path_preview.clear_all()
	var layer_origin = Vector2i(origin.x, origin.y)
	var layer_target = Vector2i(target.x, target.y)
	
	layers[origin.w][origin.z]["cover"][layer_origin] = Enums.Cover.NONE
	layers[origin.w][origin.z]["occupied"][layer_origin] = false
	layers[origin.w][origin.z]["path_map"].set_point_solid(layer_origin, false)
	remove_from_tile_contents(creature, origin)
	
	creature.data.coords = target
	
	layers[target.w][target.z]["cover"][layer_target] = Enums.Cover.QUARTER
	layers[target.w][target.z]["occupied"][layer_target] = true
	layers[target.w][target.z]["path_map"].set_point_solid(layer_target, true)
	add_to_tile_contents(creature, target)

func try_move_char_abs(creature: Creature, origin: Vector4i, target: Vector4i):
	move_char_to_tile(creature, origin, target)

func select_creature_on_tile(coordinates: Vector4i) -> bool:
	var layer_coords = Vector2i(coordinates.x, coordinates.y)
	if layers[get_current_map_uid()][current_layer]["contents"].has(layer_coords):
		for element in layers[get_current_map_uid()][current_layer]["contents"][layer_coords]:
			if element is Creature:
				if not Global.game_session.player_lock and element.data.player_controlled:
					Global.selected_char = element
					Global.focus_char = element
					selection_highlight.update_selection_highlight()
					#SignalBus.update_character_info_page.emit()
					SignalBus.update_all_character_ui.emit()
					SignalBus.update_inventory.emit()
					SignalBus.update_spells_tab.emit()
					print("Selected character: ", element.data.name)
					return true
	return false


func preview_path(to_tile: Vector4i) -> void:
	var to_tile_vec2 = Vector2i(to_tile.x, to_tile.y)
	var creature = Global.focus_char
	if !creature:
		return
	var o_coords = get_char_coords(creature)
	var path = null
	var path_map = layers[to_tile.w][to_tile.z]["path_map"]
	if not path_map.region.has_point(to_tile_vec2) or path_map.is_point_solid(to_tile_vec2) or layers[to_tile.w][to_tile.z]["occupied"].get(to_tile_vec2):
		path_preview.clear_all()
		#print("Preview: Invalid target location.")
		return

	path_map.set_point_solid(o_coords.vec2, false)
	path = get_multi_level_path(o_coords.vec3, to_tile)

	if path.is_empty():
		print("No path found!")
		return

	var costs = turn_path_array_into_cost_array(path)
	path_preview.update_path(path, layers[get_current_map_uid()][current_layer]["tile_map"], costs)


func _get_element_priority(element) -> int:
	if element is Creature:
		return ElementPriority.CREATURE
	if element is Item:
		return ElementPriority.ITEM
	if element is Prop:
		return ElementPriority.PROP
	if element is AreaCondition:
		return ElementPriority.AREA_CONDITION
	return 0


func get_priority_element_on_tile(coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	var elements = layers[coords.w][coords.z]["contents"].get(layer_coords, [])

	var best = null
	var best_priority: int = -1

	for element in elements:
		var priority = _get_element_priority(element)
		if priority > best_priority:
			best_priority = priority
			best = element

	return best

func _simple_interact_disambiguation(force_interact: bool = false):
	if Global.game_session.simulation_lock:
		return

	var coords = get_tile_coords_under_cursor()
	if select_creature_on_tile(coords):
		return
	if Global.selected_char:
		if not Global.selected_char.can_act():
			SignalBus.message.emit("You currently cannot act.")
			return
		var element = get_priority_element_on_tile(coords)
		if element == null:
			interact_move(Global.selected_char, coords)
		elif element is AreaCondition:
			interact_move(Global.selected_char, coords)
		elif element is Creature:
			if force_interact:
				Global.selected_char.perform_attack(coords)
			else:
				var relation_entry = element.get_tactical(Global.selected_char.get_uid())
				if not relation_entry or relation_entry.hostile == 0:
					return
				else:
					Global.selected_char.perform_attack(coords)
		elif element is ItemContainer:
			if force_interact:
				Global.selected_char.perform_attack(coords)
			else:
				interact_grab(Global.selected_char, element, coords)
		elif element is Prop:
			if force_interact:
				Global.selected_char.perform_attack(coords)
			else:
				interact_operate(Global.selected_char, element, coords)

func get_close_to_target(creature: Creature, target: Vector4i, distance: int) -> bool:
	var char_coords = creature.get_coords()
	if char_coords.z == target.z and WorldMath.is_in_range(char_coords, target, 1):
		pass
	else:
		var path = path_to_adjacency(char_coords, target, distance)
		if path:
			interact_move(creature, path[1])
			if Global.selected_char.get_coords() != path[-1]:
				return false
	return true

func interact_operate(creature: Creature, element: Prop, coords: Vector4i):
	if get_close_to_target(creature, coords, 1):
		creature.perform_operate(element)

func interact_grab(creature: Creature, element: ItemContainer, coords: Vector4i):
	if get_close_to_target(creature, coords, 1):
		creature.grab_item_container_from_coords(element, coords)

func _complex_interact():
	pass

func _on_world_select():
	var coords = get_tile_coords()
	select_creature_on_tile(coords.vec3)

#func _on_world_interact():
	#var coords = get_tile_coords_under_cursor()
	#var layer_coords = Vector2i(coords.x, coords.y)
	#if Global.selected_char:
		#if layers[get_current_map_uid()][current_layer]["occupied"].get(layer_coords):
			#_interact_attack(coords)
		#else:
			#interact_move(Global.selected_char, coords)

func _interact_attack(coords: Vector4i):
	var layer_coords = Vector2i(coords.x, coords.y)
	var target: Creature
	for element in layers[coords.w][coords.z]["contents"].get(layer_coords):
		if element is Creature:
			target = element
			break
	if not target:
		return
	Global.focus_char.perform_attack(target)


func calculate_ap_cost(cost: float, current_available_mp: float, mp_per_ap: float, total_mp: float) -> int:
	var mp_after = current_available_mp  # This is AFTER the move
	var mp_before = current_available_mp + cost  # Reconstruct BEFORE the move
	
	# If we haven't moved yet this turn (still at full MP), any move costs 1 AP
	if mp_before >= total_mp:
		# First move of the turn - costs 1 AP plus any additional boundaries crossed
		var consumed_after = total_mp - mp_after
		# How many full mp_per_ap chunks did we consume?
		var ap_consumed = ceili(consumed_after / mp_per_ap)
		return ap_consumed
	else:
		# Not the first move - only pay for crossing boundaries
		var consumed_before = total_mp - mp_before
		var consumed_after = total_mp - mp_after
		
		var ap_used_before = ceili(consumed_before / mp_per_ap)
		var ap_used_after = ceili(consumed_after / mp_per_ap)
		
		var ap_consumed = ap_used_after - ap_used_before
		return ap_consumed


## Returns the map uid stored in the w component of the position.
func get_map_index(pos: Vector4i) -> int:
	return pos.w


func teleport(creature: Creature, target: Vector4i):
	var origin = creature.get_coords()
	var layer_origin = Vector2i(origin.x, origin.y)
	var layer_target = Vector2i(target.x, target.y)
	var path_map = layers[target.w][target.z]["path_map"]
	
	if not path_map.region.has_point(layer_target) or path_map.is_point_solid(layer_target) or layers[target.w][target.z]["occupied"].get(layer_target):
		print("Invalid target location.")
		return
	
	creature.global_position = layers[target.w][target.z]["tile_map"].map_to_local(layer_origin)
	move_char_to_tile(creature, origin, target)
	creature.global_position = layers[target.w][target.z]["tile_map"].map_to_local(layer_target)
	creature.mover.position = Vector2.ZERO # Very necessary because of position/global_position mismatch during real-time move
	
	creature.mover._on_stop_all_movement()
	
	var origin_map_uid: int = get_map_index(origin)
	var target_map_uid: int = get_map_index(target)
	if origin_map_uid != target_map_uid:
		var origin_map: Map = Global.map_manager.get_map_from_uid(origin_map_uid)
		var target_map: Map = Global.map_manager.get_map_from_uid(target_map_uid)
		Global.map_manager.transfer_creature(creature, origin_map, target_map)

	creature.visible = (creature.data.coords.w == current_map.uid and creature.data.coords.z == current_layer)
	SignalBus.update_all_character_ui.emit()
	selection_highlight.update_selection_highlight()
	#SignalBus.sight_check.emit(target, map)


func interact_move(character: Creature, target: Vector4i):
	var origin = character.get_coords()
	var layer_origin = Vector2i(origin.x, origin.y)
	var layer_target = Vector2i(target.x, target.y)
	var path = null
	var path_map = layers[target.w][target.z]["path_map"]
	if not path_map.region.has_point(layer_target):
		print("Invalid target location.")
		return
	if path_map.is_point_solid(layer_target):
		print("Invalid target location.")
		return
	if layers[target.w][target.z]["occupied"].get(layer_target):
		print("Invalid target location.")
		return

	#print("origin: %d/%d" % [origin.x, origin.y])
	#print("goal: %d/%d" % [target.x, target.y])

	path_map.set_point_solid(layer_origin, false)
	if not character.data.player_controlled:
		path = get_multi_level_path_for_creature(character, target, false, true)
	else:
		path = get_multi_level_path_for_creature(character, target)
	if path.is_empty():
		print("No path found!")
		return
	
	if Global.crisis_manager.crisis_mode:
		var step_speed: float = 0.3 / character.get_final_stat("max_mp")
		move_char_along_path(character, path, step_speed)
	else:
		character.mover.begin_path(path)
	character.visible = (character.data.coords.z == current_layer)
	if character == Global.selected_char:
		SignalBus.update_all_character_ui.emit()
	selection_highlight.update_selection_highlight()


func handle_tile_conditions(tile: Vector4i, entity):
	var layer_tile: Vector2i = Vector2i(tile.x, tile.y)
	if layers[tile.w][tile.z]["contents"].has(layer_tile):
		for element in layers[tile.w][tile.z]["contents"][layer_tile]:
			if element is AreaCondition and element.trigger == Enums.AreaConditionTrigger.ENTER:
				element.apply_to_entity(entity)


func flash_path(path: Array) -> void:
	for point in path:
		#print("Tile (%d:%d:%d)" % [point[0], point[1], point[2]])
		if point[2] == current_layer:
			var point_coords = Vector2i(point[0], point[1])
			flash_tile_overlay(point_coords)


func visualize_area(tiles: Array[Vector4i], rect_container: Array, line_container: Array, colour: Color = Color8(0, 255, 0, 255)) -> void:
	# Convert tiles array to a set for fast lookup
	var tile_set = {}
	for tile in tiles:
		tile_set[tile] = true
	
	for tile in tiles:
		var rect = ColorRect.new()
		rect.color = Color(colour, 0.3)
		rect.size = Vector2(Global.TILE_SIZE, Global.TILE_SIZE)
		var pos = tile_to_pixels(tile)
		@warning_ignore("integer_division")
		rect.position = Vector2(pos.x - Global.TILE_SIZE/2, pos.y - Global.TILE_SIZE/2)
		rect.z_index = 999
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
		rect_container.append(rect)
		
		# Draw border lines where there's no adjacent tile
		draw_tile_borders(tile, tile_set, pos, line_container, colour)

func draw_tile_borders(tile: Vector4i, tile_set: Dictionary, pixel_pos: Vector2, line_container: Array, colour) -> void:
	var directions = [
		{"offset": Vector4i(-1, 0, 0, 0), "start": Vector2(0, 0), "end": Vector2(0, Global.TILE_SIZE)},  # LEFT
		{"offset": Vector4i(1, 0, 0, 0), "start": Vector2(Global.TILE_SIZE, 0), "end": Vector2(Global.TILE_SIZE, Global.TILE_SIZE)},  # RIGHT
		{"offset": Vector4i(0, -1, 0, 0), "start": Vector2(0, 0), "end": Vector2(Global.TILE_SIZE, 0)},  # UP (north)
		{"offset": Vector4i(0, 1, 0, 0), "start": Vector2(0, Global.TILE_SIZE), "end": Vector2(Global.TILE_SIZE, Global.TILE_SIZE)}  # DOWN (south)
	]
	
	for dir in directions:
		var neighbor = tile + dir.offset
		
		# If neighbor is not in the tile set, draw border on this edge
		if not tile_set.has(neighbor):
			var line = Line2D.new()
			@warning_ignore("integer_division")
			var base_pos = Vector2(pixel_pos.x - Global.TILE_SIZE/2, pixel_pos.y - Global.TILE_SIZE/2)
			line.add_point(base_pos + dir.start)
			line.add_point(base_pos + dir.end)
			line.width = 0.5
			line.default_color = colour
			#line.default_color = Color8(0, 255, 0, 255)  # Bright opaque green
			line.z_index = 1000
			add_child(line)
			line_container.append(line)  # Store for cleanup (change array type if needed)

func clear_all_visualizations() -> void:
	clear_visualization(preview_visualized_rects, preview_visualized_lines)
	clear_visualization(committed_visualized_rects, committed_visualized_lines)

func clear_visualization(visualized_rects: Array, visualized_lines: Array) -> void:
	for rect in visualized_rects:
		rect.queue_free()
	visualized_rects.clear()
	for line in visualized_lines:
		line.queue_free()
	visualized_lines.clear()

func _on_map_ready():
	current_map.map_ready = true

#func _on_local_timeout():
	#SignalBus.local_turn_passed.emit()
#
#func _on_crisis_mode_started(_creature):
	#local_timer.paused = true
#
#func _on_crisis_mode_ended(_creature):
	#local_timer.paused = false

func time_effects_on_creatures(n):
	for creature in current_map.creatures:
		creature.decay_needs(n)
		if not creature.data.player_controlled:
			creature.ai_controller.localai.change_routine()


func establish_initial_creature_visibility() -> void:
	SignalBus.update_visibility.emit(current_map.uid, current_layer)


func _ready() -> void:
	spawner = Spawner.new()
	spawner.wm = self
	SignalBus.simple_interact.connect(_simple_interact_disambiguation)
	SignalBus.complex_interact.connect(_complex_interact)
	#SignalBus.map_ready.connect(_on_map_ready)
	SignalBus.hour_change.connect(time_effects_on_creatures)
	path_preview = PathPreviewScene.instantiate()
	add_child(path_preview)
	add_child(hover_tile)
	add_child(selection_highlight)
	SignalBus.session_ready.connect(establish_initial_creature_visibility)
