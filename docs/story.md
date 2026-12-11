# The story of Torch

The one place the premise is written down. The intro, Nan Tuller, the sage, the signs,
the house pages and the endings all follow it; change it here first.

## The premise

For a hundred years the torch of Wick burned on a pillar in the village square, and the
wood to the north kept to its side of the road. Nine years ago eleven-year-old **Mara
Pell** ran into the trees after her goat, Pip, without a lamp. That night the torch flared
bright as noon: it had seen where she went, and it called for her brother **Bob Pell**,
fourteen, until he lifted it off its pillar and carried it in after her. Neither came back.

Without its torch Wick fell into a dusk that never lifts. Families left. Two men, **Holt**
the mason and **the captain**, went in after the boy with lanterns and were not seen
again. **Nan Tuller** stayed. Her son **Jory** took his family across the water.

## Why you go in

The player is a stranger to Wick. Your friends swore there were doubloons in the wood
behind it and dared you to fetch some, so you got up before dawn, put on your bag, packed
a lunch and only just caught the last boat over the water. On the jetty a notice says
somebody in Wick wants a torchbearer. Nan wants her town's torch back; you want the
doubloons. (The jetty notice still mentions the Fen: left as it is on purpose,
Pragyan 2026-12-11.)

## What the wood is

The wood keeps whatever light is carried into it. Its stones, the pillars, can be lit;
each lit one heals you, but it also *tells* the wood where you are. And the wood always
has one keeper: whoever's light goes out in there becomes the thing that hunts the
paths, blind, following every trace of light that has passed.

The keeper before Bob is the creature his diary describes: a person once, with one boot
still on. On the ninth day Bob's torch went out. The old keeper lay down and did not get
up, and Bob took its place. He is a **blob**: a great soft blue slime, slow, nearly blind,
and smiling. He never stops smiling. He does not put torches out. His trail can be called
slime.

**Never call him a snail.** People who are not naming him call him "a great blue blob
that never stops smiling". He should look friendly, not unsettling, in the art and in the
words (Pragyan, 2026-12-11; this replaces "a dark, mysterious creature with an unending
smile").

As a boy Bob drew a comic, *The Brave Band*: a knight (Sir Reynald), a gnome (Glimwick),
a centaur (Theros), a stone golem and a skeleton knight guarding a boy with a torch. The
wood makes his stories real. Whoever comes in after him turns into one of them: Holt the
mason is the golem, the captain is the skeleton, and the knight, gnome and centaur in the
wood were people too. Anyone Bob catches is somebody out of his story for a while, then
wakes at the edge of the wood as themself. Some part of him is still looking for his
sister.

## How it can end

- **Escaped**: five lit pillars open the gate and you walk out with your torch and a bag
  of doubloons. The light comes home to the square, and a family moves back.
- **Slain**: kill both shrine wardens and Bob can be hurt. You can kill him. Wick gets its
  light, and loses its boy: Mara stays in the wood to bury him, and Nan says so
  (`global.slain`, the `slain()` branch in `tuller.dialogue`).
- **Led**: with the square full, Nan asks you to go back in, leave the wardens be, wait
  at the gate and give him your torch. He follows the light out. Mara is waiting by the
  gate; she has been, all along.
- **Caught**: you freeze and turn into one of his story characters (`story_change.tscn`),
  then wake at the edge of the wood and try again.

## How it is told

- **The intro** (six panels, on a new game): the torch in its square, Mara and the goat,
  the torch calling Bob, nine years of dusk, the blob in the wood, and you on the last
  boat for the doubloons.
- **The notice** is pinned at the jetty. **Nan** fills in what the intro leaves out and
  changes what she says as the square fills.
- **The signs** in the wood are short on purpose. They are things people scratched on
  boards while being hunted.
- **The houses** hold the long pieces: Mara's note, Jory's unsent letter, the smith's
  confession, three pages of Bob's diary, the mason's ledger.
- **Bob's old house** is the easter egg: walk east along Wick's road, through the trees
  you can walk through, to a clearing. The comic is on the table inside.
- **The sage** at the campfire gives one piece of hard-won advice per visit.

Write in full sentences with punctuation, in the dialogue font
(`Art/Game Icons/superstar_memesbruh03.ttf`). The arcade font has no punctuation and is
for titles and the HUD only.

## Where to edit it in Godot

Every screen is a scene you can open and arrange, and every line of text is either a
node's text or a field in the Inspector of the scene that shows it.

| What | Open | Where |
| --- | --- | --- |
| Intro pages | `intro.tscn` | root, Pages (pictures are `Art/story/panel_N.png`) |
| Jetty notice, plaque, Wick's prompts | `Scenes/town.tscn` | root, Notice / Plaque / Words |
| Nan, Mara, the wood's people, house pages, shrines | `dialogue/**/*.dialogue` | the Dialogue tab |
| Talk balloon look | `ui/balloon.tscn`, `ui/talk_theme.tres` | |
| Sign and notice card | `sign_card.tscn` | the board is `ui/board.tres` |
| Signs in the wood, the gnome's prices, house prompts | `bob_story.tscn` | root |
| Tutorial tips | `bob_tutor.tscn` | root, Tips (key, title, body) |
| Sage's lessons, shop prices, campfire board | `campfire.tscn` | root; run buttons keep map, mode and description as metadata |
| Zone names, rules, wardens, chest lines | `bob_zones.tscn` | root |
| Item lines | `bob_field.tscn` | root |
| HUD (pillar count, table, banner) | `bob_hud.tscn` | |
| Pillar, gate and Bob lines in a run | `snail_maze_algorithm.tscn`, `decision_pillar.gd`, `Scenes/switch_to.gd` | Inspector on the node |
| Sight ring colours | `bob_ring.tscn` | root |
| End-of-run lines | `Scripts/global.tscn` (the autoload) | End of run |
| Ending titles | `win_game!!.tscn` | root, Titles |
| How Bob found you | `Scenes/game_over.tscn` | HowBobFoundYou |
| Bob's old house (prompts, room light) | `Scenes/town.tscn` | BobsHouse (script `bob_house.gd`); the trees you walk through are HiddenTrees |
| The comic's pages and captions | `comic.tscn` | root, Pages / Captions (cover is `Art/story/comic_cover.png`) |
| Caught: freeze and turn into a story character | `story_change.tscn` | root, Looks / Ice / times |
| Shaders (intro shade, red danger edge, zone mist) | `ui/shaders/` | |
