extends Node2D
# Handles entering ruined house interiors and reading lore pages.

const ROOM = "res://Scenes/npc1.tscn"
const AWAY = Vector2(0, -4000)
const DOOR = Vector2(1205, 423)
const TABLE = Vector2(1122, 370)
const PAPER = preload("res://Art/generated/parchment.png")
const NEAR = 22.0

var story
var page := -1
var back := Vector2.ZERO
var limits := []
var dark: Color
var came_in := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var room = load(ROOM).instantiate()
	for c in room.get_children():
		if c.name != "TileMap":
			c.free()
	room.position = AWAY
	add_child(room)
	var paper := Sprite2D.new()
	paper.texture = PAPER
	paper.position = AWAY + TABLE
	add_child(paper)

# Transition the player inside the selected shack and display its page
func enter(at_page: int, door: Vector2) -> void:
	page = at_page
	back = door
	came_in = Engine.get_process_frames()
	get_tree().paused = true
	var player: Node2D = story.player
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	story.algo.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	var cam: Camera2D = player.get_node("Camera2D")
	limits = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
	cam.limit_left = -10000000
	cam.limit_top = -10000000
	player.global_position = AWAY + DOOR + Vector2(0, -8)
	cam.reset_smoothing()
	var night = story.algo.get_parent().get_node_or_null("Darkness")
	if night:
		dark = night.color
		night.color = Color(0.55, 0.47, 0.4)

func leave() -> void:
	var player: Node2D = story.player
	var cam: Camera2D = player.get_node("Camera2D")
	player.global_position = back + Vector2(0, 10)
	cam.limit_left = limits[0]
	cam.limit_top = limits[1]
	cam.reset_smoothing()
	var night = story.algo.get_parent().get_node_or_null("Darkness")
	if night:
		night.color = dark
	player.process_mode = Node.PROCESS_MODE_INHERIT
	story.algo.hud.process_mode = Node.PROCESS_MODE_INHERIT
	page = -1
	get_tree().paused = false

func _process(_delta: float) -> void:
	if page < 0 or story.talking or Engine.get_process_frames() == came_in:
		return
	var here: Vector2 = story.player.global_position
	if here.distance_to(AWAY + TABLE) < NEAR:
		story._hint(story.paper_prompt)
		if Input.is_action_just_pressed("interact"):
			story.read_house(page)
	elif here.distance_to(AWAY + DOOR) < NEAR or here.y > AWAY.y + DOOR.y + 24:
		story._hint(story.outside_prompt)
		if Input.is_action_just_pressed("interact"):
			leave()
