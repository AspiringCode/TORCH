extends CanvasLayer


# Called when the node enters the scene tree for the first time.
const TITLES = {"escaped": "YOU GOT OUT", "slain": "BOB IS GONE", "led": "YOU BROUGHT HIM HOME", "caught": "YOU CAUGHT THEM"}

func _ready() -> void:
	var art := "res://Art/generated/end_%s.png" % (global.ending if global.ending in TITLES else "escaped")
	if ResourceLoader.exists(art):
		$TextureRect.texture = load(art)
		$TextureRect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		$TextureRect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		for old in ["Label2", "Label3", "TextureRect"]:
			$TextureRect.get_node(old).visible = false
		var title := Label.new()
		title.text = TITLES.get(global.ending, "YOU GOT OUT")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(260, 760)
		title.size = Vector2(1400, 110)
		title.add_theme_font_override("font", preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF"))
		title.add_theme_font_size_override("font_size", 96)
		title.add_theme_color_override("font_color", Color.GOLD)
		add_child(title)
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
