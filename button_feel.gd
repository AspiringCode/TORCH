extends Node
# Adds subtle hover/press feedback to UI buttons.

const HOVER := Color(1.25, 1.25, 1.25)
const DOWN := Color(1.5, 1.45, 1.3)

func _ready() -> void:
	get_tree().node_added.connect(_wire)

# Recursively attach press/hover signals to buttons under node
func _wire(node: Node) -> void:
	if node is BaseButton:
		node.mouse_entered.connect(func(): if not node.button_pressed: node.modulate = HOVER)
		node.mouse_exited.connect(func(): node.modulate = Color.WHITE)
		node.button_down.connect(func(): node.modulate = DOWN)
		node.button_up.connect(func(): node.modulate = HOVER if node.is_hovered() else Color.WHITE)
	elif node is TouchScreenButton:
		node.pressed.connect(func(): node.modulate = DOWN)
		node.released.connect(func(): node.modulate = Color.WHITE)

func flash(c: CanvasItem) -> void:
	c.modulate = DOWN
	c.create_tween().tween_property(c, "modulate", Color.WHITE, 0.25)
