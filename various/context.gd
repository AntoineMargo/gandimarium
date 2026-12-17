extends RefCounted
class_name Context

var id: String = ""
var origin = null


var user = null
var user_pos: Vector4i = Vector4i(-1, -1, -1, -1)

var target = null
var target_pos: Vector4i = Vector4i(-1, -1, -1, -1)

var distance: int = -1

var degree: int = 0

var condition: Condition = null
var condition_recipient = null

var created_items: Array[ItemContainer] = []
var created_props: Array[Prop] = []
var created_creatures: Array[Creature] = []
var created_maps: Array[MapData] = []

var tile_spawned_on: Vector4i = Vector4i(0, 0, 0, 0)

var info = {}

static func movement(u, o, t) -> Context:
	var context = Context.new()
	context.user = u
	context.origin = o
	context.target = t
	return context
