extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const ARRIVE := 14.0
const LEAVE := 40.0
const COMPASS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ITEM_KEYS = {KEY_Z: "STUN", KEY_X: "BOOST", KEY_C: "FREEZE", KEY_A: "LENS", KEY_S: "DECOY", KEY_D: "CLOAK"}
const SPRITES = "res://buttons/kenney_onscreen-controls/Sprites/%s%02d.png"
const ITEM_BUTTONS = {
	"STUN": [26, Color.YELLOW, Vector2(-560, -230)],
	"BOOST": [47, Color.LIME, Vector2(-545, -400)],
	"FREEZE": [46, Color.CYAN, Vector2(-380, -520)],
	"LENS": [30, Color.WHITE, Vector2(-730, -200)],
	"DECOY": [15, Color.ORANGE, Vector2(-715, -370)],
	"CLOAK": [45, Color.MAGENTA, Vector2(-560, -570)],
}
const KEY_SIZE := 139.0

var bob: Node2D
var player: Node2D
var checkpoints := {}
var links := {}
var field
var map_toggle: Callable
var bob_at := ""
var bob_left := true
var moved_at := -1.0
var panel := PanelContainer.new()
var tree := Tree.new()
var cells: Array[Label] = []
var item_buttons := {}
var item_note: Label
var hunting := false

const HUNT_MUSIC = preload("res://audio/RedStone128 - The Final Battle (8-bit Epic).wav")
const GLOW_FAR := 380.0
const GLOW_NEAR := 120.0
const HUNT_ON := 300.0
const HUNT_OFF := 420.0
const SILENT := -60.0
const FADE := 45.0
const GLOW := """
shader_type canvas_item;
uniform float danger = 0.0;
void fragment() {
	float edge = smoothstep(0.35, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(0.8, 0.0, 0.0, edge * danger * (0.65 + 0.15 * sin(TIME * 6.0)));
}
"""
var music: Node
var calm_db := 0.0
var hunted := false
var glow := ColorRect.new()
var hunt := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 10
	var box := VBoxContainer.new()
	box.add_child(_label("BOB"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	for text in ["ENTERED", "LEFT AT", "AGO", "-", "-", "-"]:
		cells.append(_label(text))
		grid.add_child(cells[-1])
	box.add_child(grid)
	box.add_child(_label("CHECKPOINTS   0 IS UP   90 IS RIGHT", 20))
	tree.hide_root = true
	tree.custom_minimum_size = Vector2(520, 880)
	tree.add_theme_constant_override("v_separation", 0)
	tree.add_theme_font_override("font", FONT)
	tree.add_theme_font_size_override("font_size", 18)
	tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tree)
	panel.add_child(box)
	panel.position = Vector2(150, 24)
	panel.visible = false
	add_child(panel)
	add_child(_touch(31, Vector2(8, 96), 80.0, "TABLE", func(): panel.visible = not panel.visible)[0])
	add_child(_touch(28, Vector2(8, 210), 80.0, "MAP", func(): map_toggle.call())[0])
	var corner := Control.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	add_child(corner)
	for kind in ITEM_BUTTONS:
		var spec: Array = ITEM_BUTTONS[kind]
		item_buttons[kind] = _touch(spec[0], spec[2], KEY_SIZE, kind, func(): field.use(kind))
		item_buttons[kind][0].modulate = spec[1]
		corner.add_child(item_buttons[kind][0])
	item_note = _label("")
	item_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	item_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	item_note.position.y = 24
	add_child(item_note)

	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.material = ShaderMaterial.new()
	glow.material.shader = Shader.new()
	glow.material.shader.code = GLOW
	add_child(glow)
	move_child(glow, 0)
	hunt.stream = HUNT_MUSIC
	hunt.volume_db = SILENT
	hunt.finished.connect(hunt.play)
	add_child(hunt)
	if music:
		calm_db = music.volume_db

func _danger(dist: float, delta: float) -> void:
	glow.material.set_shader_parameter("danger", clamp((GLOW_FAR - dist) / (GLOW_FAR - GLOW_NEAR), 0.0, 1.0))
	if dist < HUNT_ON:
		hunted = true
	elif dist > HUNT_OFF:
		hunted = false
	if hunted and not hunt.playing:
		hunt.play()
	hunt.volume_db = move_toward(hunt.volume_db, 0.0 if hunted else SILENT, FADE * delta)
	if not hunted and hunt.volume_db <= SILENT:
		hunt.stop()
	if music:
		music.volume_db = move_toward(music.volume_db, SILENT if hunted else calm_db, FADE * delta)

func _label(text: String, size := 28) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	return l

func _touch(icon: int, at: Vector2, size: float, text: String, pressed: Callable) -> Array:
	var b := TouchScreenButton.new()
	b.texture_normal = load(SPRITES % ["transparent-dark/transparentDark", icon])
	b.texture_pressed = load(SPRITES % ["line-light/lineLight", icon])
	b.position = at
	b.scale = Vector2.ONE * size / b.texture_normal.get_width()
	b.pressed.connect(pressed)
	var caption := _label(text, 24)
	caption.scale = Vector2.ONE / b.scale.x
	caption.position = Vector2(0, b.texture_normal.get_height() - 6)
	b.add_child(caption)
	return [b, caption]

func fill() -> void:
	tree.clear()
	var root := tree.create_item()
	var names := checkpoints.keys()
	names.sort_custom(func(a, b): return pretty(a).naturalnocasecmp_to(pretty(b)) < 0)
	for n in names:
		var row := tree.create_item(root)
		row.set_text(0, pretty(n))
		row.collapsed = true
		for m in links.get(n, {}):
			var to := tree.create_item(row)
			to.set_text(0, "%s   %s" % [pretty(m), bearing(checkpoints[m] - checkpoints[n])])
			to.set_selectable(0, false)

func open_row(row: TreeItem) -> void:
	var opening := row.collapsed
	for other in tree.get_root().get_children():
		other.collapsed = true
	row.collapsed = not opening

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and panel.visible and tree.get_global_rect().has_point(event.position):
		var row := tree.get_item_at_position(event.position - tree.global_position)
		if row != null and row.get_parent() == tree.get_root():
			open_row(row)

static func bearing(v: Vector2) -> String:
	var deg := posmod(roundi(rad_to_deg(atan2(v.x, -v.y))), 360)
	return "%d %s" % [deg, COMPASS[roundi(deg / 45.0) % 8]]

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo:
		if event.keycode == KEY_T:
			panel.visible = not panel.visible
		elif event.keycode in ITEM_KEYS:
			field.use(ITEM_KEYS[event.keycode])

func _process(_delta: float) -> void:
	for kind in item_buttons:
		item_buttons[kind][1].text = "%s %d" % [kind, field.held[kind]]
		item_buttons[kind][0].visible = field.held[kind] > 0
	var now_s := Time.get_ticks_msec() / 1000.0
	item_note.text = field.note if now_s < field.note_until else (global.hint if now_s < global.hint_until else "")
	if not is_instance_valid(bob):
		_danger(INF, _delta)
		return
	_danger(INF if hunting else bob.global_position.distance_to(player.global_position), _delta)
	var now := Time.get_ticks_msec() / 1000.0
	for n in checkpoints:
		if n != bob_at and bob.global_position.distance_to(checkpoints[n]) < ARRIVE:
			bob_at = n
			bob_left = false
			moved_at = now
			cells[3].text = pretty(n)
			cells[4].text = "STILL THERE"
	if not bob_left and bob.global_position.distance_to(checkpoints[bob_at]) > LEAVE:
		bob_left = true
		cells[4].text = bearing(bob.global_position - checkpoints[bob_at])
	if moved_at >= 0.0:
		cells[5].text = "%ds" % int(now - moved_at)

static func pretty(n: String) -> String:
	var num := n.trim_prefix("DecisionPillar").trim_prefix("Landmark")
	return ("Pillar " if n.begins_with("Decision") else "Landmark ") + (num if num != "" else "1")
