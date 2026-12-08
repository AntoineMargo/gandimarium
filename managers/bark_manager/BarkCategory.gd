extends Resource
class_name BarkCategory

@export var texts: Array[String] = []


func get_random_text() -> String:
	if texts.is_empty():
		return ""

	return texts.pick_random()
