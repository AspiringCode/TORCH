extends Control

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const Brain = preload("res://bob_brain.gd")
const Hud = preload("res://bob_hud.gd")
const MEMORY = "user://bob_memory.json"
const PRICES = {"STUN": 3, "BOOST": 3, "FREEZE": 5, "LENS": 4, "DECOY": 4, "CLOAK": 5}
const LESSONS = [
	"He cannot see you. The statues tell him where you have been.",
	"A pillar you light speaks of you every time you pass. A dark one keeps your secret.",
	"The way out opens only for five lit pillars.",
	"When his ring turns orange he is about to dash. Step aside and run while he stands spent.",
	"Purple means he has lost your trail. Do what he does not expect.",
	"His slime fades in a minute. Faint slime is old news.",
	"Press him long enough and he walks away. You get twenty quiet seconds.",
	"He remembers how you walked last time. Walk another way.",
]

var taps: Array = []
var purse: Label
var bag: Label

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
	box.add_theme_constant_override("separation", 14)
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
		global.loadout[kind] = global.loadout.get(kind, 0) + 1
		global.save_progress()
		refresh()

func refresh() -> void:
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
