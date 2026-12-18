# Torch 2 (Maze)

A pixel-art maze game. You carry a torch into the wood behind the village of Wick, light five pillars to open the gate and walk out. Bob, a big blue blob, hunts you through the paths, and he learns the checkpoints you visit so he can guess where you will go next.

[Bob's prediction charts and replay method](docs/portfolio/README.md) explain how the game scores predictions against recorded moves.

## Play it (Windows)

1. Download `TORCH-Windows.zip` from the [latest release](https://github.com/AspiringCode/TORCH/releases/latest).
2. Extract the whole ZIP (right-click, Extract All).
3. Double-click `TORCH.exe`. It is one self-contained file and needs no install.

Needs Windows 10/11 64-bit and a Vulkan-capable graphics card. The exe is not code-signed, so Windows SmartScreen may warn you: click More info, then Run anyway. The release page lists the SHA-256 of the ZIP.

On a new game, press PLAY, then SKIP to jump past the intro. Walk north up the road and press W at "W INTO THE WOOD". At the campfire pick MAZE, NEW CAVE, DAILY CAVE or PLAY AS BOB, then click ENTER THE WOOD.

## Controls

| Input | Action |
| --- | --- |
| Arrow keys | Move |
| Shift (hold) | Run (uses the stamina bar) |
| W | Interact: light a pillar, talk, read signs, enter the wood |
| E | Swing the sword |
| Z, X, C, S, D, F | Use an item: stun, boost, freeze, decoy, cloak, arrows (only if you hold that item) |
| T | Show or hide the checkpoint table |
| N | Show or hide your explored map |
| Enter or Space | Advance dialogue, intro pages and tip cards |
| Esc | Quit immediately, with no confirmation |

The on-screen buttons (stick, interact, run, sword, items, TABLE, MAP, X to quit, gear for volume) also work with the mouse.

## Developer and debug shortcuts

These are built into the game and work in the Windows release too. They are plain key handlers, not gated behind a debug build.

| Key | What it does | Condition |
| --- | --- | --- |
| 1 | Original maze, normal run | Only inside a run (the maze scene); restarts the run |
| 2 | A new random cave | Same |
| 3 | Today's daily cave (same cave for everyone on a date) | Same |
| 4 | Play as Bob: hunt an invisible torchbearer in the original maze | Same |
| F3 | Toggle Bob's debug overlay: red line is the route Bob is following, cyan line and dots are the route he predicts you will take | Drawn only while Bob has a route, so nothing shows until he is on the move near you |
| M | Toggle the full debug map: every checkpoint, Bob as a red dot, the exit | Inside a run |
| T | Checkpoint table: what Bob has learned and where he is | Inside a run |

Use the number keys on the main row, not the numpad. Tip cards and dialogue pause the game and swallow other keys; dismiss them with Enter first.

## Saves and data

Progress and Bob's memory are saved in `%APPDATA%\Godot\app_userdata\Torch 2 (Maze)\`. Delete `bob_save.json` and `bob_memory.json` there to start over. The game also writes `player_data.csv` and `gru_test_data.csv` there, a log of the checkpoints you visit; the charts in `docs/portfolio` are built from the same kind of log. Nothing is sent anywhere.

## Build from source

Open `project.godot` in **Godot 4.8**. The project was made in 4.3, and a few fixes were needed for 4.8:

- the joystick addon's class is now `TouchJoystick` (4.8 has its own `VirtualJoystick`);
- the Dialogue Manager editor plugin uses the 4.8 `_parse_file` signature, so that plugin no longer loads in 4.3;
- `data_logger.gd` creates `gru_test_data.csv` when it is missing. Before, a fresh install crashed the release build on entering the maze.

To export the Windows build, install the Godot 4.8 export templates and run the `Windows Desktop` preset (it writes `build/TORCH.exe` with the data embedded).

## AI disclosure

I used AI assistance during development. The commit history marks AI-written changes to the story, ending artwork, mobile controls and other parts of the game. I also used Codex and Antigravity to review playthroughs.
