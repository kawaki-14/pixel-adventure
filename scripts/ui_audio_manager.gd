extends Node

var ui_player: AudioStreamPlayer
var click_sound: AudioStream = preload("res://assets/Sounds/mouseClick.wav")

func _ready() -> void:
	# Keep running even when game tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	ui_player = AudioStreamPlayer.new()
	ui_player.stream = click_sound
	ui_player.bus = "Master"
	add_child(ui_player)
	
	# Listen for any new node added to scene tree globally.
	get_tree().node_added.connect(_on_node_added)
	
	_register_existing_nodes(get_tree().root)

# Recursive function to find and bind UI elements in existing tree.
func _register_existing_nodes(node: Node) -> void:
	_register_ui_element(node)
	for child in node.get_children():
		_register_existing_nodes(child)

# Register BaseButtons, TabContainers, and TabBars for sound playback.
func _register_ui_element(node: Node) -> void:
	# Handle all button types inheriting from BaseButton (Button, TextureButton, CheckBox, etc.).
	if node is BaseButton:
		if not node.pressed.is_connected(play_click):
			node.pressed.connect(play_click)
			
	# Handle tab changes inside TabContainer.
	elif node is TabContainer:
		if not node.tab_changed.is_connected(_on_tab_changed):
			node.tab_changed.connect(_on_tab_changed)
			
	# Handle standalone TabBar if present.
	elif node is TabBar:
		if not node.tab_clicked.is_connected(_on_tab_clicked):
			node.tab_clicked.connect(_on_tab_clicked)

func _on_node_added(node: Node) -> void:
	_register_ui_element(node)

func _on_tab_changed(_tab_idx: int) -> void:
	play_click()

func _on_tab_clicked(_tab_idx: int) -> void:
	play_click()

func play_click() -> void:
	if ui_player and ui_player.stream:
		ui_player.play()
