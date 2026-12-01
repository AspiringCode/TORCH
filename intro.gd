extends Control

const PANEL = "res://Art/story/panel_%d.png"
const FONT = preload("res://Art/Game Icons/superstar_memesbruh03.ttf")
const NEXT = "res://Scenes/town.tscn"
const TYPE_SPEED := 42.0
const DRIFT := 16.0
const PAGES = [
	"For a hundred years, the torch of Wick burned on its pillar in the village square. Fishermen steered home by it, and children were told that as long as it stayed lit, the wood to the north would keep to its own side of the road.",
	"Nine summers ago, Mara Pell's goat slipped its rope and bolted for the trees. Mara ran after it with the sun still high, so she didn't bother with a lamp. She was eleven. She left a note on the table promising she'd be back before supper.",
	"When night fell and the search parties turned back at the tree line, her brother Bob climbed the pillar and lifted down the torch. Nan Tuller begged him to wait for morning. He told her the torch never goes out, and he carried the whole town's light into the wood.",
	"Neither of them came home. Without its torch, Wick sank into a dusk that never lifted. Gardens died, wells went sour, and one family after another loaded a cart and left. Two men went in after the boy with lanterns. In the spring, their wives boarded up the houses.",
	"Something walks the wood now: a dark, mysterious creature with an unending smile. It is huge and slow and almost blind, and it follows wherever light has been. It has never once put a torch out. It only drags people to the edge of the trees and leaves them there, still smiling, as if it were looking for someone else.",
	"This autumn the dusk crossed the water to the Fen, where your father took you when you were small. Your grandmother Nan never left Wick, and her letter asked for a torchbearer. Your father put his old lantern in your hands and you on the last ferry. Bring the light out of the wood, or the dark takes the Fen next.",
]

var page := -1
var picture := TextureRect.new()
var words := Label.new()
var more := Label.new()
var skip := Label.new()
var curtain := ColorRect.new()
var typing: Tween
var leaving := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(picture)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.material = ShaderMaterial.new()
	shade.material.shader = Shader.new()
	shade.material.shader.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5, 0.42);
	float edge = smoothstep(0.35, 0.85, length(d * vec2(1.0, 1.25)));
	float foot = smoothstep(0.55, 0.9, UV.y);
	COLOR = vec4(0.0, 0.0, 0.0, clamp(edge * 0.75 + foot * 0.85, 0.0, 0.92));
}"""
	add_child(shade)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_left = 220
	words.offset_right = -220
	words.offset_top = -290
	words.offset_bottom = -70
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", FONT)
	words.add_theme_font_size_override("font_size", 40)
	words.add_theme_color_override("font_color", Color(0.97, 0.91, 0.76))
	words.add_theme_constant_override("line_spacing", 10)
	words.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	words.add_theme_constant_override("shadow_offset_x", 3)
	words.add_theme_constant_override("shadow_offset_y", 3)
	add_child(words)
	more.text = "tap to go on"
	more.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	more.offset_top = -56
	more.offset_left = -200
	more.offset_right = 200
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	more.add_theme_font_override("font", FONT)
	more.add_theme_font_size_override("font_size", 22)
	more.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	add_child(more)
	skip.text = "SKIP  >>"
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.add_theme_font_override("font", FONT)
	skip.add_theme_font_size_override("font_size", 28)
	skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -260
	skip.offset_top = 36
	skip.offset_right = -48
	skip.offset_bottom = 80
	add_child(skip)
	curtain.color = Color.BLACK
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	turn()

func turn() -> void:
	page += 1
	if page >= PAGES.size():
		leave()
		return
	more.visible = false
	var t := create_tween()
	if page > 0:
		t.tween_property(curtain, "color:a", 1.0, 0.6)
	t.tween_callback(func():
		picture.texture = load(PANEL % (page + 1))
		words.text = PAGES[page]
		words.visible_characters = 0
		_drift())
	t.tween_property(curtain, "color:a", 0.0, 0.9)
	t.tween_callback(_type)

func _drift() -> void:
	picture.pivot_offset = size / 2.0
	picture.scale = Vector2.ONE * 1.04
	picture.position = Vector2(-18 if page % 2 == 0 else 18, 0)
	var d := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	d.tween_property(picture, "scale", Vector2.ONE * 1.12, DRIFT)
	d.tween_property(picture, "position", Vector2(18 if page % 2 == 0 else -18, -12), DRIFT)

func _type() -> void:
	var n: int = PAGES[page].length()
	typing = create_tween()
	typing.tween_property(words, "visible_characters", n, n / TYPE_SPEED)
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
