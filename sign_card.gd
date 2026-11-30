extends CanvasLayer

const FONT = preload("res://Art/Game Icons/superstar_memesbruh03.ttf")
static var showing := ""
static var closed_at := -10

var text := ""
var opened := 0
var opened_at := 0
var was_paused := false

static func board(color := Color(0.47, 0.31, 0.19), edge := Color(0.2, 0.12, 0.07)) -> StyleBoxFlat:
	var wood := StyleBoxFlat.new()
	wood.bg_color = color
	wood.border_color = edge
	wood.set_border_width_all(10)
	wood.set_content_margin_all(24)
	return wood

static func dress(balloon: Node) -> void:
	var b: Control = balloon.get_node("Balloon")
	var look: Theme = b.theme.duplicate()
	look.default_font = load("res://Art/Game Icons/superstar_memesbruh03.ttf")
	look.default_font_size = 34
	look.set_stylebox("panel", "Panel", board())
	for state in ["normal", "hover", "focus"]:
		look.set_stylebox(state, "Button", board(Color(0.36, 0.23, 0.14), Color(0.97, 0.91, 0.76) if state != "normal" else Color(0.2, 0.12, 0.07)))
	look.set_color("default_color", "RichTextLabel", Color(0.97, 0.91, 0.76))
	b.theme = look

static func open(from: Node, words: String) -> void:
	if showing != "" or Engine.get_process_frames() <= closed_at + 1:
		return
	var card = load("res://sign_card.gd").new()
	card.text = words
	from.get_tree().root.add_child(card)

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	was_paused = get_tree().paused
	get_tree().paused = true
	showing = text
	opened = Engine.get_process_frames()
	opened_at = Time.get_ticks_msec()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var board := PanelContainer.new()
	var wood := board()
	wood.set_content_margin_all(48)
	board.add_theme_stylebox_override("panel", wood)
	middle.add_child(board)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 28)
	board.add_child(lines)
	var words := _label(text, 56 if text.length() < 60 else 36, Color(0.97, 0.91, 0.76))
	if text.length() >= 60:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.custom_minimum_size.x = 1000
		words.add_theme_constant_override("line_spacing", 8)
	lines.add_child(words)
	lines.add_child(_label("Tap, or press W, to put it down", 24, Color(0.85, 0.72, 0.5)))
	await get_tree().process_frame
	board.pivot_offset = board.size / 2.0
	board.scale = Vector2.ONE * 0.15
	create_tween().tween_property(board, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _label(words: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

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
