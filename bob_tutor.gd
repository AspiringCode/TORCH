extends CanvasLayer
# Displays contextual tutorial tips on first-time events.

@export var tips: Array[Tip] = []
var queue := []
var enabled := true
var shown := []
@onready var box: PanelContainer = $Box
@onready var title: Label = $Box/Column/Title
@onready var body: Label = $Box/Column/Body

func _ready() -> void:
	box.visible = false

func find(key: String) -> Tip:
	for t in tips:
		if t.key == key:
			return t
	return null

# Show the tutorial card for key if it has not been shown yet
func tip(key: String) -> void:
	if find(key) == null:
		push_warning("no tip called " + key + " in bob_tutor.tscn")
		return
	if not enabled or global.tips_seen.has(key) or key in queue or key in shown:
		return
	shown.append(key)
	if global.testing:
		return
	global.tips_seen[key] = true
	global.save_progress()
	queue.append(key)
	if not box.visible:
		_next()

func _next() -> void:
	if queue.is_empty():
		box.visible = false
		get_tree().paused = false
		return
	var key: String = queue.pop_front()
	title.text = find(key).title
	body.text = find(key).body
	box.visible = true
	box.reset_size()
	box.position = (get_viewport().get_visible_rect().size - box.size) / 2.0
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not box.visible:
		return
	var go: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER])
	if go:
		get_viewport().set_input_as_handled()
		_next()
