extends CanvasLayer

@onready var load_buttons: Array[TextureButton] = [
	%LoadBtn1,
	%LoadBtn2,
	%LoadBtn3
]

@onready var del_buttons: Array[TextureButton] = [
	%LoadDel1,
	%LoadDel2,
	%LoadDel3
]

@onready var info_labels: Array[Label] = [
	%LoadInfo1,
	%LoadInfo2,
	%LoadInfo3
]

@onready var close_btn: TextureButton = %CloseBtn

func _ready() -> void:
	close_btn.focus_mode = Control.FOCUS_NONE
	for btn in load_buttons:
		btn.focus_mode = Control.FOCUS_NONE
	for btn in del_buttons:
		btn.focus_mode = Control.FOCUS_NONE
	
	_refresh_slots_ui()

func _input(event: InputEvent) -> void:
	# Close only LoadMenu when pressing ESC while it is visible
	if visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()

func open_menu() -> void:
	_refresh_slots_ui()
	visible = true

func close_menu() -> void:
	visible = false

func _load_from_slot(slot: int) -> void:
	if SignalBus.load_game(slot):
		await _show_loaded_feedback(slot)
		close_menu()

func _delete_slot(slot: int) -> void:
	if SignalBus.delete_save(slot):
		_refresh_slots_ui()

func _show_loaded_feedback(slot: int) -> void:
	var btn: TextureButton = load_buttons[slot - 1]
	var label: Label = _get_button_label(btn)
	if not label:
		return
	
	label.text = "Loaded!"
	await get_tree().create_timer(0.5).timeout
	
	if is_instance_valid(label):
		label.text = "Load"

func _refresh_slots_ui() -> void:
	for i in range(load_buttons.size()):
		var slot_num: int = i + 1
		var info_label: Label = info_labels[i]
		var load_btn: TextureButton = load_buttons[i]
		var del_btn: TextureButton = del_buttons[i]
		
		var info: Dictionary = SignalBus.get_slot_info(slot_num)
		var has_save: bool = info.get("exists", false)
		
		load_btn.disabled = not has_save
		del_btn.disabled = not has_save
		load_btn.modulate = Color.WHITE if has_save else Color(0.5, 0.5, 0.5, 0.7)
		del_btn.modulate = Color.WHITE if has_save else Color(0.5, 0.5, 0.5, 0.7)
		
		if not has_save:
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

func _get_button_label(btn: TextureButton) -> Label:
	for child in btn.get_children():
		if child is Label:
			return child
	return null

func _on_close_btn_pressed() -> void:
	close_menu()

func _on_load_btn_1_pressed() -> void:
	_load_from_slot(1)

func _on_load_del_1_pressed() -> void:
	_delete_slot(1)

func _on_load_btn_2_pressed() -> void:
	_load_from_slot(2)

func _on_load_del_2_pressed() -> void:
	_delete_slot(2)

func _on_load_btn_3_pressed() -> void:
	_load_from_slot(3)

func _on_load_del_3_pressed() -> void:
	_delete_slot(3)
