extends CanvasLayer

@export var red_fruit_icon: Texture2D
@export var yellow_fruit_icon: Texture2D
@export var green_fruit_icon: Texture2D

@onready var skin_buttons: Dictionary = {
	"virtual_guy": %VG_SelectBtn,
	"pink_man": %PM_SelectBtn,
	"mask_dude": %MD_SelectBtn,
	"ninja_frog": %NF_SelectBtn
}

@onready var close_btn: TextureButton = %CloseBtn

var skin_prices: Dictionary = {
	"virtual_guy": { "group": SignalBus.FruitGroup.GROUP_1_RED, "cost": 0 },
	"pink_man": { "group": SignalBus.FruitGroup.GROUP_1_RED, "cost": 20 },
	"mask_dude": { "group": SignalBus.FruitGroup.GROUP_2_YELLOW, "cost": 25 },
	"ninja_frog": { "group": SignalBus.FruitGroup.GROUP_3_GREEN, "cost": 25 }
}

func _ready() -> void:
	close_btn.focus_mode = Control.FOCUS_NONE
	for btn in skin_buttons.values():
		btn.focus_mode = Control.FOCUS_NONE
	
	# Sync initial button visuals, disabled states, and prices
	_update_buttons_state()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()

func open_shop() -> void:
	_update_buttons_state()
	visible = true

func close_shop() -> void:
	visible = false

func _select_skin(skin_id: String) -> void:
	if SignalBus.unlocked_skins[skin_id]:
		SignalBus.equipped_skin = skin_id
		SignalBus.skin_changed.emit()
		_update_buttons_state()
		return
	
	var req_group: SignalBus.FruitGroup = skin_prices[skin_id]["group"]
	var cost: int = skin_prices[skin_id]["cost"]
	
	if SignalBus.spend_fruits(req_group, cost):
		SignalBus.unlocked_skins[skin_id] = true
		SignalBus.equipped_skin = skin_id
		SignalBus.skin_changed.emit()
	else:
		skin_buttons[SignalBus.equipped_skin].set_pressed_no_signal(true)
	
	_update_buttons_state()

func _update_buttons_state() -> void:
	# Update disabled, pressed, icon visibility, price text, and font color for skin buttons
	for skin_id in skin_buttons:
		var btn: TextureButton = skin_buttons[skin_id]
		var is_unlocked: bool = SignalBus.unlocked_skins[skin_id]
		var is_equipped: bool = (skin_id == SignalBus.equipped_skin)
		
		var req_group: SignalBus.FruitGroup = skin_prices[skin_id]["group"]
		var cost: int = skin_prices[skin_id]["cost"]
		var can_afford: bool = SignalBus.total_fruits[req_group] >= cost
		
		btn.disabled = (not is_unlocked) and (not can_afford)
		btn.set_pressed_no_signal(is_equipped)
		
		var fruit_icon: TextureRect = btn.get_node_or_null("ContentBox/FruitIcon")
		var label: Label = btn.get_node_or_null("ContentBox/State_Select")
		
		if label:
			if is_equipped:
				if fruit_icon:
					fruit_icon.visible = false
				label.text = "SELECTED"
				label.add_theme_color_override("font_color", Color.WHITE)
			elif is_unlocked:
				if fruit_icon:
					fruit_icon.visible = false
				label.text = "SELECT"
				label.add_theme_color_override("font_color", Color.BLACK)
			else:
				if fruit_icon:
					fruit_icon.texture = _get_group_icon(req_group)
					fruit_icon.visible = true
				label.text = str(cost)
				var text_color: Color = Color.WHITE if btn.disabled else Color.BLACK
				label.add_theme_color_override("font_color", text_color)

func _get_group_icon(group: SignalBus.FruitGroup) -> Texture2D:
	match group:
		SignalBus.FruitGroup.GROUP_1_RED:
			return red_fruit_icon
		SignalBus.FruitGroup.GROUP_2_YELLOW:
			return yellow_fruit_icon
		SignalBus.FruitGroup.GROUP_3_GREEN:
			return green_fruit_icon
	return null

func _on_close_btn_pressed() -> void:
	close_shop()

func _on_vg_select_btn_pressed() -> void:
	_select_skin("virtual_guy")

func _on_pm_select_btn_pressed() -> void:
	_select_skin("pink_man")

func _on_md_select_btn_pressed() -> void:
	_select_skin("mask_dude")

func _on_nf_select_btn_pressed() -> void:
	_select_skin("ninja_frog")
