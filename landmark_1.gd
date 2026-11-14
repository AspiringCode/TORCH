extends Area2D


# Called when the node enters the scene tree for the first time.
signal visited
signal landmarkNumber(node)

func _ready() -> void:
	pass

func _on_body_entered(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		$PointLight2D.visible = true
		

func _on_body_exited(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		emit_signal("visited")
		emit_signal("landmarkNumber", self)
