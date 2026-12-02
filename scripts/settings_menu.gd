extends CanvasLayer

@export var master_bus_name: String = "Master"
@export var bgm_bus_name: String = "BGM"

@onready var master_slider: HSlider = %MasterSlider
@onready var bgm_slider: HSlider = %BGMSlider

@onready var left_btn: Button = %LeftBtn
@onready var right_btn: Button = %RightBtn
@onready var jump_btn: Button = %JumpBtn

@onready var close_button: Button = %CloseBtn
@onready var quit_button: Button = %QuitBtn

var master_bus_idx: int
var bgm_bus_idx: int

# Rebind state management variables.
var action_to_rebind: String = ""
var button_being_rebound: Button = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	
	master_bus_idx = AudioServer.get_bus_index(master_bus_name)
	bgm_bus_idx = AudioServer.get_bus_index(bgm_bus_name)
	
	# Convert linear factor (0.0-1.0) to percentage (0-100) for UI sliders.
	if master_bus_idx != -1 and master_slider:
		master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus_idx)) * 100.0
		master_slider.value_changed.connect(_on_master_slider_value_changed)
		
	if bgm_bus_idx != -1 and bgm_slider:
		bgm_slider.value = db_to_linear(AudioServer.get_bus_volume_db(bgm_bus_idx)) * 100.0
		bgm_slider.value_changed.connect(_on_bgm_slider_value_changed)

	_update_button_text(left_btn, "move_left")
	_update_button_text(right_btn, "move_right")
	_update_button_text(jump_btn, "jump")

	# Disable focus mode on all UI buttons to prevent spacebar/navigation focus hijack.
	_disable_all_button_focus()

func open_menu() -> void:
	show()
	get_tree().paused = true
	# Release any active GUI focus when opening.
	get_viewport().gui_release_focus()

func close_menu() -> void:
	hide()
	get_tree().paused = false
	# Release GUI focus on close so Space key won't re-trigger previous buttons.
	get_viewport().gui_release_focus()

func _disable_all_button_focus() -> void:
	# Safely iterate through UI buttons and set focus_mode to FOCUS_NONE.
	var buttons: Array[Button] = [left_btn, right_btn, jump_btn, close_button, quit_button]
	for btn in buttons:
		if btn:
			btn.focus_mode = Control.FOCUS_NONE

func _on_close_btn_pressed() -> void:
	close_menu()

func _on_left_btn_pressed() -> void:
	_start_rebinding(left_btn, "move_left")

func _on_right_btn_pressed() -> void:
	_start_rebinding(right_btn, "move_right")

func _on_jump_btn_pressed() -> void:
	_start_rebinding(jump_btn, "jump")

func _on_quit_btn_pressed() -> void:
	get_tree().quit()

func _on_master_slider_value_changed(value: float) -> void:
	if master_bus_idx != -1:
		var linear_val: float = value / 100.0
		AudioServer.set_bus_volume_db(master_bus_idx, linear_to_db(linear_val))

func _on_bgm_slider_value_changed(value: float) -> void:
	if bgm_bus_idx != -1:
		var linear_val: float = value / 100.0
		AudioServer.set_bus_volume_db(bgm_bus_idx, linear_to_db(linear_val))

func _start_rebinding(btn: Button, action_name: String) -> void:
	action_to_rebind = action_name
	button_being_rebound = btn
	if btn:
		btn.text = "Press Key..."
	
	# Release UI focus when starting rebind mode.
	get_viewport().gui_release_focus()

func _update_button_text(btn: Button, action_name: String) -> void:
	if not btn:
		return
	var events = InputMap.action_get_events(action_name)
	if events.size() > 0:
		btn.text = events[0].as_text().trim_suffix(" (Physical)")
	else:
		btn.text = "None"

func _input(event: InputEvent) -> void:
	# 1. Handle key rebinding using _input to intercept keys before GUI consumes them.
	if action_to_rebind != "" and event is InputEventKey and event.is_pressed():
		# Ignore echo events when a key is held down.
		if event.is_echo():
			return

		InputMap.action_erase_events(action_to_rebind)
		InputMap.action_add_event(action_to_rebind, event)
		_update_button_text(button_being_rebound, action_to_rebind)
		
		action_to_rebind = ""
		button_being_rebound = null
		get_viewport().gui_release_focus()
		get_viewport().set_input_as_handled()
		return

	# 2. Toggle settings menu on ESC key press (ui_cancel action).
	if event.is_action_pressed("ui_cancel") and action_to_rebind == "":
		if visible:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
