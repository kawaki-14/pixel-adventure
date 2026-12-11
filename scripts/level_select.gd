extends CanvasLayer


@export_file("*.tscn") var main_game_scene_path: String = "res://scenes/main.tscn"
@export_file("*.tscn") var main_menu_path: String = "res://scenes/main_menu.tscn"

@onready var level_grid: GridContainer = %LevelGrid
@onready var back_btn: TextureButton = %BackBtn

func _ready() -> void:
	# Automatically bind level numbers (1 to 15) to every button inside LevelGrid
	var level_buttons := level_grid.get_children()
	for i in range(level_buttons.size()):
		var btn := level_buttons[i] as BaseButton
		if btn:
			var level_num: int = i + 1
			btn.focus_mode = Control.FOCUS_NONE
			btn.pressed.connect(_on_level_selected.bind(level_num))

func _input(event: InputEvent) -> void:
	# Allow pressing ESC to return when this screen is visible
	if visible and event.is_action_pressed("ui_cancel"):
		_on_back_btn_pressed()
		get_viewport().set_input_as_handled()

func _on_level_selected(level_num: int) -> void:
	SignalBus.selected_level = level_num
	
	for btn in level_grid.get_children():
		if btn is BaseButton:
			btn.disabled = true
	
	# Switch to main scene so all core game logic initializes properly
	if ResourceLoader.exists(main_game_scene_path):
		get_tree().change_scene_to_file(main_game_scene_path)
	else:
		push_warning("Main scene not found: " + main_game_scene_path)

func _on_back_btn_pressed() -> void:
	if get_parent().name == "MainMenu":
		visible = false
	elif ResourceLoader.exists(main_menu_path):
		get_tree().change_scene_to_file(main_menu_path)
