extends CanvasLayer
# Multi-page comic reader overlay inside Bob's old house.

const SCENE = "res://comic.tscn"
static var reading := false
static var closed_at := -10

@export var pages: Array[Texture2D] = []
@export_multiline var captions: Array[String] = []

var page := 0
var opened := 0
var opened_at := 0
var was_paused := false
@onready var board: PanelContainer = $Middle/Board
@onready var picture: TextureRect = $Middle/Board/Lines/Picture
@onready var caption: Label = $Middle/Board/Lines/Caption

static func open(from: Node) -> void:
	if reading or Engine.get_process_frames() <= closed_at + 1:
		return
	from.get_tree().root.add_child(load(SCENE).instantiate())

func _ready() -> void:
	reading = true
	was_paused = get_tree().paused
	get_tree().paused = true
	opened = Engine.get_process_frames()
	opened_at = Time.get_ticks_msec()
	show_page()

func show_page() -> void:
	picture.texture = pages[page]
	caption.text = captions[page] if page < captions.size() else ""

func _input(event: InputEvent) -> void:
	if Engine.get_process_frames() <= opened:
		return
	var key: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	var tap: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	tap = tap and Time.get_ticks_msec() - opened_at >= 400
	if key or tap:
		get_viewport().set_input_as_handled()
		opened_at = Time.get_ticks_msec()
		page += 1
		if page >= pages.size():
			close()
		else:
			show_page()

func close() -> void:
	reading = false
	closed_at = Engine.get_process_frames()
	global.interact_at = Time.get_ticks_msec()
	get_tree().paused = was_paused
	queue_free()
