extends Node
class_name BarkManager

var bark_scene: PackedScene = preload("res://scenes/bark.tscn")

const BARK_MAX_WIDTH: float = 200.0


func fit_label_width(bark: Bark, max_width: float) -> void:
	var label: Label = bark.label
	var margin_container: MarginContainer = label.get_parent()

	var horizontal_padding: float = (
		bark.get_theme_stylebox("panel").get_minimum_size().x
		+ margin_container.get_theme_constant("margin_left")
		+ margin_container.get_theme_constant("margin_right")
	)
	var label_max_width: float = max_width - horizontal_padding

	var paragraph: TextParagraph = TextParagraph.new()
	paragraph.width = label_max_width
	paragraph.break_flags = (
		TextServer.BREAK_MANDATORY
		| TextServer.BREAK_WORD_BOUND
		| TextServer.BREAK_ADAPTIVE
		| TextServer.BREAK_TRIM_START_EDGE_SPACES
		| TextServer.BREAK_TRIM_END_EDGE_SPACES
	)
	paragraph.add_string(
		label.text,
		label.get_theme_font("font"),
		label.get_theme_font_size("font_size")
	)

	var widest_line_width: float = 0.0
	for line_index: int in paragraph.get_line_count():
		var line_width: float = paragraph.get_line_width(line_index)
		widest_line_width = maxf(widest_line_width, line_width)

	label.custom_minimum_size.x = minf(ceilf(widest_line_width), label_max_width)


func display_bark(creature: Creature) -> void:
	if !creature.node:
		return

	var bark: Bark = bark_scene.instantiate()
	bark.modulate.a = 0.0
	creature.vfx_container.add_child(bark)

	#bark.label.text = "I'll make you eat your shorts!"
	bark.label.text = "I'll cut off your head and shit down your neck! AAAAAAAAAAAAAAAAAAAAAAH!"
	fit_label_width(bark, BARK_MAX_WIDTH)
	bark.reset_size()
	
	#await bark.resized

	await Global.get_tree().process_frame

	bark.reset_size()

	await Global.get_tree().process_frame

	bark.position = Vector2(
		-bark.size.x / 2.0,
		-bark.size.y - 10.0
	)
	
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
	##bark.label.text = "I'll make you eat your shorts!"
	#bark.label.text = "I'll cut off your head and shit down your neck! AAAAAAAAAAAAAAAAAAAAAAH!"
	#bark.reset_size()
	#
	##await bark.resized
#
	#await Global.get_tree().process_frame
#
	#bark.position = Vector2(
		#-bark.size.x / 2.0,
		#-bark.size.y - 10.0
	#)
	#
	#bark.modulate.a = 1.0
#
	#await Global.get_tree().create_timer(3.0).timeout
	#bark.queue_free()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
