extends Node
class_name UIManager

const MAX_ACTIVITIES: int = 40
const COLUMNS: int  = 10

enum ItemsList {
	INVENTORY,
	CONTAINER
	}

var ui_node: Node = null

var drag_in_progress: bool = false
var drag_was_dropped: bool = true
var last_dragged_item: ItemContainer = null
var window_dragged_from: ItemsList = ItemsList.INVENTORY

var full_pip = preload("res://art/interface/base/pip.png")
var empty_pip = preload("res://art/interface/base/empty_pip.png")
var activity_button = preload("res://interface/bottom_bar/ActivityButton.tscn")
var spell_button = preload("res://interface/bottom_bar/spell_button.tscn")
var concentration_slot = preload("res://interface/bottom_bar/concentration_slot.tscn")

var hp_bar = null
var hp_label = null

var pp_bar = null
var pp_bar_proj = null
var PP_bar_reserved = null
var pp_label = null

var ep_bar = null
var ep_label = null

var crisis_mode = null
var end_turn = null

var set_toggler = null

var w1 = null
var w2 = null

var w1_slash = null
var w1_pierce = null
var w1_crush = null

var w2_slash = null
var w2_pierce = null
var w2_crush = null

var c1 = null
var c2 = null
var c3 = null

var slider = null

var spell_list = null
var scroll_container = null
var separator = null
var concentrations = null

var end_turn_button = null
var crisis_button = null

## Basic configuration of interface nodes on game startup
func set_ui_node(node: Node):
	ui_node = node
	
	end_turn_button = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/VBoxContainer2/EndTurnButton")
	crisis_button = ui_node.get_node("PanelContainer/VBoxContainer/HBoxContainer/VBoxContainer2/CrisisModeButton")
	
	spell_list = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/ScrollContainer/SpellList")
	scroll_container = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/ScrollContainer")
	separator = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/VSeparator3")
	concentrations = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/ConcentrationScroll/Concentrations")
	
	hp_bar = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/HP_bar")
	hp_label = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/HP_bar/HP_Label")
	
	pp_bar = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/PP_bar_wrapper/PP_bar")
	pp_bar_proj = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/PP_bar_wrapper/PP_bar_preview")
	PP_bar_reserved = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/PP_bar_wrapper/PP_bar_reserved")
	pp_label = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/PP_bar_wrapper/PP_Label")
	
	ep_bar = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/EP_bar")
	ep_label = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/CharInfoVBox1/EP_bar/EP_Label")
	
	
	crisis_mode = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/VBoxContainer2/CrisisModeButton")
	end_turn = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/VBoxContainer2/EndTurnButton")

	set_toggler = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/WeaponSetsContainer/CheckButton")

	w1 = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/Weapon1")
	w2 = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/Weapon2")

	w1_slash = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType1")
	w1_pierce = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType2")
	w1_crush = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType3")

	w2_slash = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType1")
	w2_pierce = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType2")
	w2_crush = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType3")

	c1 = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/WeaponSetsContainer/Strike")
	c2 = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/WeaponSetsContainer/Shoot")
	c3 = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/WeaponSetsContainer/Throw")

	slider = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/SpellRankSlider")

	if crisis_mode:
		crisis_mode.connect("toggled", Callable(self, "on_crisis_mode_toggled"))

	if end_turn:
		end_turn.connect("pressed", Callable(self, "on_end_turn_pressed"))

	if set_toggler:
		set_toggler.connect("toggled", Callable(self, "on_weapon_set_toggled"))

	if c1 and c2 and c3:
		c1.connect("toggled", Callable(self, "on_category_button_toggled").bind(0))
		c2.connect("toggled", Callable(self, "on_category_button_toggled").bind(1))
		c3.connect("toggled", Callable(self, "on_category_button_toggled").bind(2))

	if w1 and w2:
		w1.connect("toggled", Callable(self, "on_weapon_button_toggled").bind(0))
		w2.connect("toggled", Callable(self, "on_weapon_button_toggled").bind(1))
	else:
		push_error("Could not connect weapon button signals.")

	if w1_slash and w1_pierce and w1_crush:
		w1_slash.connect("toggled", Callable(self, "on_attack1_button_toggled").bind(0))
		w1_pierce.connect("toggled", Callable(self, "on_attack1_button_toggled").bind(1))
		w1_crush.connect("toggled", Callable(self, "on_attack1_button_toggled").bind(2))
	else:
		push_error("Could not connect left hand attack button signals.")

	if w2_slash and w2_pierce and w2_crush:
		w2_slash.connect("toggled", Callable(self, "on_attack2_button_toggled").bind(0))
		w2_pierce.connect("toggled", Callable(self, "on_attack2_button_toggled").bind(1))
		w2_crush.connect("toggled", Callable(self, "on_attack2_button_toggled").bind(2))
	else:
		push_error("Could not connect right hand attack button signals.")
	
	if slider:
		slider.value_changed.connect(_on_slider_value_changed)

@warning_ignore("unused_parameter")
func on_crisis_mode_toggled(button_pressed: bool) -> void:
	SignalBus.request_toggle_crisis.emit(Global.focus_char)

func on_end_turn_pressed() -> void:
	SignalBus.end_player_turn.emit()

func on_attack1_button_toggled(button_pressed: bool, attack_type: int) -> void:
	if not button_pressed:
		return
	if not Global.selected_char:
		return
	var character = Global.selected_char
	var category = character.data.equipment.active_category
	var weapons = character.get_weapons()
	var left_weapon_container: ItemContainer = weapons[0]
	var left_weapon: Item = null

	if left_weapon:
		left_weapon = left_weapon_container.item
	else:
		return
	
	if category == 0:
		@warning_ignore("int_as_enum_without_cast")
		left_weapon.selected_attacks[Enums.AttackCategory.STRIKE] = attack_type
	elif category == 1:
		@warning_ignore("int_as_enum_without_cast")
		left_weapon.selected_attacks[Enums.AttackCategory.SHOOT] = attack_type
	elif category == 2:
		@warning_ignore("int_as_enum_without_cast")
		left_weapon.selected_attacks[Enums.AttackCategory.THROW] = attack_type
	#print("Active attack type changed.")

func on_attack2_button_toggled(button_pressed: bool, attack_type: int) -> void:
	if not button_pressed:
		return
	if not Global.selected_char:
		return
	var character = Global.selected_char
	var category = character.data.equipment.active_category
	var weapons = character.get_weapons()
	var right_weapon_container: ItemContainer = weapons[1]
	var right_weapon: Item = null

	if right_weapon:
		right_weapon = right_weapon_container.item
	else:
		return
	
	if category == 0:
		@warning_ignore("int_as_enum_without_cast")
		right_weapon.selected_attacks[Enums.AttackCategory.STRIKE] = attack_type
	elif category == 1:
		@warning_ignore("int_as_enum_without_cast")
		right_weapon.selected_attacks[Enums.AttackCategory.SHOOT] = attack_type
	elif category == 2:
		@warning_ignore("int_as_enum_without_cast")
		right_weapon.selected_attacks[Enums.AttackCategory.THROW] = attack_type
	#print("Active attack type changed.")

func on_category_button_toggled(button_pressed: bool, category) -> void:
	if not button_pressed:
		return
	var character = Global.selected_char
	if not character:
		return

	character.data.equipment.active_category = category
	#print("Active category changed.")
	update_active_attack_buttons()

func on_weapon_button_toggled(button_pressed: bool, hand: int) -> void:
	if not button_pressed:
		return
	if Global.selected_char:
		Global.selected_char.set_active_hand(hand)
		print("Active hand changed.")

func on_weapon_set_toggled(_button_pressed: bool) -> void:
	if Global.selected_char:
		if Global.selected_char.get_active_set() == 0:
			Global.selected_char.set_active_set(1)
		else:
			Global.selected_char.set_active_set(0)
		update_all_character_ui()

func update_active_attack_buttons():
	if ui_node == null or Global.selected_char == null:
		return

	var character = Global.selected_char
	var weapons = character.get_weapons()
	if weapons.size() < 2:
		return

	var left_weapon_container: ItemContainer = weapons[0]
	var right_weapon_container: ItemContainer = weapons[1]
	
	var left_weapon: Item = null
	var right_weapon: Item = null
	
	if left_weapon_container:
		left_weapon = left_weapon_container.item
	if right_weapon_container:
		right_weapon = right_weapon_container.item

	var category: Enums.AttackCategory = character.data.equipment.active_category

	var w1_buttons = [
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType1"),
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType2"),
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/W1_AttackType3")
	]

	var w2_buttons = [
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType1"),
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType2"),
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/W2_AttackType3")
	]

	_update_weapon_buttons(left_weapon, w1_buttons, category)
	_update_weapon_buttons(right_weapon, w2_buttons, category)

	# ----- Left weapon buttons -----

	for button in w1_buttons:
		button.disabled = true
	
	if left_weapon:
		var attack_types = null
		if category == 0:
			if left_weapon.strike:
				attack_types = left_weapon.strike.activity.attack_types
			else:
				attack_types = []
		elif category == 1:
			if left_weapon.shoot:
				attack_types = left_weapon.shoot.activity.attack_types
			else:
				attack_types = []
		elif category == 2:
			if left_weapon.throw:
				attack_types = left_weapon.throw.activity.attack_types
			else:
				attack_types = []

		for type in attack_types:
			if type.id == 0:
				w1_buttons[0].disabled  = false
			elif type.id == 1:
				w1_buttons[1].disabled  = false
			elif type.id == 2:
				w1_buttons[2].disabled  = false

	# ----- Right weapon buttons -----
	
	for button in w2_buttons:
		button.disabled = true
	
	if right_weapon:
		var attack_types = null
		if category == 0:
			if right_weapon.strike:
				attack_types = right_weapon.strike.activity.attack_types
			else:
				attack_types = []
		elif category == 1:
			if right_weapon.shoot:
				attack_types = right_weapon.shoot.activity.attack_types
			else:
				attack_types = []
		elif category == 2:
			if right_weapon.throw:
				attack_types = right_weapon.throw.activity.attack_types
			else:
				attack_types = []

		for type in attack_types:
			if type.id == 0:
				w2_buttons[0].disabled  = false
			elif type.id == 1:
				w2_buttons[1].disabled  = false
			elif type.id == 2:
				w2_buttons[2].disabled  = false

func _update_weapon_buttons(weapon: Item, buttons: Array, category: Enums.AttackCategory):
	if weapon == null:
		return

	var attack = weapon.selected_attacks.get(category)
	if attack == null:
		return

	for i in range(3):
		if buttons[i]:
			buttons[i].button_pressed = attack == i


func update_active_category_buttons():
	if ui_node == null or Global.selected_char == null:
		return
	
	var character = Global.selected_char
	if character == null:
		return
	var active_category = character.data.equipment.active_category

	if c1 and c2 and c3:
		c1.button_pressed = active_category == 0
		c2.button_pressed = active_category == 1
		c3.button_pressed = active_category == 2


func update_weapon_buttons():
	if ui_node == null or Global.selected_char == null:
		return
	
	var character = Global.selected_char
	if character == null:
		return

	if w1 and w2:
		w1.button_pressed = character.data.equipment.active_hand == 0
		w2.button_pressed = character.data.equipment.active_hand == 1


func update_weapon_buttons_text():
	if ui_node == null:
		print("UI node not set!")
		return
	
	var item_container = null

	var character = Global.selected_char
	if !character:
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/Weapon1").text = "None"
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/Weapon2").text = "None"
		return

	var default_item_container = character.data.equipment.get_item_in_slot(Enums.EquipmentSlot.HAND_DEFAULT)

	item_container = character.data.equipment.get_item_in_slot(Enums.EquipmentSlot.HAND_LEFT)
	if item_container and item_container.item:
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/Weapon1").text = item_container.item.name
	else:
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon1Container/Weapon1").text = default_item_container.item.name
	item_container = character.data.equipment.get_item_in_slot(Enums.EquipmentSlot.HAND_RIGHT)
	if item_container and item_container.item:
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/Weapon2").text = item_container.item.name
	else:
		ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Weapon2Container/Weapon2").text = default_item_container.item.name


func _on_update_character_info_page() -> void:
	#Global.character_window.character = Global.selected_char
	Global.character_window.update(Global.selected_char)


func _on_drop_item_on_tile(selected_char):
	var wm = Global.world_manager
	var coords = selected_char.get_coords()
	wm.add_to_tile_contents(last_dragged_item, coords)
	wm.add_item_visual(coords)
	print("Item just added to tile.")


func drag_fail_restore():
	if drag_in_progress and Input.is_action_just_released("mouse_left"):
		if last_dragged_item and not drag_was_dropped:

			var mouse_over_control = get_viewport().gui_get_hovered_control()
			print("UI element under cursor:", mouse_over_control)

			if mouse_over_control == null:
				print("Dropping item on ground.")
				SignalBus.drop_item_on_tile.emit(Global.selected_char)
			elif mouse_over_control != null and mouse_over_control.name == "UI":
				print("Dropping item on ground.")
				SignalBus.drop_item_on_tile.emit(Global.selected_char)
			else:
				print("Drag failed — restoring item.")
				if window_dragged_from == ItemsList.INVENTORY:
					Global.selected_char.data.inventory.add_container(last_dragged_item)
					SignalBus.update_inventory.emit()
				elif window_dragged_from == ItemsList.CONTAINER:
					Global.game_session.container_window.current_container.inventory.add_item(last_dragged_item)
					SignalBus.update_container.emit()

		drag_in_progress = false
		drag_was_dropped = true
		last_dragged_item = null

func update_action_pips():
	if Global.selected_char == null:
		return
	var character = Global.selected_char
	var max_ap = character.get_stat("max_ap")
	var current_ap = character.get_stat("current_ap")
	var container = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/VBoxContainer2/ActionPoints")
	
	for i in container.get_child_count():
		var pip = container.get_child(i)
		if max_ap < i + 1:
			pip.visible = false
		else:
			pip.visible = true
			
	for i in range(max_ap):
		var pip = container.get_child(i)
		if i < current_ap:
			pip.modulate = Color(1, 1, 1, 1)
		else:
			pip.modulate = Color(0.5, 0.5, 0.5, 0.7)

func update_activity_buttons():
	var character = Global.selected_char
	var activities = Global.selected_char.data.activities
	
	var node_grid = ui_node.get_node_or_null("PanelContainer/VBoxContainer/HBoxContainer/Activities")

	for child in node_grid.get_children():
		child.queue_free()

	var count = min(activities.size(), MAX_ACTIVITIES)
	for i in count:
		var final_activity: Activity = activities[i].query_current_activity(character)
		if final_activity.is_invisible == false:
			_create_activity_button(final_activity, node_grid)

func _set_button_active(button: TextureButton, active: bool) -> void:
	var mat = button.material as ShaderMaterial
	if not mat:
		return

	mat.set_shader_parameter("outline_thickness", 2 if active else 0)

func _create_activity_button(activity: Activity, node_grid):
	var button = activity_button.instantiate() as TextureButton
	button.texture_normal = activity.icon

	button.set_meta("activity", activity)
	button.tooltip_text = activity.description
	node_grid.add_child(button)

	var character = Global.selected_char

	#if activity.builds_condition and activity.condition_id == "":
		#push_error("Activity %s builds condition but has no condition_id" % activity.name)

	var condition_id: String = ""
	if activity.condition_toggle and activity.builds_condition:
		condition_id = activity.get_condition_id()

	if activity.builds_condition and condition_id == "":
		push_error("Activity %s builds condition but has no condition_id" % activity.name)

	if activity.builds_condition:
		button.toggle_mode = true

		var active = character.has_condition(condition_id)

		button.set_pressed_no_signal(active)
		_set_button_active(button, active)

		button.toggled.connect(
			Callable(self, "_on_activity_button_toggled").bind(button)
		)
	else:
		button.pressed.connect(
			Callable(self, "_on_activity_button_pressed").bind(button)
		)


func update_spell_list():
	var character = Global.selected_char
	for child in spell_list.get_children():
		child.queue_free()

	if character.data.spells_ready.is_empty():
		spell_list.visible = false
		scroll_container.visible = false
		separator.visible = false
		slider.visible = false
		return

	spell_list.visible = true
	scroll_container.visible = true
	separator.visible = true
	slider.visible = true
	
	slider.max_value = character.get_stat("max_spell_rank")
	slider.value = character.get_stat("current_spell_rank")
	for spell in character.data.spells_ready:
		var button = spell_button.instantiate()
		button.user = character
		button.spell = spell
		spell_list.add_child(button)
		
	update_spell_list_for_chosen_rank()


func update_concentration_slots():
	var character = Global.selected_char
	for child in concentrations.get_children():
		child.queue_free()

	var concentration_slots: int = character.get_stat_enum(Enums.StatType.POINT, Enums.Point.CONCENTRATION)
	for i in range(concentration_slots):
		var slot: ConcentrationSlot = concentration_slot.instantiate()
		if i < character.data.concentrations.size():
			var concentration: Concentration = character.data.concentrations[i]
			slot.setup(concentration)
		else:
			slot.setup(null) # Empty slot
		concentrations.add_child(slot)


func update_char_ui_point_values():
	var creature = Global.selected_char
	if !creature:
		return

	var current_hp: int = creature.get_stat("current_hp")
	var max_hp: int = creature.get_stat("max_hp")

	hp_bar.max_value = max_hp
	hp_bar.value     = current_hp
	hp_label.text    = "%d/%d" % [current_hp, max_hp]

	var current_pp: int = creature.get_stat("current_pp")
	var max_pp: int = creature.get_stat("max_pp")
	var reserved_pp: int = creature.get_stat("reserved_pp")

	pp_bar.max_value = max_pp
	pp_bar.value = current_pp
	pp_bar_proj.max_value = max_pp
	
	PP_bar_reserved.max_value = max_pp
	PP_bar_reserved.value = reserved_pp
	if PP_bar_reserved.value > 0:
		PP_bar_reserved.visible = true
	else:
		PP_bar_reserved.visible = false

	update_pp_bar_proj(creature)

	pp_label.text    = "%d/%d" % [current_pp, max_pp]

	var current_ep: int = creature.get_stat("current_ep")
	var max_ep: int = creature.get_stat("max_ep")

	ep_bar.max_value = max_ep
	ep_bar.value     = current_ep
	ep_label.text    = "%d/%d" % [current_ep, max_ep]


func update_all_character_ui():
	var creature: Creature = Global.selected_char
	if !creature or creature != Global.focus_char:
		return

	update_char_ui_point_values()
	update_weapon_buttons()
	update_weapon_buttons_text()
	update_active_category_buttons()
	update_active_attack_buttons()
	update_action_pips()
	update_spell_list()
	update_concentration_slots()
	update_activity_buttons()
	#await get_tree().process_frame

func _on_activity_button_toggled(_pressed: bool, button: TextureButton):
	var activity = button.get_meta("activity")
	if not activity:
		return

	var condition_id = activity.get_condition_id()
	var active = Global.focus_char.has_condition(condition_id)
	
	if active:
		Global.focus_char.remove_condition_by_id(condition_id)
	else:
		Global.focus_char.perform_activity(activity, Global.focus_char.get_coords())

	button.set_pressed_no_signal(active)
	_set_button_active(button, active)


func _on_activity_button_pressed(button: TextureButton):
	var activity = button.get_meta("activity")
	if not activity:
		return
	
	if activity and activity.has_method("execute"):
		Global.focus_char.perform_activity(activity)
	else:
		print("Invalid or missing activity.")


func _on_toggle_end_turn_button():
	if end_turn_button.disabled == true:
		end_turn_button.disabled = false
	else:
		end_turn_button.disabled = true


func _on_crisis_state_changed():
	crisis_button.set_pressed_no_signal(Global.crisis_manager.crisis_mode)


func update_pp_bar_proj(creature: Creature):
	var pp_bar_fill: StyleBoxFlat = pp_bar.get_theme_stylebox("fill").duplicate()
	var current_pp: int = creature.get_stat("current_pp")

	if creature.data.casting_table:
		var current_spell_cost = creature.get_current_spell_cost()
		var projected_value: int = current_pp - current_spell_cost
		pp_bar_proj.value = projected_value
		if projected_value <= 0:
			pp_bar_fill.bg_color = Color.RED
			pp_bar.add_theme_stylebox_override("fill", pp_bar_fill)
		else:
			pp_bar_fill.bg_color = Color.CYAN
			pp_bar.add_theme_stylebox_override("fill", pp_bar_fill)
	else:
		pp_bar_proj.value = current_pp


func _on_slider_value_changed(value):
	var creature = Global.selected_char
	creature.set_current_spell_rank(value)
	slider.tooltip_text = "Spell rank selected: %d" % creature.data.current_spell_rank
	
	pp_bar_proj.visible = true
	
	update_pp_bar_proj(creature)
	update_spell_list_for_chosen_rank()


func update_spell_list_for_chosen_rank():
	for child in spell_list.get_children():
		if child.spell.minimum_rank > Global.selected_char.data.current_spell_rank:
			child.modulate = Color(0.5, 0.5, 0.5, 1.0)
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			child.modulate = Color(1, 1, 1, 1.0)
			child.mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	#SignalBus.update_inventory.connect(_on_update_inventory_window)
	#SignalBus.update_character_info_page.connect(_on_update_character_info_page)
	SignalBus.drop_item_on_tile.connect(_on_drop_item_on_tile)
	SignalBus.update_all_character_ui.connect(update_all_character_ui)
	SignalBus.update_char_ui_point_values.connect(update_char_ui_point_values)
	SignalBus.update_concentration_slots.connect(update_concentration_slots)
	SignalBus.toggle_end_turn_button.connect(_on_toggle_end_turn_button)
	SignalBus.crisis_state_changed.connect(_on_crisis_state_changed)
	await get_tree().process_frame
	#await get_tree().process_frame
	#await get_tree().process_frame
	#await get_tree().create_timer(0.1).timeout
