extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready():
	if global.transport % 2 != 0:
		$play_again/Label2.text = "Restart"
	if ResourceLoader.exists("res://Art/generated/end_caught.png"):
		$background.texture = load("res://Art/generated/end_caught.png")
		$background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(preload("res://bob_caught.gd").new())

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

# Switching to the start screen or ame screen
func _on_play_again_pressed():
	if global.transport % 2 != 0:
		global.grass_position = Vector2(8,82)
	get_tree().change_scene_to_file("res://Scenes/town.tscn")
	

func _on_quit_pressed():
	global.grass_position = Vector2(8,82)
	get_tree().change_scene_to_file("res://Scenes/start.tscn")
