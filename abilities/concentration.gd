extends Resource
class_name Concentration

@export var linked_conditions: Array[Condition] = []

@export_storage var area_follows_target: bool = false
@export_storage var source_uid = null
#@export_storage var source_user_uid = null
@export_storage var start_time: int
@export_storage var PP_consumed: int = 0
@export_storage var PP_reserved: int = 0

@export_storage var name: String = ""
@export_storage var id: String = ""
@export_storage var drains_pp: bool = false

var source = null
var information: String = ""


func setup(src, drain: bool = false):
	if src:
		name = src.name
		id = src.id
		if src.user:
			source = src.user
	if source:
		source_uid = source.get_uid()
	start_time = Global.time_manager.get_total_seconds()

	if drain:
		drains_pp = true

	#setup_signals()


func re_setup() -> void:
	if !source:
		source = Global.state_manager.get_creature_by_uid(source_uid)
	setup_signals()
	for condition in linked_conditions:
		if condition is AreaCondition:
			print("LINKED CONDITION")
			print(condition.get_instance_id())
			print(condition.uid)
			print(condition.resource_path)


func setup_signals():
	if drains_pp:
		if not SignalBus.time_changed.is_connected(tick_tock):
			SignalBus.time_changed.connect(tick_tock)

	for condition in linked_conditions:
		if not condition.ended.is_connected(cancel):
			condition.ended.connect(cancel)
			
		if not condition.info.is_connected(update_info):
			condition.info.connect(update_info)

		condition.send_info()


func finalize_setup(PP_amount: int):
	PP_reserved = PP_amount
	setup_signals()
	#for condition in linked_conditions:
		#if not condition.ended.is_connected(cancel):
			#condition.ended.connect(cancel)
	



func update_info(received_info: String):
	information = received_info
	SignalBus.update_concentration_slots.emit()


func tick_tock(_days, _hours, _minutes, _seconds):
	var current_time: int = Global.time_manager.get_total_seconds()
	@warning_ignore("integer_division")
	var elapsed_rounds: int = (current_time - start_time) / 6
	
	var rounds_to_charge = elapsed_rounds - PP_consumed
	if rounds_to_charge <= 0:
		return

	for i in range(rounds_to_charge):
		if not source.consume_pp(1):
			cancel()
			return
		PP_consumed += 1
		SignalBus.update_char_ui_point_values.emit()
		#SignalBus.update_all_character_ui.emit()


func register_condition(condition: Condition):
	if not linked_conditions.has(condition):
		linked_conditions.append(condition)


func cancel():
	if SignalBus.time_changed.is_connected(tick_tock):
		SignalBus.time_changed.disconnect(tick_tock)
	
	for condition: Condition in linked_conditions:
		if is_instance_valid(condition):
			if condition.ended.is_connected(cancel):
				condition.ended.disconnect(cancel)
			if condition.info.is_connected(update_info):
				condition.info.disconnect(update_info)
			condition.remove_source(id)
	linked_conditions.clear()
	source.reserve_pp(-PP_reserved)
	source.remove_concentration(self)
	SignalBus.update_all_character_ui.emit()


func move_area(reaction_event: ReactionEvent) -> void:
	for condition in linked_conditions:
		condition.move_area(reaction_event)
