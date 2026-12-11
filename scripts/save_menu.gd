extends CanvasLayer

@onready var slot_buttons: Array[TextureButton] = [
	%SaveSlot1,
	%SaveSlot2,
	%SaveSlot3
]

@onready var close_btn: TextureButton = %CloseBtn

func _ready() -> void:
	close_btn.focus_mode = Control.FOCUS_NONE
	for btn in slot_buttons:
		btn.focus_mode = Control.FOCUS_NONE
	
	_refresh_slots_ui()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()

func open_menu() -> void:
	_refresh_slots_ui()
	visible = true

func close_menu() -> void:
	# Hide the save menu
	# Ẩn menu lưu game
	visible = false

func _save_to_slot(slot: int) -> void:
	if SignalBus.save_game(slot):
		_refresh_slots_ui()
		_show_saved_feedback(slot)

func _show_saved_feedback(slot: int) -> void:
	var btn: TextureButton = slot_buttons[slot - 1]
	var label: Label = btn.get_node_or_null("Label")
	if not label:
		return
	
	label.text = "Saved!"
	await get_tree().create_timer(0.8).timeout
	
	if is_instance_valid(label):
		label.text = "Save"

func _refresh_slots_ui() -> void:
	for i in range(slot_buttons.size()):
		var slot_num: int = i + 1
		var info_label: Label = get_node_or_null("%%SlotInfo%d" % slot_num)
		if not info_label:
			continue
		
		var info: Dictionary = SignalBus.get_slot_info(slot_num)
		if not info.get("exists", false):
			info_label.text = "SLOT %d: EMPTY" % slot_num
		else:
			info_label.text = _format_slot_summary(slot_num, info)

func _format_slot_summary(slot: int, info: Dictionary) -> String:
	var time_str: String = SignalBus.format_time(info.get("play_time", 0.0))
	
	var fruits: Dictionary = info.get("total_fruits", {})
	var red: int = fruits.get(SignalBus.FruitGroup.GROUP_1_RED, 0)
	var yellow: int = fruits.get(SignalBus.FruitGroup.GROUP_2_YELLOW, 0)
	var green: int = fruits.get(SignalBus.FruitGroup.GROUP_3_GREEN, 0)
	
	var cleared_count: int = info.get("best_level_times", {}).size()
	
	var total_deaths: int = 0
	for deaths in info.get("level_deaths", {}).values():
		total_deaths += int(deaths)
	
	return "SLOT %d  |  TIME: %s\nFRUITS: %d/%d/%d  |  CLEARED: %d  |  DEATHS: %d" % [
		slot, time_str, red, yellow, green, cleared_count, total_deaths
	]

func _on_close_btn_pressed() -> void:
	close_menu()

func _on_save_slot_1_pressed() -> void:
	_save_to_slot(1)

func _on_save_slot_2_pressed() -> void:
	_save_to_slot(2)

func _on_save_slot_3_pressed() -> void:
	_save_to_slot(3)
