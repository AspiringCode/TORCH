extends Node2D

var bob: Node2D
var guess: Array = []

func _ready() -> void:
	visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(bob):
		return
	if not bob.path.is_empty():
		draw_polyline(PackedVector2Array([bob.global_position] + bob.path), Color.RED, 3.0)
	if guess.size() > 1:
		draw_polyline(PackedVector2Array(guess), Color.CYAN, 3.0)
	for p in guess:
		draw_circle(p, 6.0, Color.CYAN)
