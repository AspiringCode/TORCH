extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	var current_db := AudioServer.get_bus_volume_db(bus_idx)
	$Control/menu/sound.value = db_to_linear(current_db)
	var current_scene = get_tree().current_scene
	$Control/items.visible = current_scene.has_node("SnailMazeAlgorithm")
	if get_tree().current_scene.scene_file_path.ends_with("town.tscn") and global.campfire_visits == 0:
		$Control/sprintControl/Sprint.visible = true
		$Control/quit/Quit.visible = true
		$Control/interactControl/Interact.visible = true
		$Control/menu_toggle_on/Menu.visible = true
		$Control/menu/RelocateTut.visible = true
	else:
		$Control/menu/RelocateTut.visible = false
		$Control/sprintControl/Sprint.visible = false
		$Control/quit/Quit.visible = false
		$Control/interactControl/Interact.visible = false
		$Control/menu_toggle_on/Menu.visible = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

signal attack_button_pressed
signal sprint_button_pressed
signal sprint_button_released
signal relocate_button_pressed
signal interact_button_pressed
func _on_attack_pressed() -> void:
	emit_signal("attack_button_pressed")


func _on_sprint_pressed() -> void:
	emit_signal("sprint_button_pressed")


func _on_quit_pressed() -> void:
	Input.action_press("quit")


const INTERACT_GAP := 400

func _on_interact_pressed() -> void:
	var now := Time.get_ticks_msec()
	if now - global.interact_at < INTERACT_GAP:
		return
	global.interact_at = now
	Input.action_press("interact")
	emit_signal("interact_button_pressed")

func _on_interact_released() -> void:
	Input.action_release("interact")


func _on_sprint_released() -> void:
	emit_signal("sprint_button_released")


func _on_menu_toggle_on_pressed() -> void:
	$Control/menu.visible = true

func _on_menu_toggle_off_pressed() -> void:
	$Control/menu.visible = false


func _on_sound_value_changed(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index("Master")
	var db = linear_to_db(value)
	AudioServer.set_bus_volume_db(bus_idx, db)


func _on_relocate_pressed() -> void:
	emit_signal("relocate_button_pressed")
