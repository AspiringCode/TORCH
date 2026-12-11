extends CanvasLayer
# In-game HUD: danger vignette, item/sword controls, and checkpoint/map overlays.

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const ARRIVE := 14.0
const LEAVE := 40.0
const COMPASS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ITEM_KEYS = {KEY_Z: "STUN", KEY_X: "BOOST", KEY_C: "FREEZE", KEY_S: "DECOY", KEY_D: "CLOAK", KEY_F: "ARROWS"}

var bob: Node2D
var player: Node2D
var checkpoints := {}
var links := {}
var field
var map_toggle: Callable
var bob_at := ""
var bob_left := true
var moved_at := -1.0
@onready var panel: PanelContainer = $Table
@onready var tree: Tree = $Table/Box/Checkpoints
@onready var cells: Array = $Table/Box/Grid.get_children()
var item_buttons := {}
@onready var item_note: Label = $ItemNote
@onready var goal: Label = $Goal
@onready var effects: Control = $Effects
var boss: Node = null
var boss_name := ""
var boss_max := 1.0
@onready var boss_bar: Control = $BossBar
@onready var banner: Label = $Banner
var banner_until := 0.0
var exit_needs := 5
var hunting := false

const GLOW_FAR := 380.0
const GLOW_NEAR := 120.0
const HUNT_ON := 300.0
const HUNT_OFF := 420.0
const SILENT := -60.0
const FADE := 45.0
@export_group("Words")
@export var goal_line := ""
@export var gate_open := ""
@export var gate_shut := ""
@export var still_there := ""
@export var bow_name := ""
var music: Node
var calm_db := 0.0
var hunted := false
@onready var glow: ColorRect = $Glow
@onready var hunt: AudioStreamPlayer = $Hunt

func _ready() -> void:
	$TableButton.pressed.connect(func(): panel.visible = not panel.visible)
	$MapButton.pressed.connect(func(): map_toggle.call())
	var items = player.get_node_or_null("MobileControls/Control/items") if player else null
	if items:
		items.visible = true
		for b in items.get_children():
			var kind: String = "ARROWS" if b.name == "Bow" else b.name.to_upper()
			var caption := _caption(b, kind)
			if kind == "SWORD":
				b.pressed.connect(func(): player.do_attack())
			else:
				b.pressed.connect(func(): field.use(kind))
				item_buttons[kind] = [b, caption]
	hunt.finished.connect(hunt.play)
	effects.draw.connect(_draw_effects)
	boss_bar.draw.connect(_draw_boss)
	if music:
		calm_db = music.volume_db

# Pulse the red edge vignette based on Bob's distance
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

func _caption(b: TouchScreenButton, text: String) -> Label:
	var caption := _label(text, 24)
	caption.scale = Vector2.ONE / b.scale.x
	caption.position = Vector2(0, b.texture_normal.get_height() - 6)
	b.add_child(caption)
	return caption

# Populate the checkpoint table with Bob's learned transition weights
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
		item_buttons[kind][1].text = "%s %d" % [bow_name if kind == "ARROWS" else kind, field.held[kind]] + ("  %dS" % lasts if lasts > 0.0 else "")
		item_buttons[kind][0].visible = field.held[kind] > 0
	var now_s := Time.get_ticks_msec() / 1000.0
	var lit: int = global.intersection_list.filter(func(p): return is_instance_valid(p) and p.lit).size()
	goal.text = "" if hunting else goal_line % [lit, exit_needs, gate_open if lit >= exit_needs else gate_shut]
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
			cells[4].text = still_there
	if not bob_left and bob.global_position.distance_to(checkpoints[bob_at]) > LEAVE:
		bob_left = true
		cells[4].text = bearing(bob.global_position - checkpoints[bob_at])
	if moved_at >= 0.0:
		cells[5].text = "%ds" % int(now - moved_at)

static func pretty(n: String) -> String:
	var num := n.trim_prefix("DecisionPillar").trim_prefix("Landmark")
	return ("Pillar " if n.begins_with("Decision") else "Landmark ") + (num if num != "" else "1")
