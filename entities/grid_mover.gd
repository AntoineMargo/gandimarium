extends Node2D
class_name Mover

var path : Array = []
var path_index: int = 0
var active : bool = false

var velocity := Vector2.ZERO
var max_speed: float = 0.0
var accel : float = 1500.0

var wm = null
var nm = null
var creature: Creature = null
var door: Door

func begin_path(new_path: Array):
	var was_moving = active and path_index < path.size()
	
	path = new_path
	path_index = 0
	active = true
	
	# Only snap if we're starting fresh (not already mid-movement)
	if not was_moving:
		var coords = creature.get_coords()
		global_position = wm.tile_to_pixels(coords)
	else:
		var current_tile = creature.get_coords()
		# If the new path starts from where we currently are, skip that tile
		if path.size() > 0 and path[0] == current_tile:
			path_index = 1

func stop():
	active = false
	path.clear()

func close_door_if_open():
	if door:
		if door.is_active:
			door.operate(creature)
		door = null

func open_door_if_encountered(tile):
	if not creature.data.player_controlled:
		var elements = wm.layers[tile.w][tile.z]["contents"].get(Vector2i(tile.x, tile.y), [])
		for element in elements:
			if element is Door:
				door = element
		
		if door and not door.is_active:
			door.operate(creature)

func move_to_next_point(delta):
	var old_point: Vector4i = creature.get_coords()
	var point: Vector4i = path[path_index]
	var next_point: Vector4i
	if path_index + 1 < path.size():
		next_point = path[path_index + 1]
	else:
		next_point = path[path_index]

	creature.visible = (creature.data.coords.w == wm.current_map.uid and creature.data.coords.z == wm.current_layer)

	var target = wm.tile_to_pixels(point)

	var dir = (target - global_position).normalized()

	var desired = dir * max_speed

	velocity = velocity.move_toward(desired, accel * delta)
	
	global_position += velocity * delta

	if global_position.distance_to(target) <= max_speed * delta:
		arrive_at_tile(point, old_point, next_point)
		
		
	wm.selection_highlight.update_selection_highlight()

func arrive_at_tile(point, old_point, next_point):
	
	close_door_if_open()
	open_door_if_encountered(next_point)
	
	global_position = wm.tile_to_pixels(point)
	creature.set_coords(point)
	wm.move_char_to_tile(creature, old_point, point)
	wm.handle_tile_conditions(point, creature)
	SignalBus.event.emit(ReactionEvent.movement(Context.movement(creature, old_point, point)))
	if creature.data.player_controlled:
		SignalBus.noticing_check.emit(point)
	path_index += 1

func _on_stop_all_movement():
	if !creature:
		return

	var old_coords = creature.get_coords()
	var closest_tile = wm.pixels_to_tile(global_position, old_coords.z, old_coords.w)

	global_position = wm.tile_to_pixels(closest_tile)
	active = false
	path.clear()
	wm.try_move_char_abs(creature, old_coords, closest_tile)
	stop()

func _physics_process(delta: float) -> void:
	if not active:
		return

	if path_index >= path.size():
		stop()
		return

	#print("Position: ", position)
	move_to_next_point(delta)

func _ready() -> void:
	wm = Global.world_manager
	nm = Global.noise_manager
	SignalBus.stop_all_movement.connect(_on_stop_all_movement)
