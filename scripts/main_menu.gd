extends Node2D

@export_file("*.tscn") var main_game_scene_path: String = "res://scenes/main.tscn"

@onready var fade: ColorRect = $HUD/Fade

func _ready() -> void:
	fade.modulate.a = 1.0
	await _fade(0.0)

func _on_start_pressed() -> void:
	_set_buttons_disabled(true)
	
	await _fade(1.0)
	
	if ResourceLoader.exists(main_game_scene_path):
		get_tree().change_scene_to_file(main_game_scene_path)
	else:
		print("Cannot find main game scene path: ", main_game_scene_path)

func _on_level_select_pressed() -> void:
	# Handle level select button click.
	pass

func _on_settings_pressed() -> void:
	$SettingsMenu.open_menu()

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
