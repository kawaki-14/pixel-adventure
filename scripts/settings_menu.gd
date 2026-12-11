extends CanvasLayer

# Toggle between Main Menu mode and In-Game mode
@export var is_in_game: bool = false
@export_file("*.tscn") var main_menu_scene_path: String = "res://scenes/main_menu.tscn"

signal restart_requested
signal home_requested

@onready var audio_panel: TextureRect = %AudioPanel
@onready var controls_panel: TextureRect = %ControlsPanel
@onready var audio_tab_btn: TextureButton = %AudioTabBtn
@onready var controls_tab_btn: TextureButton = %ControlsTabBtn
@onready var audio_tab_label: CanvasItem = %AudioTabLabel
@onready var controls_tab_label: CanvasItem = %ControlsTabLabel

@onready var master_slider: HSlider = %MasterSlider
@onready var bgm_slider: HSlider = %BGMSlider

@onready var close_btn: TextureButton = %CloseBtn
@onready var save_btn: TextureButton = %SaveBtn
@onready var load_btn: TextureButton = %LoadBtn
@onready var home_btn: TextureButton = %HomeBtn
@onready var restart_btn: TextureButton = %RestartBtn
@onready var quit_btn: TextureButton = %QuitBtn
@onready var left_key_btn: TextureButton = %LeftKeyBtn
@onready var right_key_btn: TextureButton = %RightKeyBtn
@onready var jump_key_btn: TextureButton = %JumpKeyBtn

@onready var quit_popup: CanvasLayer = %QuitPopup
@onready var save_menu: CanvasLayer = %SaveMenu
@onready var load_menu: CanvasLayer = %LoadMenu

# Map InputMap action names to their UI buttons and track active rebinding state
var key_buttons: Dictionary = {}
var listening_action: String = ""

func _ready() -> void:
	# Configure button visibility based on whether this menu is in-game or in main menu
	save_btn.visible = not is_in_game
	load_btn.visible = not is_in_game
	home_btn.visible = is_in_game
	restart_btn.visible = is_in_game
	
	# Initialize action-to-button mapping
	key_buttons = {
		"move_left": left_key_btn,
		"move_right": right_key_btn,
		"jump": jump_key_btn
	}
	
	# Connect tab switching signals
	audio_tab_btn.pressed.connect(_switch_to_tab.bind(true))
	controls_tab_btn.pressed.connect(_switch_to_tab.bind(false))
	
	# Sync UI with current AudioServer volumes and InputMap keys
	_sync_audio_sliders()
	_refresh_key_labels()
	
	# Default to Audio tab on open
	_switch_to_tab(true)

func _input(event: InputEvent) -> void:
	# Intercept key presses when waiting to rebind a control
	if listening_action == "":
		return
		
	if event is InputEventKey and event.pressed and not event.echo:
		# Consume event so ESC won't close the pause menu while canceling a keybind
		get_viewport().set_input_as_handled()
		
		if event.keycode == KEY_ESCAPE:
			listening_action = ""
			_refresh_key_labels()
			get_viewport().gui_release_focus()
			return
			
		InputMap.action_erase_events(listening_action)
		InputMap.action_add_event(listening_action, event)
		
		listening_action = ""
		_refresh_key_labels()
		get_viewport().gui_release_focus()

func _unhandled_input(event: InputEvent) -> void:
	# Allow ESC key to toggle settings/pause menu ONLY when inside gameplay levels
	if not is_in_game:
		return
		
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if visible:
			close_menu()
		else:
			open_menu()

func open_menu() -> void:
	_sync_audio_sliders()
	_refresh_key_labels()
	get_viewport().gui_release_focus()
	show()
	if is_in_game:
		get_tree().paused = true

func close_menu() -> void:
	listening_action = ""
	_refresh_key_labels()
	get_viewport().gui_release_focus()
	hide()
	if is_in_game:
		get_tree().paused = false

func _start_listening(action_name: String) -> void:
	listening_action = action_name
	_refresh_key_labels()
	var label: Label = key_buttons[action_name].get_node_or_null("Label")
	if label:
		label.text = "..."

func _refresh_key_labels() -> void:
	for action_name: String in key_buttons:
		var label: Label = key_buttons[action_name].get_node_or_null("Label")
		if not label:
			continue
		var events: Array[InputEvent] = InputMap.action_get_events(action_name)
		if events.is_empty():
			label.text = "NONE"
		elif events[0] is InputEventKey:
			label.text = _get_clean_key_name(events[0])

func _get_clean_key_name(key_event: InputEventKey) -> String:
	var code: Key = key_event.keycode if key_event.keycode != KEY_NONE else DisplayServer.keyboard_get_keycode_from_physical(key_event.physical_keycode)
	return OS.get_keycode_string(code).to_upper()

func _sync_audio_sliders() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1:
		master_slider.value = 0.0 if AudioServer.is_bus_mute(master_idx) else db_to_linear(AudioServer.get_bus_volume_db(master_idx))
		
	var bgm_idx := AudioServer.get_bus_index("BGM")
	if bgm_idx != -1:
		bgm_slider.value = 0.0 if AudioServer.is_bus_mute(bgm_idx) else db_to_linear(AudioServer.get_bus_volume_db(bgm_idx))

func _set_bus_volume(bus_name: String, linear_value: float) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear_value))
	AudioServer.set_bus_mute(bus_idx, is_equal_approx(linear_value, 0.0))

func _switch_to_tab(is_audio: bool) -> void:
	if listening_action != "":
		listening_action = ""
		_refresh_key_labels()
		
	audio_panel.visible = is_audio
	controls_panel.visible = not is_audio
	
	var active_text_color := Color("#1e1e28")
	var inactive_text_color := Color.WHITE
	audio_tab_label.modulate = active_text_color if is_audio else inactive_text_color
	controls_tab_label.modulate = inactive_text_color if is_audio else active_text_color

func _on_close_btn_pressed() -> void:
	close_menu()

func _on_save_btn_pressed() -> void:
	save_menu.open_menu()

func _on_load_btn_pressed() -> void:
	load_menu.open_menu()

func _on_home_btn_pressed() -> void:
	# Unpause tree before returning to Main Menu so the menu won't stay frozen
	get_tree().paused = false
	home_requested.emit()
	if ResourceLoader.exists(main_menu_scene_path):
		get_tree().change_scene_to_file(main_menu_scene_path)

func _on_restart_btn_pressed() -> void:
	close_menu()
	restart_requested.emit()

func _on_quit_btn_pressed() -> void:
	quit_popup.open_popup()

func _on_left_key_btn_pressed() -> void:
	_start_listening("move_left")

func _on_right_key_btn_pressed() -> void:
	_start_listening("move_right")

func _on_jump_key_btn_pressed() -> void:
	_start_listening("jump")

func _on_master_slider_value_changed(value: float) -> void:
	_set_bus_volume("Master", value)

func _on_bgm_slider_value_changed(value: float) -> void:
	_set_bus_volume("BGM", value)
