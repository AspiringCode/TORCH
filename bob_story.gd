extends Node2D

const NPCS = {"knight": "res://Scenes/knight.tscn", "gnome": "res://Scenes/gnome.tscn",
	"thief": "res://Scenes/theif.tscn", "centaur": "res://Scenes/centaur.tscn", "princess": "res://Scenes/pwincess.tscn"}
const TALK = "res://dialogue/wood/%s.dialogue"
const PRICES = {"STUN": 3, "ARROWS": 2, "FREEZE": 5}
const NEAR := 30.0

var algo: Node
var player: Node2D
var people := {}
var talking := false
var said := ""
var chapter := 0

func setup(dead_ends: Array, exit) -> void:
	chapter = min(global.story, 4)
	var ends := dead_ends.duplicate()
	ends.sort_custom(func(a, b): return a.distance_to(player.global_position) < b.distance_to(player.global_position))
	if exit != null:
		ends = ends.filter(func(p): return p.distance_to(exit) > 60.0)
	var spots := {}
	if not ends.is_empty():
		spots["knight"] = ends.pop_front()
	ends.shuffle()
	for who in ["gnome", "thief", "centaur"]:
		if not ends.is_empty():
			spots[who] = ends.pop_front()
	if exit != null:
		spots["princess"] = exit + Vector2(-26, 10)
	for who in spots:
		var npc = load(NPCS[who]).instantiate()
		npc.collision_layer = 0
		npc.collision_mask = 0
		npc.position = spots[who] + Vector2(0, -6)
		npc.z_index = 4
		add_child(npc)
		people[who] = npc

func _process(_delta: float) -> void:
	if talking or not is_instance_valid(player):
		return
	for who in people:
		if people[who].global_position.distance_to(player.global_position) < NEAR:
			algo.tutor.tip("npc")
			global.hint = "W   TALK"
			global.hint_until = Time.get_ticks_msec() / 1000.0 + 0.2
			if Input.is_action_just_pressed("interact"):
				talk(who)
			return

func talk(file: String, title := "start", states := []) -> void:
	if global.testing:
		return
	var res = load(TALK % file)
	if res == null:
		return
	talking = true
	get_tree().paused = true
	DialogueManager.process_mode = Node.PROCESS_MODE_ALWAYS
	var balloon = DialogueManager.show_example_dialogue_balloon(res, title, [self] + states)
	balloon.process_mode = Node.PROCESS_MODE_ALWAYS
	DialogueManager.dialogue_ended.connect(_ended, CONNECT_ONE_SHOT)

func _ended(_res) -> void:
	talking = false
	get_tree().paused = false

func _input(event: InputEvent) -> void:
	if talking and event is InputEventScreenTouch:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = event.pressed
		click.position = event.position
		click.global_position = event.position
		Input.parse_input_event(click)


func coins() -> int:
	return global.player_coins

func buy(kind: String) -> void:
	if global.player_coins < PRICES[kind]:
		said = "not enough"
		return
	global.player_coins -= PRICES[kind]
	global.save_progress()
	algo.field.held[kind] += algo.field.QUIVER if kind == "ARROWS" else 1
	said = "bought " + kind
	algo.field.say("BOUGHT " + kind)

func snuff_all() -> void:
	for p in global.intersection_list:
		if p.lit:
			p.snuff()
	algo.trust = 0.0
	algo.lastNodeVisited = null
	if is_instance_valid(algo.enemy):
		algo.enemy.give_up()
		algo.enemy.path = []
	said = "snuffed"
	algo.field.say("EVERY PILLAR IS DARK   HE HAS LOST YOU", 4.0)

func pay(n: int) -> bool:
	if global.player_coins < n:
		return false
	global.player_coins -= n
	global.save_progress()
	return true

func point_the_way() -> void:
	if algo.field.exit == null or not pay(2):
		said = "no"
		return
	said = "pointed"
	algo.field.say("THE WAY OUT LIES  " + algo.hud.bearing(algo.field.exit - player.global_position) + "  OF HERE", 6.0)

func lit() -> int:
	return global.intersection_list.filter(func(p): return p.lit).size()

func shrines_standing() -> int:
	return algo.zones.shrines.filter(func(s): return not s.broken).size()
