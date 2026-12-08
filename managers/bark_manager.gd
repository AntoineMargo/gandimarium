extends Node
class_name BarkManager

var bark_scene: PackedScene = preload("res://scenes/bark.tscn")

var categories: Dictionary[Enums.BarkType, BarkCategory] = {
	Enums.BarkType.WRATH: preload("res://resources/bark_categories/WRATH.tres"),
	Enums.BarkType.INSULT: preload("res://resources/bark_categories/INSULT.tres"),
	Enums.BarkType.WARNING: preload("res://resources/bark_categories/WARNING.tres"),
	Enums.BarkType.BOAST: preload("res://resources/bark_categories/BOAST.tres"),
	Enums.BarkType.TAUNT: preload("res://resources/bark_categories/TAUNT.tres"),
}


func get_random_bark(bark_type: Enums.BarkType) -> String:
	var category: BarkCategory = categories.get(bark_type)

	if !category:
		return ""

	return category.get_random_text()


func play_bark(creature: Creature, bark_type: Enums.BarkType) -> void:
	if !creature.node:
		return

	if creature.bark_container.get_child_count() > 0:
		return

	var bark: Bark = bark_scene.instantiate()
	bark.modulate.a = 0.0
	creature.bark_container.add_child(bark)

	bark.label.text = get_random_bark(bark_type)
	bark.reset_size()
	
	#await bark.resized

	await Global.get_tree().process_frame

	bark.position = Vector2(-bark.size.x / 2.0, -bark.size.y - 10.0)
	bark.modulate.a = 1.0

	await Global.get_tree().create_timer(3.0).timeout
	bark.queue_free()

#func display_bark(creature: Creature) -> void:
	#if !creature.node:
		#return
#
	#var bark: Bark = bark_scene.instantiate()
	#bark.modulate.a = 0.0
	#creature.vfx_container.add_child(bark)
#
	#bark.label.text = "Time to die!"
	#bark.reset_size()
	#
	##await bark.resized
#
	#await Global.get_tree().process_frame
#
	#bark.position = Vector2(-bark.size.x / 2.0, -bark.size.y - 10.0)
	#bark.modulate.a = 1.0
#
	#await Global.get_tree().create_timer(3.0).timeout
	#bark.queue_free()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	SignalBus.play_bark.connect(play_bark)
