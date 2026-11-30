extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const PROSE = preload("res://Art/Game Icons/superstar_memesbruh03.ttf")
const TIPS = {
	"start": ["GET OUT OF THE WOOD",
		"Bob is in here with you.\nThe gate is the gold ring, and it opens once five pillars are lit.\nArrow keys move, Shift runs and E swings your sword.\nW lights pillars, reads signs and talks to people.\nT shows what the stones heard about Bob, and N opens your map."],
	"pillar": ["A PILLAR",
		"Press W to light it.\nYou get some health back, your breath refills and your torch grows a little.\nThe catch: a lit pillar tells Bob every time you walk past it."],
	"lit": ["ONE LIT",
		"The count is at the top of the screen. You need five.\nYou can light more, but each one is another stone telling on you."],
	"item": ["YOU PICKED SOMETHING UP",
		"Your items are the round buttons on the right, or Z, X, C, S and D.\nThe number is how many you have.\nTimed ones show a bar at the top while they last."],
	"bob": ["THAT IS BOB",
		"He only sees as far as the ring around him.\nWhite means he's guessing, purple means he's lost you, red means he has you.\nOnce you're out of the ring, he guesses where you went\nfrom the way you were heading. So change direction."],
	"windup": ["HE IS ABOUT TO CHARGE",
		"An orange ring and shaking mean he's about to dash straight at you.\nStep to the side. He's slow for a second afterwards, so hit him or get going."],
	"lost": ["HE LOST YOU",
		"He'll search the way you were last running.\nGo somewhere else."],
	"zone": ["NEW AREA",
		"Each area has a rule, written under its name.\nIt holds while the area's shrine is standing.\nBeat the shrine's warden and the rule is gone."],
	"shrine": ["A SHRINE",
		"W wakes its warden, and you're locked in with it until one of you is dead.\nThere's a chest if you win.\nBob will hear the fight end, and he'll come looking."],
	"arena": ["THE WARDEN",
		"Its health is the bar at the top.\nE swings your sword, and F shoots if you have arrows.\nStun, freeze, cloak or decoy will hold it still and harmless for a while."],
	"exit": ["THE GATE",
		"It needs five lit pillars. Check the count at the top."],
	"npc": ["SOMEONE IS HERE",
		"Walk up to them and press W."],
	"sign": ["A SIGN",
		"Someone left this. Press W to read it.\nOthers came through here before you, and some of what they wrote is useful."],
	"house": ["AN EMPTY HOUSE",
		"This was part of Wick, before the wood grew over it.\nPress W at the door to go in. Someone left a page on the table."],
	"hunt": ["YOU ARE BOB",
		"A torchbearer is walking to the gate, and you can't see them.\nPress T to hear which stone they passed last and which way they went.\nCatch them before they get out."],
}
var queue := []
var box := PanelContainer.new()
var title := Label.new()
var body := Label.new()
var enabled := true
var shown := []

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var style: StyleBoxFlat = preload("res://sign_card.gd").board()
	style.set_content_margin_all(28)
	box.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	for l in [title, body]:
		l.add_theme_font_override("font", FONT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	body.add_theme_font_override("font", PROSE)
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	body.add_theme_font_size_override("font_size", 31)
	var go := Label.new()
	go.text = "Tap, or press Enter"
	go.add_theme_font_override("font", PROSE)
	go.add_theme_font_size_override("font_size", 22)
	go.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(go)
	box.add_child(col)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.visible = false
	add_child(box)

func tip(key: String) -> void:
	if not enabled or global.tips_seen.has(key) or key in queue or key in shown:
		return
	shown.append(key)
	if global.testing:
		return
	global.tips_seen[key] = true
	global.save_progress()
	queue.append(key)
	if not box.visible:
		_next()

func _next() -> void:
	if queue.is_empty():
		box.visible = false
		get_tree().paused = false
		return
	var key: String = queue.pop_front()
	title.text = TIPS[key][0]
	body.text = TIPS[key][1]
	box.visible = true
	box.reset_size()
	box.position = (get_viewport().get_visible_rect().size - box.size) / 2.0
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not box.visible:
		return
	var go: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER])
	if go:
		get_viewport().set_input_as_handled()
		_next()
