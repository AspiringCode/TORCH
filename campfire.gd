extends Control

const FONT = preload("res://Art/Game Icons/superstar_memesbruh03.ttf")
const GREEN = preload("res://Menu Stuff/Play button.png")
const Brain = preload("res://bob_brain.gd")
const Hud = preload("res://bob_hud.gd")
const MEMORY = "user://bob_memory.json"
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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	global.campfire_visits += 1
	global.save_progress()
	var back := ColorRect.new()
	back.color = Color(0.05, 0.03, 0.02)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 80)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(_label("CAMPFIRE", 64, Color.ORANGE))
	if global.last_run != "":
		box.add_child(_label(global.last_run, 28))
	box.add_child(_label("THE SAGE", 32, Color.ORANGE))
	box.add_child(_label(LESSONS[(global.campfire_visits - 1) % LESSONS.size()], 28))
	box.add_child(_label("WHAT BOB KNOWS ABOUT YOU", 32, Color.ORANGE))
	for line in dossier():
		box.add_child(_label(line, 28))
	box.add_child(_label("PACK FOR THE NEXT RUN", 32, Color.ORANGE))
	var shop := HBoxContainer.new()
	shop.add_theme_constant_override("separation", 16)
	for kind in PRICES:
		shop.add_child(_button("%s  %d" % [kind, PRICES[kind]], buy.bind(kind)))
	box.add_child(shop)
	purse = _label("", 28, Color.GOLD)
	bag = _label("", 28)
	box.add_child(purse)
	box.add_child(bag)
	box.add_child(_label("NEXT RUN", 32, Color.ORANGE))
	var runs := HBoxContainer.new()
	runs.add_theme_constant_override("separation", 16)
	for r in RUNS:
		var b := _button(r[0], choose.bind(r[1], r[2]))
		run_buttons.append([b, r[1], r[2]])
		runs.add_child(b)
	box.add_child(runs)
	next = _label("", 28)
	box.add_child(next)
	box.add_child(_button("ENTER THE WOOD", enter))
	refresh()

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
