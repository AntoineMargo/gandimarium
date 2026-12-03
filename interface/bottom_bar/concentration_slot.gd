extends Button
class_name ConcentrationSlot

var concentration: Concentration = null

#@onready var button_icon = $HBoxContainer/Icon
#@onready var button_label = $HBoxContainer/Label

func setup(concent: Concentration):
	if concent:
		self.concentration = concent
		
		#var condition: Condition = concentration.linked_conditions[0]
		#var condition_icon: Texture2D = condition.icon
		#if condition_icon:
			#$HBoxContainer/Icon.texture = concentration.linked_conditions[0].icon
		
		#button_label.text = concentration.get_ui_label()
		#self.text = concentration.source.name
		
		var concentration_info: String = concentration.information
		if concentration_info.is_empty():
			self.text = concentration.name
		else:
			var display_text: String = concentration.name + '\n' + '(' + concentration.information + ')'
			self.text = display_text
	else:
		self.text = ""

func _pressed():
	if concentration:
		concentration.cancel()
		self.concentration = null
		self.text = ""
		SignalBus.update_all_character_ui.emit()
