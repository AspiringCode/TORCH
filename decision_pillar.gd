extends Area2D


signal intersectionVisited
signal whichIntersection(node)

func _ready() -> void:
	pass

func _on_body_entered(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		$PointLight2D.visible = true
		$Fire.visible = true
		
	


func _on_body_exited(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		emit_signal("intersectionVisited")
		emit_signal("whichIntersection", self)
