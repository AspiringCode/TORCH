extends Area2D

const EXIT_NEEDS = 5
const MEET = 160.0
@export var led_hint := "HE STOPS WHERE YOUR LIGHT ENDS   W TO HAND HIM THE TORCH"
@export var locked_hint := "%d MORE PILLARS AND THE GATE OPENS"
var entered = false
@onready var label = $Label

func _on_body_entered(body):
	if body.has_method("player"):
		entered = true
		label.visible = true
		get_tree().call_group("tutor", "tip", "exit")

func _on_body_exited(body):
	entered = false
	label.visible = false

func lit() -> int:
	return get_tree().get_nodes_in_group("Intersections").filter(func(p): return p.get("lit") == true).size()

func missing() -> int:
	return min(EXIT_NEEDS, get_tree().get_nodes_in_group("Intersections").size()) - lit()

func choice() -> String:
	var bob = get_tree().get_first_node_in_group("bob")
	var alive: bool = bob != null and is_instance_valid(bob) and bob.is_alive
	if alive and bob.shrines_total > 0 and bob.shrines_left == bob.shrines_total and bob.global_position.distance_to($CollisionShape2D.global_position) < MEET:
		return "led"
	if not alive:
		return "slain"
	return "escaped" if missing() <= 0 else "locked"

func _process(_delta):
	if not entered:
		return
	label.visible = true
	var how := choice()
	var now := Time.get_ticks_msec() / 1000.0
	if how == "led":
		var bob = get_tree().get_first_node_in_group("bob")
		bob.give_up()
		bob.frozen_until = max(bob.frozen_until, now + 0.3)
		global.hint = led_hint
		global.hint_until = now + 0.3
	if Input.is_action_just_pressed("interact"):
		if how == "locked":
			global.hint = locked_hint % missing()
			global.hint_until = now + 3.0
			return
		global.ending = how
		global.bank(lit(), true)
		get_tree().call_group("ghost", "save_run")
		get_tree().change_scene_to_file("res://win_game!!.tscn")
