extends CanvasLayer
# Called when the node enters the scene tree for the first time.

func _ready():
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass


func _on_start_pressed():
	get_tree().change_scene_to_file("res://intro.tscn" if global.campfire_visits == 0 else "res://Scenes/town.tscn")


func _on_quit_pressed():
	get_tree().quit()
	
	
