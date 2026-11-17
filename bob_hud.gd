extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const ARRIVE := 14.0
const LEAVE := 40.0
const COMPASS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ITEM_KEYS = {KEY_Z: "STUN", KEY_X: "BOOST", KEY_C: "FREEZE"}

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
	tree.custom_minimum_size = Vector2(520, 560)
	tree.add_theme_font_override("font", FONT)
	tree.add_theme_font_size_override("font_size", 24)
	tree.item_selected.connect(_open_row)
	box.add_child(tree)
	panel.add_child(box)
	panel.position = Vector2(150, 24)
	panel.visible = false
	add_child(panel)
	var side := VBoxContainer.new()
	side.position = Vector2(8, 96)
	side.add_child(_button("TABLE", func(): panel.visible = not panel.visible))
	side.add_child(_button("MAP", func(): map_toggle.call()))
	add_child(side)
	var items := VBoxContainer.new()
	items.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	items.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	for key in ITEM_KEYS:
		item_buttons[ITEM_KEYS[key]] = _button("", func(): field.use(ITEM_KEYS[key]))
		row.add_child(item_buttons[ITEM_KEYS[key]])
	items.add_child(row)
	item_note = _label("")
	item_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items.add_child(item_note)
	add_child(items)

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

func _button(text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(130, 56)
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(pressed)
	return b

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

func _open_row() -> void:
	var row := tree.get_selected()
	row.collapsed = not row.collapsed
	row.deselect(0)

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
		item_buttons[kind].text = "%s %d" % [kind, field.held[kind]]
		item_buttons[kind].modulate.a = 1.0 if field.held[kind] > 0 else 0.4
	item_note.text = field.note if Time.get_ticks_msec() / 1000.0 < field.note_until else ""
	if not is_instance_valid(bob):
		_danger(INF, _delta)
		return
	_danger(bob.global_position.distance_to(player.global_position), _delta)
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
