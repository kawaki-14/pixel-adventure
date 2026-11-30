extends CanvasLayer

@export var master_bus_name: String = "Master"
@export var bgm_bus_name: String = "BGM"

# Unique Name references for UI components (bypasses container hierarchy paths).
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
	if master_bus_idx != -1:
		master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus_idx)) * 100.0
		master_slider.value_changed.connect(_on_master_slider_value_changed)
		
	if bgm_bus_idx != -1:
		bgm_slider.value = db_to_linear(AudioServer.get_bus_volume_db(bgm_bus_idx)) * 100.0
		bgm_slider.value_changed.connect(_on_bgm_slider_value_changed)

	_update_button_text(left_btn, "move_left")
	_update_button_text(right_btn, "move_right")
	_update_button_text(jump_btn, "jump")

func open_menu() -> void:
	show()
	get_tree().paused = true

func close_menu() -> void:
	hide()
	get_tree().paused = false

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
	btn.text = "Press Key..."

func _update_button_text(btn: Button, action_name: String) -> void:
	if not btn:
		return
	var events = InputMap.action_get_events(action_name)
	if events.size() > 0:
		btn.text = events[0].as_text().trim_suffix(" (Physical)")
	else:
		btn.text = "None"

func _unhandled_input(event: InputEvent) -> void:
	# 1. If currently in key rebinding mode, assign the new key.
	if action_to_rebind != "" and event is InputEventKey and event.is_pressed():
		InputMap.action_erase_events(action_to_rebind)
		InputMap.action_add_event(action_to_rebind, event)
		_update_button_text(button_being_rebound, action_to_rebind)
		
		action_to_rebind = ""
		button_being_rebound = null
		get_viewport().set_input_as_handled()
		return

	# 2. Toggle settings popup on ESC key press (ui_cancel action).
	if event.is_action_pressed("ui_cancel"):
		if visible:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
