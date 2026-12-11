extends Control
# Six-page illustrated story intro with typewriter text and panel drift.

const PANEL = "res://Art/story/panel_%d.png"
const NEXT = "res://Scenes/town.tscn"
@export_multiline var pages: Array[String] = []
@export var type_speed := 42.0
@export var drift := 16.0

var page := -1
var typing: Tween
var leaving := false
@onready var picture: TextureRect = $Picture
@onready var words: Label = $Words
@onready var more: Label = $More
@onready var skip: Label = $Skip
@onready var curtain: ColorRect = $Curtain

func _ready() -> void:
	turn()

# Display the current story panel and start its text/camera animation
func turn() -> void:
	page += 1
	if page >= pages.size():
		leave()
		return
	more.visible = false
	var t := create_tween()
	if page > 0:
		t.tween_property(curtain, "color:a", 1.0, 0.6)
	t.tween_callback(func():
		picture.texture = load(PANEL % (page + 1))
		words.text = pages[page]
		words.visible_characters = 0
		_drift())
	t.tween_property(curtain, "color:a", 0.0, 0.9)
	t.tween_callback(_type)

func _drift() -> void:
	picture.pivot_offset = size / 2.0
	picture.scale = Vector2.ONE * 1.04
	picture.position = Vector2(-18 if page % 2 == 0 else 18, 0)
	var d := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	d.tween_property(picture, "scale", Vector2.ONE * 1.12, drift)
	d.tween_property(picture, "position", Vector2(18 if page % 2 == 0 else -18, -12), drift)

func _type() -> void:
	var n: int = pages[page].length()
	typing = create_tween()
	typing.tween_property(words, "visible_characters", n, n / type_speed)
	typing.tween_callback(func(): more.visible = true)

func done_typing() -> bool:
	return words.visible_characters == -1 or words.visible_characters >= words.text.length()

func advance() -> void:
	if leaving or curtain.color.a > 0.05:
		return
	if not done_typing():
		typing.kill()
		words.visible_characters = -1
		more.visible = true
	else:
		turn()

func leave() -> void:
	if leaving:
		return
	leaving = true
	var t := create_tween()
	t.tween_property(curtain, "color:a", 1.0, 0.8)
	t.tween_callback(func(): get_tree().change_scene_to_file(NEXT))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		return
	var tap: bool = event is InputEventScreenTouch and event.pressed
	var key: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if tap and skip.get_global_rect().grow(20).has_point(event.position):
		leave()
	elif tap or key:
		advance()
	else:
		return
	get_viewport().set_input_as_handled()
