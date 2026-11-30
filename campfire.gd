extends Control

const FONT = preload("res://Art/Game Icons/superstar_memesbruh03.ttf")
const GREEN = preload("res://Menu Stuff/Play button.png")
const Brain = preload("res://bob_brain.gd")
const Hud = preload("res://bob_hud.gd")
const MEMORY = "user://bob_memory.json"
const Card = preload("res://sign_card.gd")
const FIRE_SHEET = preload("res://Small Pixel Style/Tilesets/fantasy_ [version 2.0]/dungeon_ v1.0/fire_.png")
const FRIAR = preload("res://Small Pixel Style/Sprites/robinHood_ v1.1/friarTuck_.png")
const GLOW = preload("res://Art/characters/Playerlight.png")
const SPOT := Vector2(544, 196)
const NIGHT := Color(0.3, 0.28, 0.42)
const CREAM := Color(0.97, 0.91, 0.76)
const ZOOM := 5.0
const BOARD := 800.0
const PRICES = {"STUN": 3, "BOOST": 3, "FREEZE": 5, "ARROWS": 2, "DECOY": 4, "CLOAK": 5}
const LESSONS = [
	"He's nearly blind. He finds you through what the stones tell him, so every pillar you light is another pair of ears.",
	"A lit pillar tells him every time you walk past it. An unlit one keeps its mouth shut.",
	"The gate won't open for fewer than five lit pillars. Decide which five before you light the first.",
	"When his ring turns orange and he starts to shake, he's about to charge. Step aside, then hit him while he gets his breath back.",
	"A purple ring means he's lost you. He searches the way you were heading first, so turn somewhere he won't expect.",
	"His slime dries in about a minute. If the trail is faint, he passed a while ago.",
	"Keep him chasing long enough and he tires of it. You'll have about twenty seconds before he comes looking again.",
	"He remembers the routes you took on earlier runs. Go the same way every time and he'll be waiting for you.",
	"Mud in the Fen slows you down and hides his slime. In the Keep, he can hear you running.",
	"Kill a shrine warden and that part of the wood loses its rule. Kill both, and Bob can finally be hurt.",
	"Next time, try waiting at the gate with both shrines still standing. See what he does.",
]
const RUNS = [["MAZE", 1, "run"], ["NEW CAVE", 2, "run"], ["DAILY CAVE", 3, "run"], ["PLAY AS BOB", 1, "bob"]]
const ABOUT = {"MAZE": "THE ORIGINAL MAZE   GOOD FOR LEARNING", "NEW CAVE": "A NEW CAVE EVERY TIME",
	"DAILY CAVE": "TODAY'S CAVE, THE SAME ONE FOR EVERYONE", "PLAY AS BOB": "HUNT A TORCHBEARER YOU CAN'T SEE. T TELLS YOU WHERE THEY PASSED."}

var taps: Array = []
var purse: Label
var bag: Label
var next: Label
var run_buttons := []
var fire := Sprite2D.new()
var light := PointLight2D.new()
var sage := Sprite2D.new()
var clock := 0.0
var cam := Camera2D.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	global.campfire_visits += 1
	global.save_progress()
	_clearing()
	_boards()
	refresh()

func _clearing() -> void:
	var town: Node = load("res://Scenes/town.tscn").instantiate()
	var tiles: TileMap = town.get_node("TileMap")
	town.remove_child(tiles)
	town.free()
	add_child(tiles)
	var night := CanvasModulate.new()
	night.color = NIGHT
	add_child(night)
	var ring := Node2D.new()
	ring.position = SPOT
	ring.draw.connect(func():
		ring.draw_line(Vector2(-7, 3), Vector2(7, -1), Color(0.36, 0.22, 0.12), 3.0)
		ring.draw_line(Vector2(-7, -1), Vector2(7, 3), Color(0.29, 0.17, 0.09), 3.0)
		for i in 9:
			var at := Vector2(11, 0).rotated(TAU * i / 9.0) * Vector2(1.0, 0.6) + Vector2(0, 1)
			ring.draw_rect(Rect2(at - Vector2(2, 1.5), Vector2(4, 3)), Color(0.42, 0.4, 0.42))
			ring.draw_rect(Rect2(at - Vector2(2, 1.5), Vector2(4, 1)), Color(0.58, 0.56, 0.56)))
	add_child(ring)
	fire.texture = FIRE_SHEET
	fire.region_enabled = true
	fire.region_rect = Rect2(16, 16, 16, 16)
	fire.position = SPOT + Vector2(0, -6)
	fire.scale = Vector2.ONE * 1.9
	add_child(fire)
	var sparks := CPUParticles2D.new()
	sparks.position = SPOT + Vector2(0, -10)
	sparks.amount = 14
	sparks.lifetime = 1.8
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 3.0
	sparks.direction = Vector2.UP
	sparks.spread = 22.0
	sparks.gravity = Vector2(0, -4)
	sparks.initial_velocity_min = 10.0
	sparks.initial_velocity_max = 24.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
	fade.set_color(1, Color(1.0, 0.35, 0.1, 0.0))
	sparks.color_ramp = fade
	add_child(sparks)
	light.texture = GLOW
	light.color = Color(1.0, 0.72, 0.42)
	light.position = SPOT + Vector2(0, -6)
	add_child(light)
	sage.texture = FRIAR
	sage.hframes = 8
	sage.vframes = 5
	sage.position = SPOT + Vector2(-24, -6)
	add_child(sage)
	var view := get_viewport_rect().size
	cam.position = SPOT + Vector2(BOARD / 2.0 / ZOOM, -12)
	if view.x - BOARD < 500.0:
		cam.position.x = SPOT.x + (view.x / 2.0 - 260.0) / ZOOM
	cam.zoom = Vector2.ONE * ZOOM
	add_child(cam)
	cam.make_current()

func _boards() -> void:
	var front := CanvasLayer.new()
	add_child(front)
	var said := PanelContainer.new()
	said.add_theme_stylebox_override("panel", Card.board())
	var said_col := VBoxContainer.new()
	said_col.add_theme_constant_override("separation", 8)
	said.add_child(said_col)
	said_col.add_child(_label("THE SAGE SAYS", 24, Color(1.0, 0.72, 0.35)))
	var lesson := _label(LESSONS[(global.campfire_visits - 1) % LESSONS.size()], 30, CREAM)
	lesson.custom_minimum_size.x = 560
	said_col.add_child(lesson)
	front.add_child(said)
	_hang_over_sage.call_deferred(said)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Card.board())
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = 40 - BOARD
	side.offset_right = -40
	side.offset_top = 40
	side.offset_bottom = -40
	front.add_child(side)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	side.add_child(box)
	if global.last_run != "":
		box.add_child(_label(global.last_run, 26, CREAM))
	box.add_child(_label("WHAT BOB KNOWS ABOUT YOU", 28, Color.ORANGE))
	for line in dossier():
		box.add_child(_label(line, 26, CREAM))
	box.add_child(_label("PACK FOR THE NEXT RUN", 28, Color.ORANGE))
	var shop := GridContainer.new()
	shop.columns = 3
	shop.add_theme_constant_override("h_separation", 12)
	shop.add_theme_constant_override("v_separation", 12)
	for kind in PRICES:
		shop.add_child(_button("%s  %d" % [kind, PRICES[kind]], buy.bind(kind)))
	box.add_child(shop)
	purse = _label("", 26, Color.GOLD)
	bag = _label("", 26, CREAM)
	box.add_child(purse)
	box.add_child(bag)
	box.add_child(_label("NEXT RUN", 28, Color.ORANGE))
	var runs := GridContainer.new()
	runs.columns = 2
	runs.add_theme_constant_override("h_separation", 12)
	runs.add_theme_constant_override("v_separation", 12)
	for r in RUNS:
		var b := _button(r[0], choose.bind(r[1], r[2]))
		run_buttons.append([b, r[1], r[2]])
		runs.add_child(b)
	box.add_child(runs)
	next = _label("", 24, CREAM)
	box.add_child(next)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(_button("ENTER THE WOOD", enter))

func _hang_over_sage(said: Control) -> void:
	await get_tree().process_frame
	said.reset_size()
	var view := get_viewport_rect().size
	var head := (sage.position + Vector2(0, -14) - cam.position) * ZOOM + view / 2.0
	said.position = Vector2(clampf(head.x - said.size.x + 60.0, 30.0, maxf(30.0, view.x - BOARD - said.size.x)), maxf(30.0, head.y - said.size.y - 40.0))

func _process(delta: float) -> void:
	clock += delta
	fire.region_rect.position.x = 16 + 16 * (int(clock * 8.0) % 4)
	sage.frame = int(clock * 3.0) % 4
	light.energy = 0.85 + 0.1 * sin(clock * 11.0) + 0.06 * sin(clock * 23.0)
	light.texture_scale = 7.0 + 0.2 * sin(clock * 6.0)

func dossier() -> Array:
	var brain = Brain.new()
	if FileAccess.file_exists(MEMORY):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(MEMORY))
		if saved is Dictionary:
			brain.posterior = saved
	var lines := []
	for habit in brain.strongest(3):
		lines.append("From %s you usually go to %s. He is %d percent sure." % [Hud.pretty(habit[0]), Hud.pretty(habit[1]), int(habit[2] * 100)])
	return lines if not lines.is_empty() else ["He doesn't know you yet."]

func buy(kind: String) -> void:
	if global.player_coins >= PRICES[kind]:
		global.player_coins -= PRICES[kind]
		global.loadout[kind] = global.loadout.get(kind, 0) + (5 if kind == "ARROWS" else 1)
		global.save_progress()
		refresh()

func choose(map: int, mode: String) -> void:
	global.map = map
	global.mode = mode
	refresh()

func refresh() -> void:
	for rb in run_buttons:
		rb[0].self_modulate = Color.WHITE if rb[1] == global.map and rb[2] == global.mode else Color(0.5, 0.5, 0.5)
	for r in RUNS:
		if r[1] == global.map and r[2] == global.mode:
			var best = global.daily_best.get(global.daily_key())
			next.text = "NEXT   " + ABOUT[r[0]] + ("   TODAY'S BEST %d S" % best if r[1] == 3 and best != null else "")
	purse.text = "COINS  %d" % global.player_coins
	var packed := []
	for kind in global.loadout:
		packed.append("%s %d" % [kind, global.loadout[kind]])
	bag.text = "PACKED   " + ("NOTHING" if packed.is_empty() else "   ".join(PackedStringArray(packed)))

func enter() -> void:
	get_tree().change_scene_to_file("res://Scenes/new_world.tscn")

func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size = Vector2(0, 72)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var skin := StyleBoxTexture.new()
	skin.texture = GREEN
	skin.region_rect = Rect2(16, 32, 75, 16)
	skin.set_texture_margin_all(4)
	skin.set_content_margin_all(18)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, skin)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 30)
	taps.append([b, pressed])
	return b

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for tap in taps:
			if tap[0].get_global_rect().has_point(event.position):
				ButtonFeel.flash(tap[0])
				tap[1].call()
				return
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_SPACE]:
		enter()
