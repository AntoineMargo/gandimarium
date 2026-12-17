class_name WorldMath

#static func compute_affected_area(shape: Enums.Shape, target_location: Vector4i) -> Array[Vector4i]:
	#match shape:
		#Enums.Shape.BURST:
			#return get_burst_tiles(target_location, spread, spread_requires_LOS)
		#Enums.Shape.CONE:
			#return get_cone_tiles(origin, target_location, reach, spread, spread_requires_LOS)
		#Enums.Shape.LINE:
			#var tiles = get_line_tiles(origin, target_location, reach)
			#tiles.pop_front()
			#return tiles
	#return get_burst_tiles(target_location, spread, spread_requires_LOS)

static func get_line_tiles(origin: Vector4i, target: Vector4i, reach: float, LOS: bool = true) -> Array[Vector4i]:
	var wm = Global.world_manager
	var line: Array[Vector4i] = bresenham_line_3d(origin.x, origin.y, origin.z, target.x, target.y, target.z, origin.w)
	
	var tiles: Array[Vector4i] = []
	
	for i in range(0, line.size()): # skip origin
		var p: Vector4i = line[i]

		var dx: int = p.x - origin.x
		var dy: int = p.y - origin.y
		var dist: float = sqrt(dx * dx + dy * dy)

		if dist > reach:
			break

		tiles.append(p)

		if LOS:
			if wm.layers[p.w][p.z]["cover"].get(Vector2i(p.x, p.y), 0) == 4:
				break

	return tiles

static func get_cone_tiles(origin: Vector4i, target: Vector4i, reach: float, spread_degrees: float, LOS: bool = true) -> Array[Vector4i]:
	var wm = Global.world_manager
	var visited: Dictionary = {}
	var tiles: Array[Vector4i] = []
	var open: Array = [{"pos": origin, "dist": 0.0}]
	
	var cardinal_dirs: Array[Vector2i] = [
		Vector2i.LEFT,
		Vector2i.RIGHT,
		Vector2i.UP,
		Vector2i.DOWN
	]
	var diagonal_dirs: Array[Vector2i] = [
		Vector2i(-1, -1),
		Vector2i(-1, 1),
		Vector2i(1, -1),
		Vector2i(1, 1)
	]

	# Forward direction
	var forward: Vector2 = (Vector2(target.x - origin.x, target.y - origin.y)).normalized()
	var half_spread = deg_to_rad(spread_degrees * 0.5)

	while open.size() > 0:
		var current = open.pop_front()
		var pos: Vector4i = current.pos
		var dist: float = current.dist
		
		if visited.has(pos):
			continue
		
		visited[pos] = true
		
		# Direction from origin to tile
		var to_tile: Vector2 = Vector2(pos.x - origin.x, pos.y - origin.y)
		
		if to_tile.length() > 0:
			var dir := to_tile.normalized()
			var angle := acos(forward.dot(dir))
			
			if angle > half_spread:
				continue
		
		# LOS check
		if LOS:
			if pos != origin and not has_line_of_sight_tile(origin, pos):
				continue
		
		tiles.append(pos)
		
		if dist >= reach:
			continue
		
		var z = pos.z
		var xy: Vector2i= Vector2i(pos.x, pos.y)
		var astar = wm.layers[pos.w][pos.z]["path_map"] as AStarGrid2D
		
		# Cardinal neighbors
		for dir in cardinal_dirs:
			var neighbor_xy = xy + dir
			var neighbor: Vector4i = Vector4i(neighbor_xy.x, neighbor_xy.y, z, pos.w)
			
			if not astar.region.has_point(neighbor_xy):
				continue

			if LOS:
				if wm.layers[pos.w][pos.z]["cover"].get(Vector2i(neighbor.x, neighbor.y), 0) == 4:
					continue
			
			open.append({"pos": neighbor, "dist": dist + 1.0})
		
		# Diagonal neighbors
		for dir in diagonal_dirs:
			var neighbor_xy = xy + dir
			var neighbor: Vector4i = Vector4i(neighbor_xy.x, neighbor_xy.y, z, pos.w)
			
			if not astar.region.has_point(neighbor_xy):
				continue
			
			#if LOS:
				#if wm.layers[pos.w][pos.z]["cover"].get(Vector2i(neighbor.x, neighbor.y), 0) == 4:
					#continue
			
			open.append({"pos": neighbor, "dist": dist + 1.5})
	
	tiles.pop_front()
	return tiles


static func get_burst_tiles(center: Vector4i, reach: float, LOS: bool = false) -> Array[Vector4i]:
	var wm = Global.world_manager
	var tiles: Array[Vector4i] = []

	var z := center.z
	var astar := wm.layers[center.w][center.z]["path_map"] as AStarGrid2D

	var max_offset := ceili(reach)

	for dx in range(-max_offset, max_offset + 1):
		for dy in range(-max_offset, max_offset + 1):

			var pos := Vector4i(
				center.x + dx,
				center.y + dy,
				z,
				center.w
			)

			var xy := Vector2i(pos.x, pos.y)

			if not astar.region.has_point(xy):
				continue

			# Cost using cardinal=1, diagonal=1.5
			var diagonal_steps := mini(abs(dx), abs(dy))
			var cardinal_steps := maxi(abs(dx), abs(dy)) - diagonal_steps

			var cost := diagonal_steps * 1.5 + cardinal_steps

			if cost > reach:
				continue

			if LOS:
				if pos != center and not has_line_of_sight_tile(center, pos):
					continue

			tiles.append(pos)

	return tiles


static func get_entities_from_tiles(tiles: Array[Vector4i]) -> Array:
	var wm = Global.world_manager
	var target_entities = []
	for tile in tiles:
		var entity
		entity = wm.get_entity_at_pos(tile)
		if entity:
			target_entities.append(entity)

	return target_entities


static func get_creatures_from_tiles(tiles: Array[Vector4i]) -> Array:
	var wm = Global.world_manager
	var target_creatures = []
	for tile in tiles:
		var creature: Creature
		creature = wm.get_creature_at_pos(tile)
		if creature:
			target_creatures.append(creature)

	return target_creatures


static func shape_burst_entities(target_tile: Vector4i, reach: int) -> Array:
	var target_entities = []
	var wm = Global.world_manager
	var tiles = get_burst_tiles(target_tile, reach)
	
	#wm.visualize_area(tiles)
	
	for tile in tiles:
		var creature: Creature
		creature = wm.get_creature_at_pos(tile)
		if creature:
			target_entities.append(creature)
	
	return target_entities

static func shape_burst(target_entities, user, reach):
	for creature in Global.world_manager.current_map.creatures:
		var distance_ok = char_in_range(user, creature, reach)
		var visible = has_line_of_sight(user, creature)
		if distance_ok and visible:
			target_entities.append(creature)


static func is_in_range(origin: Vector4i, target: Vector4i, reach: int) -> bool:
	var dx = abs(origin.x - target.x)
	var dy = abs(origin.y - target.y)
	
	var result = floor(sqrt(dx * dx + dy * dy))
	return result <= reach


static func activity_is_in_range(ctx: ActivityContext) -> bool:
	if ctx.activity.is_valid_target_point(ctx.target, ctx.origin):
		return true
	else:
		return false


static func char_in_range(user: Node, target: Node, reach: int) -> bool:
	var user_coords = user.get_coords()
	var target_coords = target.get_coords()
	
	#if user_coords.w != target.w:
		#return false

	var dx = abs(user_coords.x - target_coords.x)
	var dy = abs(user_coords.y - target_coords.y)
	
	var result = floor(sqrt(dx * dx + dy * dy))
	return result <= reach


static func dist_sq_weighted_3d(a: Vector4i, b: Vector4i, z_weight: int = 2) -> int:
	var dx = a.x - b.x
	var dy = a.y - b.y
	var dz = (a.z - b.z) * z_weight
	return dx * dx + dy * dy + dz * dz


static func dist_weighted_3d(a: Vector4i, b: Vector4i, z_weight: int = 2) -> float:
	return sqrt(dist_sq_weighted_3d(a, b, z_weight))


static func pos_in_range_weighted_3d(a: Vector4i, b: Vector4i, reach: int, z_weight: int = 2) -> bool:
	return dist_sq_weighted_3d(a, b, z_weight) <= reach * reach


static func has_line_of_sight(origin_node, target_node):
	var origin = origin_node.get_coords()
	var target = target_node.get_coords()
	return line_of_sight_exists(origin, target)


static func has_line_of_sight_tile(origin_tile: Vector4i, target_tile: Vector4i, skip_end_points: bool = true) -> bool:
	return line_of_sight_exists(origin_tile, target_tile, skip_end_points)


#static func line_of_sight_exists(from_pos: Vector4i, to_pos: Vector4i, skip_end_points: bool = true) -> bool:
	#var wm = Global.world_manager
#
	#var points = bresenham_line_3d(
		#from_pos.x, from_pos.y, from_pos.z,
		#to_pos.x, to_pos.y, to_pos.z
	#)
#
	#var start: int = 1
	#if not skip_end_points:
		#start = 0
#
	#for i in range(start, points.size() - 1):
		#var current: Vector4i = points[i]
		#var previous: Vector4i = points[i - 1]
#
		#var tile = get_tile_data(current.x, current.y, current.z)
		#var tile_prev = get_tile_data(previous.x, previous.y, previous.z)
#
		#if current.z < previous.z: # Going down
			#if tile_prev == null or tile_prev.get_custom_data("floor") == true:
				#return false
#
		#elif current.z > previous.z: # Going up
			#if tile == null or tile.get_custom_data("floor") == true:
				#return false
#
		#else:
			#var dx: int = current.x - previous.x
			#var dy: int = current.y - previous.y
#
			#if wm.layers[current.w][current.z]["cover"].get(Vector2i(current.x, current.y), 0) == 4:
				#return false
#
			#if dx != 0 and dy != 0:
				#var side_a := Vector2i(previous.x + dx, previous.y)
				#var side_b := Vector2i(previous.x, previous.y + dy)
#
				#if wm.layers[current.w][current.z]["cover"].get(side_a, 0) == 4:
					#return false
#
				#if wm.layers[current.w][current.z]["cover"].get(side_b, 0) == 4:
					#return false
#
	#return true


static func line_of_sight_exists(from_pos: Vector4i, to_pos: Vector4i, skip_end_points: bool = true) -> bool:
	var wm = Global.world_manager

	var points = bresenham_line_3d(
		from_pos.x, from_pos.y, from_pos.z,
		to_pos.x, to_pos.y, to_pos.z,
		from_pos.w
	)

	var start: int = 1
	if not skip_end_points:
		start = 0

	for i in range(start, points.size() - 1):
		var current: Vector4i = points[i]
		var previous: Vector4i = points[i - 1]

		var tile = get_tile_data(current)
		var tile_prev = get_tile_data(previous)

		if current.z < previous.z: # Going down
			if tile_prev == null or tile_prev.get_custom_data("floor") == true:
				return false

		elif current.z > previous.z: # Going up
			if tile == null or tile.get_custom_data("floor") == true:
				return false

		else:
			if wm.layers[current.w][current.z]["cover"].get(Vector2i(current.x, current.y), 0) == 4:
				return false

	return true


static func get_tile_data(coords: Vector4i):
	var wm = Global.world_manager
	var layer = wm.layers.get(coords.w, {}).get(coords.z)
	if not layer:
		return null
	var tile_map: TileMapLayer = layer["tile_map"]
	return tile_map.get_cell_tile_data(Vector2i(coords.x, coords.y))


static func bresenham_line_3d(
	x1: int,
	y1: int,
	z1: int,
	x2: int,
	y2: int,
	z2: int,
	w: int = 0
) -> Array[Vector4i]:
	var points: Array[Vector4i] = []

	var dx: int = abs(x2 - x1)
	var dy: int = abs(y2 - y1)
	var dz: int = abs(z2 - z1)

	var sx: int = 1 if x2 > x1 else -1
	var sy: int = 1 if y2 > y1 else -1
	var sz: int = 1 if z2 > z1 else -1

	var x: int = x1
	var y: int = y1
	var z: int = z1

	# Number of grid boundaries crossed on each axis.
	var ix: int = 0
	var iy: int = 0
	var iz: int = 0

	points.append(Vector4i(x, y, z, w))

	while ix < dx or iy < dy or iz < dz:
		# Distance to the next grid boundary, represented as:
		#
		#   (2 * number_of_boundaries_crossed + 1) / total_distance
		#
		# We compare these fractions using integer multiplication,
		# avoiding floating-point precision problems.

		var x_num: int = 0
		var y_num: int = 0
		var z_num: int = 0

		if ix < dx:
			x_num = 2 * ix + 1

		if iy < dy:
			y_num = 2 * iy + 1

		if iz < dz:
			z_num = 2 * iz + 1

		# Find the smallest next-boundary fraction.
		var min_axis: int = -1

		if ix < dx:
			min_axis = 0

		if iy < dy:
			if min_axis == -1:
				min_axis = 1
			elif x_num * dy > y_num * dx:
				min_axis = 1

		if iz < dz:
			if min_axis == -1:
				min_axis = 2
			elif min_axis == 0:
				if x_num * dz > z_num * dx:
					min_axis = 2
			else:
				if y_num * dz > z_num * dy:
					min_axis = 2

		# Determine every axis whose next boundary is at exactly
		# the same distance. These are the axes crossed simultaneously.
		var cross_x: bool = false
		var cross_y: bool = false
		var cross_z: bool = false

		if ix < dx:
			if min_axis == 0:
				cross_x = true
			elif min_axis == 1:
				cross_x = x_num * dy == y_num * dx
			else:
				cross_x = x_num * dz == z_num * dx

		if iy < dy:
			if min_axis == 1:
				cross_y = true
			elif min_axis == 0:
				cross_y = y_num * dx == x_num * dy
			else:
				cross_y = y_num * dz == z_num * dy

		if iz < dz:
			if min_axis == 2:
				cross_z = true
			elif min_axis == 0:
				cross_z = z_num * dx == x_num * dz
			else:
				cross_z = z_num * dy == y_num * dz

		# A crossing of one axis touches one new voxel.
		#
		# A simultaneous crossing of two axes touches three new
		# voxels:
		#
		#   X
		#   Y
		#   XY
		#
		# A simultaneous crossing of three axes touches seven:
		#
		#   X, Y, Z, XY, XZ, YZ, XYZ
		#
		# Generate all non-empty combinations of the axes crossed.

		var axis_count: int = 0
		if cross_x:
			axis_count += 1
		if cross_y:
			axis_count += 1
		if cross_z:
			axis_count += 1

		var axes: Array[int] = []
		if cross_x:
			axes.append(0)
		if cross_y:
			axes.append(1)
		if cross_z:
			axes.append(2)

		for mask in range(1, 1 << axis_count):
			var px: int = x
			var py: int = y
			var pz: int = z

			for axis_index in range(axis_count):
				if mask & (1 << axis_index):
					match axes[axis_index]:
						0:
							px += sx
						1:
							py += sy
						2:
							pz += sz

			var point := Vector4i(px, py, pz, w)

			if not points.has(point):
				points.append(point)

		if cross_x:
			x += sx
			ix += 1

		if cross_y:
			y += sy
			iy += 1

		if cross_z:
			z += sz
			iz += 1

	return points

#static func bresenham_line_3d(x1: int, y1: int, z1: int, x2: int, y2: int, z2: int) -> Array[Vector4i]:
	#var points: Array[Vector4i] = []
#
	#var dx = abs(x2 - x1)
	#var dy = abs(y2 - y1)
	#var dz = abs(z2 - z1)
#
	#var xs := 1 if x2 > x1 else -1
	#var ys := 1 if y2 > y1 else -1
	#var zs := 1 if z2 > z1 else -1
#
	#if dx >= dy and dx >= dz:
		#var p1 = 2 * dy - dx
		#var p2 = 2 * dz - dx
		#while x1 != x2:
			#points.append(Vector4i(x1, y1, z1))
			#x1 += xs
			#if p1 >= 0:
				#y1 += ys
				#p1 -= 2 * dx
			#if p2 >= 0:
				#z1 += zs
				#p2 -= 2 * dx
			#p1 += 2 * dy
			#p2 += 2 * dz
#
	#elif dy >= dx and dy >= dz:
		#var p1 = 2 * dx - dy
		#var p2 = 2 * dz - dy
		#while y1 != y2:
			#points.append(Vector4i(x1, y1, z1))
			#y1 += ys
			#if p1 >= 0:
				#x1 += xs
				#p1 -= 2 * dy
			#if p2 >= 0:
				#z1 += zs
				#p2 -= 2 * dy
			#p1 += 2 * dx
			#p2 += 2 * dz
#
	#else:
		#var p1 = 2 * dy - dz
		#var p2 = 2 * dx - dz
		#while z1 != z2:
			#points.append(Vector4i(x1, y1, z1))
			#z1 += zs
			#if p1 >= 0:
				#y1 += ys
				#p1 -= 2 * dz
			#if p2 >= 0:
				#x1 += xs
				#p2 -= 2 * dz
			#p1 += 2 * dy
			#p2 += 2 * dx
#
	#points.append(Vector4i(x2, y2, z2))
	#return points
