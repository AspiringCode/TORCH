extends Node2D

const TALK = "res://dialogue/town/tuller.dialogue"
const NEAR := 30.0
const FULL := 5
const DUSK := Color(0.3, 0.28, 0.4)
const DAY := Color(1.0, 0.95, 0.85)
const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const Card = preload("res://sign_card.gd")
const NOTICE = "TORCHBEARER WANTED\n\nWick has sat in the dark for nine years. Our torch went into the wood with a boy who never came out, and the dusk has followed it everywhere since. It has reached the Fen now.\n\nIf you can carry a light, come up the lane to the square and ask for me. I can't pay you much. I can tell you everything I know.\n\nNan Tuller"
const PLAQUE = "Here burned the torch of Wick, lit before anyone can remember, until Bob Pell carried it into the wood to bring his sister home.\n\nLights brought home: %d of %d."

@onready var player: Node2D = $player
@onready var square: Node2D = $Square
@onready var tuller: Node2D = $Tuller
@onready var mara: Node2D = $Mara
@onready var wood: Node2D = $ToTheWood
@onready var notice: Node2D = $Notice
@onready var houses: Array = $Houses.get_children()
@onready var house_offsets: Array = houses.map(func(h): return h.offset)

var hint: Label
var talking := false
var said := ""
var said_until := 0.0
var clock := 0.0

func lights() -> int:
	return FULL if global.freed else mini(global.story, FULL)

func freed() -> bool:
	return global.freed

func arrived() -> bool:
	return global.campfire_visits == 0

func _ready() -> void:
	var level := lights()
	square.get_node("Fire").visible = level > 0
	square.get_node("Fire").scale = Vector2.ONE * (1.2 + 0.1 * level)
	square.get_node("PointLight2D").enabled = level > 0
	square.get_node("PointLight2D").energy = 0.5 + 0.1 * level
	square.get_node("PointLight2D").texture_scale = 2.0 + 0.5 * level
	$Dusk.color = DUSK.lerp(DAY, level / float(FULL))
	for i in houses.size():
		if i <= level:
			houses[i].texture = load(houses[i].texture.resource_path.replace("_0.png", "_1.png"))
	mara.visible = freed()
	var layer := CanvasLayer.new()
	hint = Label.new()
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -170
	hint.offset_left = -700
	hint.offset_right = 700
	layer.add_child(hint)
	add_child(layer)
	if arrived():
		player.global_position = $Arrival.global_position
		say("ARROW KEYS OR THE STICK TO WALK   W TO READ AND TALK")
	elif global.story > global.square_seen:
		say("YOU BROUGHT YOUR LIGHT HOME   THE SQUARE BURNS BRIGHTER")
		global.square_seen = global.story
		global.save_progress()
	else:
		say("WICK")
	if not arrived():
		player.global_position = wood.global_position + Vector2(0, 40)

func say(text: String) -> void:
	said = text
	said_until = clock + 4.0

func _process(delta: float) -> void:
	clock += delta
	for i in houses.size():
		houses[i].frame = int(clock * 8.0) % 8 if i <= lights() else 0
		houses[i].offset = house_offsets[i] + Vector2(4 * houses[i].frame_coords.x, 16 * houses[i].frame_coords.y)
	hint.text = said if clock < said_until else ""
	if talking:
		return
	var here := player.global_position
	if here.distance_to(tuller.global_position) < NEAR:
		_prompt("W   TALK", talk.bind("start"))
	elif mara.visible and here.distance_to(mara.global_position) < NEAR:
		_prompt("W   TALK", talk.bind("mara"))
	elif here.distance_to(notice.global_position) < NEAR:
		_prompt("W   READ THE NOTICE", Card.open.bind(self, NOTICE))
	elif here.distance_to(square.global_position) < NEAR + 10.0:
		_prompt("W   READ THE PLAQUE", Card.open.bind(self, PLAQUE % [lights(), FULL]))
	elif here.distance_to(wood.global_position) < NEAR + 10.0:
		_prompt("W   INTO THE WOOD", func(): get_tree().change_scene_to_file("res://campfire.tscn"))

func _prompt(text: String, act: Callable) -> void:
	if clock >= said_until:
		hint.text = text
	if act.is_valid() and Input.is_action_just_pressed("interact"):
		act.call()

func talk(title: String) -> void:
	if global.testing:
		return
	talking = true
	get_tree().paused = true
	DialogueManager.process_mode = Node.PROCESS_MODE_ALWAYS
	var balloon = DialogueManager.show_example_dialogue_balloon(load(TALK), title, [self])
	balloon.process_mode = Node.PROCESS_MODE_ALWAYS
	Card.dress(balloon)
	DialogueManager.dialogue_ended.connect(func(_r): talking = false; get_tree().paused = false, CONNECT_ONE_SHOT)

func _input(event: InputEvent) -> void:
	if talking and event is InputEventScreenTouch:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = event.pressed
		click.position = event.position
		click.global_position = event.position
		Input.parse_input_event(click)
