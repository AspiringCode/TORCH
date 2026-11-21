extends Control

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const Brain = preload("res://bob_brain.gd")
const Hud = preload("res://bob_hud.gd")
const MEMORY = "user://bob_memory.json"
const PRICES = {"STUN": 3, "BOOST": 3, "FREEZE": 5, "ARROWS": 2, "DECOY": 4, "CLOAK": 5}
const LESSONS = [
	"He cannot see you. The statues tell him where you have been.",
	"A pillar you light speaks of you every time you pass. A dark one keeps your secret.",
	"The way out opens only for five lit pillars.",
	"When he shakes and his ring turns orange he is about to charge. Step aside; after the dash he is slow.",
	"Purple means he has lost your trail. Do what he does not expect.",
	"His slime fades in a minute. Faint slime is old news.",
	"Press him long enough and he walks away. You get twenty quiet seconds.",
	"He remembers how you walked last time. Walk another way.",
	"In the Fen the ground slows you and hides his slime. In the Keep, running is loud.",
	"Beat a shrine's warden in its arena and that place loses its rule. Beat them all and he can bleed.",
	"Wait at the way out with every shrine standing, and see what he does.",
]
const RUNS = [["MAZE", 1, "run"], ["NEW CAVE", 2, "run"], ["DAILY CAVE", 3, "run"], ["PLAY AS BOB", 1, "bob"]]
const ABOUT = {"MAZE": "THE HAND MADE MAZE   THE TUTORIAL", "NEW CAVE": "A NEW CAVE EVERY TIME",
	"DAILY CAVE": "TODAY'S CAVE   THE SAME FOR EVERYONE", "PLAY AS BOB": "YOU ARE BOB   HUNT A TORCHBEARER YOU CANNOT SEE   T TELLS YOU WHERE THEY PASSED"}

var taps: Array = []
var purse: Label
var bag: Label
var next: Label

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
		runs.add_child(_button(r[0], choose.bind(r[1], r[2])))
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
		lines.append("From %s you go to %s.  He is %d in 100 sure." % [Hud.pretty(habit[0]), Hud.pretty(habit[1]), int(habit[2] * 100)])
	return lines if not lines.is_empty() else ["He does not know you yet."]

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
	for r in RUNS:
		if r[1] == global.map and r[2] == global.mode:
			var best = global.daily_best.get(global.daily_key())
			next.text = "NEXT   " + ABOUT[r[0]] + ("   TODAY'S BEST %d s" % best if r[1] == 3 and best != null else "")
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
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 30)
	taps.append([b, pressed])
	return b

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for tap in taps:
			if tap[0].get_global_rect().has_point(event.position):
				tap[1].call()
				return
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_SPACE]:
		enter()
