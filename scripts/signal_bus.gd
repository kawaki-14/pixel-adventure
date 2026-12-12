extends Node

@warning_ignore("unused_signal")
signal camera_shake_requested(amount: float)
@warning_ignore("unused_signal")
signal skin_changed
signal fruits_updated

var selected_level: int = 1

var unlocked_skins: Dictionary = {
	"virtual_guy": true,
	"pink_man": false,
	"mask_dude": false,
	"ninja_frog": false
}

var equipped_skin: String = "virtual_guy"

var total_fruits: Dictionary = {
	FruitGroup.GROUP_1_RED: 0,
	FruitGroup.GROUP_2_YELLOW: 0,
	FruitGroup.GROUP_3_GREEN: 0
}

enum FruitGroup {
	GROUP_1_RED,    # Apples, Cherries, Strawberries
	GROUP_2_YELLOW, # Bananas, Oranges, Pineapples
	GROUP_3_GREEN   # Kiwis, Melons
}

var play_time: float = 0.0
var best_level_times: Dictionary = {}
var level_deaths: Dictionary = {}

func _process(delta: float) -> void:
	play_time += delta

func add_fruits(collected_batch: Dictionary) -> void:
	for group in collected_batch:
		total_fruits[group] += collected_batch[group]
	fruits_updated.emit()

func spend_fruits(group: FruitGroup, amount: int) -> bool:
	if total_fruits[group] >= amount:
		total_fruits[group] -= amount
		fruits_updated.emit()
		return true
	return false

func record_level_clear(level_num: int, clear_time: float) -> void:
	var rounded_time: float = snappedf(clear_time, 0.01)
	if not best_level_times.has(level_num) or rounded_time < best_level_times[level_num]:
		best_level_times[level_num] = rounded_time

func record_death(level_num: int) -> void:
	level_deaths[level_num] = level_deaths.get(level_num, 0) + 1

func save_game(slot: int) -> bool:
	var save_path: String = "user://save_slot_%d.dat" % slot
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		push_error("Failed to open file for saving: " + save_path)
		return false
	
	var save_data: Dictionary = {
		"total_fruits": total_fruits.duplicate(),
		"unlocked_skins": unlocked_skins.duplicate(),
		"equipped_skin": equipped_skin,
		"best_level_times": best_level_times.duplicate(),
		"level_deaths": level_deaths.duplicate(),
		"play_time": play_time,
		"selected_level": selected_level
	}
	
	file.store_var(save_data)
	return true

func load_game(slot: int) -> bool:
	var save_path: String = "user://save_slot_%d.dat" % slot
	if not FileAccess.file_exists(save_path):
		push_warning("Save file does not exist: " + save_path)
		return false
	
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return false
	
	var data = file.get_var()
	if not data is Dictionary:
		return false
	
	if data.has("total_fruits"):
		total_fruits.merge(data["total_fruits"], true)
	if data.has("unlocked_skins"):
		unlocked_skins.merge(data["unlocked_skins"], true)
	
	equipped_skin = data.get("equipped_skin", "virtual_guy")
	best_level_times = data.get("best_level_times", {}).duplicate()
	level_deaths = data.get("level_deaths", {}).duplicate()
	play_time = data.get("play_time", 0.0)
	selected_level = data.get("selected_level", 1)
	
	fruits_updated.emit()
	skin_changed.emit()
	return true

func get_slot_info(slot: int) -> Dictionary:
	var save_path: String = "user://save_slot_%d.dat" % slot
	if not FileAccess.file_exists(save_path):
		return { "exists": false }
	
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return { "exists": false }
	
	var data = file.get_var()
	if not data is Dictionary:
		return { "exists": false }
	
	return {
		"exists": true,
		"play_time": data.get("play_time", 0.0),
		"total_fruits": data.get("total_fruits", {}),
		"equipped_skin": data.get("equipped_skin", "virtual_guy"),
		"best_level_times": data.get("best_level_times", {}),
		"level_deaths": data.get("level_deaths", {})
	}

func delete_save(slot: int) -> bool:
	var save_path: String = "user://save_slot_%d.dat" % slot
	if not FileAccess.file_exists(save_path):
		return false
	
	var err: Error = DirAccess.remove_absolute(save_path)
	return err == OK

func format_time(seconds: float, include_ms: bool = false) -> String:
	var total_secs: int = int(seconds)
	var hours: int = total_secs / 3600
	var mins: int = (total_secs % 3600) / 60
	var secs: int = total_secs % 60
	
	if include_ms:
		var centisecs: int = int((seconds - total_secs) * 100)
		return "%02d:%02d.%02d" % [mins, secs, centisecs]
	elif hours > 0:
		return "%02d:%02d:%02d" % [hours, mins, secs]
	else:
		return "%02d:%02d" % [mins, secs]

func _unhandled_input(event: InputEvent) -> void:
	# Press F12 anytime in-game to inspect all 3 save files in the Output console
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		debug_inspect_saves()
	
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		_toggle_fullscreen()

func debug_inspect_saves() -> void:
	# Loop through slots 1 to 3, read binary data, and print as readable JSON
	for slot in range(1, 4):
		var save_path: String = "user://save_slot_%d.dat" % slot
		if not FileAccess.file_exists(save_path):
			print("=== SAVE SLOT %d: EMPTY ===" % slot)
			continue
		
		var file := FileAccess.open(save_path, FileAccess.READ)
		if file:
			var raw_data = file.get_var()
			# Format the Dictionary with tab indentation for clear inspection
			print("=== SAVE SLOT %d ===\n%s" % [slot, JSON.stringify(raw_data, "\t")])

func _toggle_fullscreen() -> void:
	var current_mode := DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
