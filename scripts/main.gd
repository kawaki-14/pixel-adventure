extends Node2D

@onready var fade: ColorRect = $HUD/Fade
@onready var settings_menu: CanvasLayer = %SettingsMenu

const path_begin = "res://scenes/levels/level"
var current_level_root: Node = null
var level: int = 1
var score: int = 0

var level_timer: float = 0.0
var is_tracking_time: bool = false

var level_fruits: Dictionary = {
	SignalBus.FruitGroup.GROUP_1_RED: 0,
	SignalBus.FruitGroup.GROUP_2_YELLOW: 0,
	SignalBus.FruitGroup.GROUP_3_GREEN: 0
}

func _ready() -> void:
	level = SignalBus.selected_level
	
	settings_menu.restart_requested.connect(_on_restart_requested)
	
	$BGM.play()
	fade.modulate.a = 1.0
	current_level_root = get_node_or_null("LevelRoot")
	await _load_level(level, true)

func _process(delta: float) -> void:
	if is_tracking_time:
		level_timer += delta

# Level management

func _load_level(level_number: int, first_load: bool) -> void:
	is_tracking_time = false
	
	# Fade out / Làm tối màn hình
	if not first_load:
		await _fade(1.0)
	
	# Delete the current level
	if current_level_root:
		current_level_root.queue_free()
	
	# Load and instantiate the new level
	var level_path = "res://scenes/levels/level%s.tscn" % level_number
	var level_loaded: bool = false
	if ResourceLoader.exists(level_path):
		current_level_root = load(level_path).instantiate()
		add_child(current_level_root)
		current_level_root.name = "LevelRoot"
		_setup_level(current_level_root)
		level_loaded = true
	else:
		print("Cannot find level path")
	
	# Fade in
	await _fade(0.0)
	
	if level_loaded:
		level_timer = 0.0
		is_tracking_time = true

func _setup_level(level_root: Node) -> void:
	# Connect Flag
	var flag = level_root.get_node_or_null("Flag")
	if flag and flag.has_signal("level_completed"):
		flag.level_completed.connect(_on_flag_entered)
	
	# Connect Collectibles
	var collectibles = level_root.get_node_or_null("Collectibles")
	if collectibles:
		for collectible in collectibles.get_children():
			if collectible.has_signal("collected"):
				collectible.collected.connect(_on_fruit_collected)
	
	# Connect Player
	var player = level_root.get_node_or_null("Player")
	if player and player.has_signal("player_died"):
		player.player_died.connect(_on_player_died)

func _on_fruit_collected(group: SignalBus.FruitGroup) -> void:
	level_fruits[group] += 1

func _reset_level_fruits() -> void:
	for group in level_fruits:
		level_fruits[group] = 0

# Signal handlers

func _on_restart_requested() -> void:
	is_tracking_time = false
	_reset_level_fruits()
	await _load_level(level, false)

func _on_flag_entered() -> void:
	is_tracking_time = false
	
	SignalBus.record_level_clear(level, level_timer)
	SignalBus.add_fruits(level_fruits)
	_reset_level_fruits()
	 
	var next_level_path = "res://scenes/levels/level%s.tscn" % (level + 1)
	if not ResourceLoader.exists(next_level_path):
		await _fade(1.0)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	
	level += 1
	SignalBus.selected_level = level
	
	print("Level " + str(level))
	await _load_level(level, false)

func _increase_score() -> void:
	score += 1
	print(score)

func _on_player_died() -> void:
	is_tracking_time = false
	
	SignalBus.record_death(level)
	_reset_level_fruits()
	
	await get_tree().create_timer(1.5).timeout
	await _load_level(level, false)

# Transition handlers

func _fade(to_progress: float) -> void:
	if not fade.material or not fade.material is ShaderMaterial:
		return

	var tween := create_tween()
	var mat = fade.material as ShaderMaterial
	
	tween.tween_property(mat, "shader_parameter/progress", to_progress, 0.75).set_trans(Tween.TRANS_SINE)
	await tween.finished
