extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var line := Label.new()
	line.text = global.last_run
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.position = Vector2(260, 880)
	line.size = Vector2(1400, 160)
	line.add_theme_font_size_override("font_size", 40)
	add_child(line)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_play_again_pressed() -> void:
	get_tree().change_scene_to_file("res://campfire.tscn")
