extends CanvasLayer

@export var titles := {}

func _ready() -> void:
	var ending: String = global.ending if global.ending in titles else "escaped"
	var art := "res://Art/generated/end_%s.png" % ending
	if ResourceLoader.exists(art):
		$TextureRect.texture = load(art)
	$Title.text = titles.get(ending, "")
	$Line.text = global.last_run

func _on_play_again_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/town.tscn")
