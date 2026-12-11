extends Node2D

@export_file("*.tscn") var main_game_scene_path: String = "res://scenes/main.tscn"

@onready var fade: ColorRect = $HUD/Fade
@onready var settings_menu: CanvasLayer = %SettingsMenu
@onready var skin_shop: CanvasLayer = %SkinShop

@onready var group1_label: Label = %Group1Label
@onready var group2_label: Label = %Group2Label
@onready var group3_label: Label = %Group3Label

func _ready() -> void:
	settings_menu.hide()
	skin_shop.hide()
	_update_fruit_counters()
	
	SignalBus.fruits_updated.connect(_update_fruit_counters)
	
	fade.modulate.a = 1.0
	await _fade(0.0)

func _update_fruit_counters() -> void:
	group1_label.text = str(SignalBus.total_fruits[SignalBus.FruitGroup.GROUP_1_RED])
	group2_label.text = str(SignalBus.total_fruits[SignalBus.FruitGroup.GROUP_2_YELLOW])
	group3_label.text = str(SignalBus.total_fruits[SignalBus.FruitGroup.GROUP_3_GREEN])

func _on_start_pressed() -> void:
	SignalBus.selected_level = 1
	
	_set_buttons_disabled(true)
	
	await _fade(1.0)
	
	if ResourceLoader.exists(main_game_scene_path):
		get_tree().change_scene_to_file(main_game_scene_path)
	else:
		print("Cannot find main game scene path: ", main_game_scene_path)

func _on_skins_pressed() -> void:
	get_viewport().gui_release_focus()
	skin_shop.open_shop()

func _on_level_select_pressed() -> void:
	_set_buttons_disabled(true)
	await _fade(1.0)
	
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_settings_pressed() -> void:
	get_viewport().gui_release_focus()
	settings_menu.open_menu()

func _fade(to_progress: float) -> void:
	if not fade.material or not fade.material is ShaderMaterial:
		return

	var tween := create_tween()
	var mat = fade.material as ShaderMaterial
	
	tween.tween_property(mat, "shader_parameter/progress", to_progress, 0.75).set_trans(Tween.TRANS_SINE)
	await tween.finished

func _set_buttons_disabled(disabled: bool) -> void:
	$HUD/ButtonManager/Start.disabled = disabled
	$HUD/ButtonManager/LevelSelect.disabled = disabled
	$HUD/ButtonManager/Settings.disabled = disabled
