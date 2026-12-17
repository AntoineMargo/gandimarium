extends Resource
class_name PropRef

var pos: Vector4i = Vector4i(-1, -1, -1, -1)

func get_prop() -> Prop:
	return null


func _init(p: Vector4i) -> void:
	pos = p
	#prop = node


#var prop: Prop = null


#func get_prop() -> Prop:
	#if is_instance_valid(prop):
		#return prop
#
	#prop = null
	#return null
