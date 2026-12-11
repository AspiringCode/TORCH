extends Node2D
# Cutscene transition when Bob catches the player and swaps their form.

signal finished
@export var looks: Array[Texture2D] = []
@export var ice := Color(0.55, 0.85, 1.4)
@export var freeze_time := 0.7
@export var turn_time := 0.5
@export var hold_time := 0.8

func _ready() -> void:
	var you: CanvasItem = get_parent().get_node("AnimatedSprite2D")
	you.pause()
	var look: Sprite2D = $Look
	look.texture = looks.pick_random()
	look.scale.x = 0.0
	var t := create_tween()
	t.tween_property(you, "modulate", ice, freeze_time)
	t.tween_property(you, "scale:x", 0.0, turn_time / 2).set_trans(Tween.TRANS_SINE)
	t.tween_property(look, "scale:x", 1.0, turn_time / 2).set_trans(Tween.TRANS_SINE)
	t.tween_interval(hold_time)
	t.finished.connect(func(): finished.emit())
