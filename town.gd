extends Node2D
# Wick town hub: ferry arrival, NPC interactions, and smoke/lantern ambiance.

const TALK = "res://dialogue/town/tuller.dialogue"
const NEAR := 30.0
const FULL := 5
const DUSK := Color(0.3, 0.28, 0.4)
const DAY := Color(1.0, 0.95, 0.85)
const Card = preload("res://sign_card.gd")
@export_multiline var notice := ""
@export_multiline var plaque := ""
@export_group("Words")
@export var arrival_line := ""
@export var home_line := ""
@export var wick_line := ""
@export var talk_prompt := ""
@export var notice_prompt := ""
@export var plaque_prompt := ""
@export var wood_prompt := ""

@onready var player: Node2D = $player
@onready var square: Node2D = $Square
@onready var tuller: Node2D = $Tuller
@onready var mara: Node2D = $Mara
@onready var wood: Node2D = $ToTheWood
@onready var notice_board: Node2D = $Notice
@onready var houses: Array = $Houses.get_children()
@onready var house_offsets: Array = houses.map(func(h): return h.offset)

@onready var hint: Label = $Words/Hint
var talking := false
var said := ""
var said_until := 0.0
var clock := 0.0

func lights() -> int:
	return FULL if global.freed else mini(global.story, FULL)

func freed() -> bool:
	return global.freed

func slain() -> bool:
	return global.slain and not global.freed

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
	if arrived():
		player.global_position = $Arrival.global_position
		say(arrival_line)
	elif global.story > global.square_seen:
		say(home_line)
		global.square_seen = global.story
		global.save_progress()
	else:
		say(wick_line)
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
		_prompt(talk_prompt, talk.bind("start"))
	elif mara.visible and here.distance_to(mara.global_position) < NEAR:
		_prompt(talk_prompt, talk.bind("mara"))
	elif here.distance_to(notice_board.global_position) < NEAR:
		_prompt(notice_prompt, Card.open.bind(self, notice))
	elif here.distance_to(square.global_position) < NEAR + 10.0:
		_prompt(plaque_prompt, Card.open.bind(self, plaque % [lights(), FULL]))
	elif here.distance_to(wood.global_position) < NEAR + 10.0:
		_prompt(wood_prompt, func(): get_tree().change_scene_to_file("res://campfire.tscn"))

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
	DialogueManager.show_dialogue_balloon_scene("res://ui/balloon.tscn", load(TALK), title, [self])
	DialogueManager.dialogue_ended.connect(func(_r): talking = false; get_tree().paused = false, CONNECT_ONE_SHOT)

func _input(event: InputEvent) -> void:
	if talking and event is InputEventScreenTouch:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = event.pressed
		click.position = event.position
		click.global_position = event.position
		Input.parse_input_event(click)
