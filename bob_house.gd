extends Node2D
# Interior of Bob's old house in Wick.

const Comic = preload("res://comic.gd")
const NEAR := 22.0
const BOOK_NEAR := 34.0
@export var door_prompt := ""
@export var comic_prompt := ""
@export var outside_prompt := ""
@export var room_light := Color(0.9, 0.82, 0.72)

@onready var town: Node = get_parent()
@onready var door: Marker2D = $Door
@onready var way_out: Marker2D = $Room/Door
@onready var book: Node2D = $Room/Comic
var inside := false
var dusk := Color.WHITE
var limits := []

func _process(_delta: float) -> void:
	if town.talking or Comic.reading:
		return
	var here: Vector2 = town.player.global_position
	if not inside:
		if here.distance_to(door.global_position) < NEAR:
			town._prompt(door_prompt, enter)
	elif here.distance_to(book.global_position) < BOOK_NEAR:
		town._prompt(comic_prompt, Comic.open.bind(self))
	elif here.distance_to(way_out.global_position) < NEAR or here.y > way_out.global_position.y + 24:
		town._prompt(outside_prompt, leave)

func enter() -> void:
	inside = true
	_move(way_out.global_position + Vector2(0, -12))
	dusk = town.get_node("Dusk").color
	town.get_node("Dusk").color = room_light

func leave() -> void:
	inside = false
	_move(door.global_position + Vector2(0, 12))
	town.get_node("Dusk").color = dusk

func _move(to: Vector2) -> void:
	town.player.global_position = to
	var cam := town.player.get_node_or_null("Camera2D") as Camera2D
	if not cam:
		return
	if inside:
		limits = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		cam.limit_left = -10000000
		cam.limit_top = -10000000
		cam.limit_right = 10000000
		cam.limit_bottom = 10000000
	elif not limits.is_empty():
		cam.limit_left = limits[0]
		cam.limit_top = limits[1]
		cam.limit_right = limits[2]
		cam.limit_bottom = limits[3]
	cam.reset_smoothing()
