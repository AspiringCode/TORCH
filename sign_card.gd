extends CanvasLayer
# Modal board overlay for reading signs and lore notes.

const SCENE = "res://sign_card.tscn"
static var showing := ""
static var closed_at := -10

@export var long_text := 60
@export var long_size := 36
@export var long_width := 1000.0

var text := ""
var opened := 0
var opened_at := 0
var was_paused := false
@onready var board: PanelContainer = $Middle/Board
@onready var words: Label = $Middle/Board/Lines/Words

static func open(from: Node, said: String) -> void:
	if showing != "" or Engine.get_process_frames() <= closed_at + 1:
		return
	var card = load(SCENE).instantiate()
	card.text = said
	from.get_tree().root.add_child(card)

func _ready() -> void:
	was_paused = get_tree().paused
	get_tree().paused = true
	showing = text
	opened = Engine.get_process_frames()
	opened_at = Time.get_ticks_msec()
	words.text = text
	if text.length() >= long_text:
		words.add_theme_font_size_override("font_size", long_size)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.custom_minimum_size.x = long_width
	await get_tree().process_frame
	board.pivot_offset = board.size / 2.0
	board.scale = Vector2.ONE * 0.15
	create_tween().tween_property(board, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _input(event: InputEvent) -> void:
	if Engine.get_process_frames() <= opened:
		return
	var key: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	var tap: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	tap = tap and Time.get_ticks_msec() - opened_at >= 400
	if key or tap:
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if showing == "":
		return
	showing = ""
	closed_at = Engine.get_process_frames()
	global.interact_at = Time.get_ticks_msec()
	get_tree().paused = was_paused
	queue_free()
