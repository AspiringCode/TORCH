extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const ARRIVE := 14.0
const LEAVE := 40.0
const COMPASS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ITEM_KEYS = {KEY_Z: "STUN", KEY_X: "BOOST", KEY_C: "FREEZE", KEY_S: "DECOY", KEY_D: "CLOAK", KEY_F: "ARROWS"}
const SPRITES = "res://buttons/kenney_onscreen-controls/Sprites/%s%02d.png"
const ITEM_BUTTONS = {
	"ARROWS": Vector2(-545, -400),
	"STUN": Vector2(-380, -540),
	"BOOST": Vector2(-730, -200),
	"FREEZE": Vector2(-715, -370),
	"DECOY": Vector2(-560, -570),
	"CLOAK": Vector2(-211, -700),
}
const SWORD_AT := Vector2(-560, -230)
const KEY_SIZE := 139.0
const ITEM_SIZE = {"SWORD": 180.0, "STUN": 160.0, "ARROWS": 135.0, "FREEZE": 120.0, "BOOST": 110.0, "CLOAK": 100.0, "DECOY": 90.0}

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
var goal: Label
var effects := Control.new()
var boss: Node = null
var boss_name := ""
var boss_max := 1.0
var boss_bar := Control.new()
var banner: Label
var banner_until := 0.0
var exit_needs := 5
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
	add_child(_touch(_kenney(31), Vector2(8, 96), 80.0, "TABLE", func(): panel.visible = not panel.visible)[0])
	add_child(_touch(_kenney(28), Vector2(8, 210), 80.0, "MAP", func(): map_toggle.call())[0])
	var corner := Control.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	add_child(corner)
	for kind in ITEM_BUTTONS:
		var path: String = field.ICON % kind.to_lower()
		var icon = load(path) if ResourceLoader.exists(path) else null
		item_buttons[kind] = _touch(icon if icon else _kenney(26), _centred(ITEM_BUTTONS[kind], kind), ITEM_SIZE[kind], kind, func(): field.use(kind))
		corner.add_child(item_buttons[kind][0])
	var sword_icon = load("res://Art/generated/icon_sword.png") if ResourceLoader.exists("res://Art/generated/icon_sword.png") else _kenney(26)
	corner.add_child(_touch(sword_icon, _centred(SWORD_AT, "SWORD"), ITEM_SIZE["SWORD"], "SWORD", func(): player.do_attack())[0])
	goal = _label("", 30)
	goal.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	goal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	goal.position.y = 70
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(goal)
	effects.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	effects.position = Vector2(-180, 160)
	effects.size = Vector2(360, 200)
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects.draw.connect(_draw_effects)
	add_child(effects)
	boss_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_bar.offset_bottom = 90
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar.draw.connect(_draw_boss)
	add_child(boss_bar)
	banner = _label("", 72)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.position.y -= 200
	add_child(banner)
	item_note = _label("", 40)
	item_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	item_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	item_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	item_note.offset_top -= 170
	item_note.offset_bottom -= 170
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

func _centred(at: Vector2, kind: String) -> Vector2:
	return at + Vector2.ONE * (KEY_SIZE - ITEM_SIZE[kind]) / 2.0

func _kenney(icon: int) -> Texture2D:
	return load(SPRITES % ["transparent-dark/transparentDark", icon])

func _touch(texture: Texture2D, at: Vector2, size: float, text: String, pressed: Callable) -> Array:
	var b := TouchScreenButton.new()
	b.texture_normal = texture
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

func announce(text: String) -> void:
	banner.text = text
	banner_until = Time.get_ticks_msec() / 1000.0 + 3.0

func _draw_effects() -> void:
	var y := 0.0
	for e in field.effects():
		effects.draw_rect(Rect2(0, y, 360, 26), Color(0, 0, 0, 0.6))
		effects.draw_rect(Rect2(0, y, 360 * e[1], 26), Color(1, 1, 1, 0.85))
		effects.draw_string(FONT, Vector2(8, y + 21), "%s  %d S" % [e[0], ceili(e[2])], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.BLACK if e[1] > 0.3 else Color.WHITE)
		y += 34.0

func _draw_boss() -> void:
	if not is_instance_valid(boss) or not boss.is_alive:
		return
	var w := boss_bar.size.x * 0.7
	var x := (boss_bar.size.x - w) / 2.0
	boss_bar.draw_string(FONT, Vector2(x, 30), boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color.ORANGE)
	boss_bar.draw_rect(Rect2(x - 4, 40, w + 8, 34), Color.BLACK)
	boss_bar.draw_rect(Rect2(x, 44, w * clamp(boss.health / boss_max, 0.0, 1.0), 26), Color(0.75, 0.05, 0.05))

func _process(_delta: float) -> void:
	for kind in item_buttons:
		var lasts: float = field.LASTS[kind]
		item_buttons[kind][1].text = "%s %d" % ["BOW" if kind == "ARROWS" else kind, field.held[kind]] + ("  %dS" % lasts if lasts > 0.0 else "")
		item_buttons[kind][0].visible = field.held[kind] > 0
	var now_s := Time.get_ticks_msec() / 1000.0
	var lit: int = global.intersection_list.filter(func(p): return is_instance_valid(p) and p.lit).size()
	goal.text = "" if hunting else "PILLARS  %d / %d     %s" % [lit, exit_needs, "GATE OPEN" if lit >= exit_needs else "GATE SHUT"]
	goal.add_theme_color_override("font_color", Color.GOLD if lit >= exit_needs else Color.WHITE)
	banner.modulate.a = clamp((banner_until - now_s) / 0.8, 0.0, 1.0)
	effects.queue_redraw()
	boss_bar.queue_redraw()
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
