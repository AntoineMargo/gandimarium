extends Panel
class_name CreationPrimaryArchetypeTab

var root = null

@onready var paragon_button = $ArchetypeTabs/Archetype/VBoxContainer/HBoxContainer/Archetypes/Paragon
@onready var aspected_mage_button = $ArchetypeTabs/Archetype/VBoxContainer/HBoxContainer/Archetypes/AspectedMage
@onready var scholastic_mage_button = $ArchetypeTabs/Archetype/VBoxContainer/HBoxContainer/Archetypes/ScholasticMage
@onready var battle_mage_button = $ArchetypeTabs/Archetype/VBoxContainer/HBoxContainer/Archetypes/BattleMage


func _on_paragon_button_pressed():
	root.data.major_archetype = load("res://resources/archetypes/paragon.tres")


func _on_aspected_mage_button_pressed():
	root.data.major_archetype = load("res://resources/archetypes/mage.tres")
	
	
func _on_scholastic_mage_button_button_pressed():
	root.data.major_archetype = load("res://resources/archetypes/scholastic_mage.tres")


func _on_battle_mage_button_button_pressed():
	root.data.major_archetype = load("res://resources/archetypes/battle_mage.tres")


func group_buttons() -> void:
	var archetype_button_group = ButtonGroup.new()
	paragon_button.toggle_mode = true
	paragon_button.button_group = archetype_button_group
	aspected_mage_button.toggle_mode = true
	aspected_mage_button.button_group = archetype_button_group
	scholastic_mage_button.toggle_mode = true
	scholastic_mage_button.button_group = archetype_button_group
	battle_mage_button.toggle_mode = true
	battle_mage_button.button_group = archetype_button_group


func _ready() -> void:
	root = $"../../../.."
	paragon_button.pressed.connect(_on_paragon_button_pressed)
	aspected_mage_button.pressed.connect(_on_aspected_mage_button_pressed)
	scholastic_mage_button.pressed.connect(_on_scholastic_mage_button_button_pressed)
	battle_mage_button.pressed.connect(_on_battle_mage_button_button_pressed)
	group_buttons()
