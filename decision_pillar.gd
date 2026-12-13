extends Area2D
## A torch pillar where if you choose to turn it on the second you leave its radius it radios in 
## your location to Bob. 

signal intersectionVisited
signal whichIntersection(node)
signal lit_up(pillar)

@export var prompt := "INTERACT TO LIGHT IT, IT HEALS YOU AND TELLS BOB WHERE YOU ARE"
var lit := false
var inside := false

func _ready() -> void:
	pass

func _process(_delta: float) -> void:
	if inside and not lit:
		global.hint = prompt
		global.hint_until = Time.get_ticks_msec() / 1000.0 + 0.2
		get_tree().call_group("tutor", "tip", "pillar")
		if Input.is_action_just_pressed("interact"):
			light()
			lit_up.emit(self)

func light() -> void:
	lit = true
	$PointLight2D.visible = true
	$Fire.visible = true

## If Bob puts it out the light
func snuff() -> void:
	lit = false
	$PointLight2D.visible = false
	$Fire.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		inside = true

func _on_body_exited(body: Node2D) -> void:
	if body.name.to_lower() == "player":
		inside = false
		if lit:
			emit_signal("intersectionVisited")
			emit_signal("whichIntersection", self)
