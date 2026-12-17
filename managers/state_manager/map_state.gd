extends Resource
class_name MapState

@export var uid: int = -1

@export var layers: Array[SavedLayer] = []
@export var modified_tiles: Array = []

@export var buildings: Dictionary[int, Building] = {}
@export var rooms: Dictionary[int, Room] = {}
@export var tile_to_rooms: Dictionary[Vector4i, Array] = {}

@export var creature_uids: Array[int] = []
@export var party_uids: Array[int] = []
@export var prop_uids: Array[int] = []

## Tracks props that come directly with the map.
@export var original_prop_registry: Dictionary[Vector4i, Prop] = {}

@export var area_conditions: Dictionary = {} # uid -> Condition

@export var initialized: bool = false
## Turned to true when tiles are damaged or otherwise modified; prompts a new room assessment.
@export var data_dirty: bool = true


func assign_room_to_building(room_uid, building_uid):
	var room = rooms[room_uid]
	var building = buildings[building_uid]

	room.building_uid = building_uid

	if room_uid not in building.rooms:
		building.rooms.append(room_uid)


#func complete_init() -> void:
	#initialized = true


func _init(map_uid: int):
	uid = map_uid
	initialized = true
	#call_deferred("complete_init")
