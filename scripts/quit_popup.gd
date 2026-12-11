extends CanvasLayer

@onready var confirm_btn: TextureButton = %ConfirmBtn
@onready var close_btn: TextureButton = %CloseBtn

func _ready() -> void:
	visible = false

func _input(event: InputEvent) -> void:
	if not visible:
		return
	
	# Close only this popup when pressing ESC (ui_cancel)
	if event.is_action_pressed("ui_cancel"):
		close_popup()
		get_viewport().set_input_as_handled()

func open_popup() -> void:
	visible = true

func close_popup() -> void:
	visible = false

func _on_confirm_btn_pressed() -> void:
	get_tree().quit()

func _on_close_btn_pressed() -> void:
	close_popup()
