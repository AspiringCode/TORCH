# Bob's prediction accuracy: portfolio charts

Rebuild: `python docs/portfolio/make_graphs.py` (needs matplotlib and numpy).

## Headline numbers

| Metric | Value |
|---|---|
| Real player moves replayed | 636, across 34 games |
| Bob's overall accuracy at naming the next checkpoint | **40%** |
| Random guessing among the ways on | 16% (Bob is 2.5x better) |
| Same learner with only 1 checkpoint of memory | 28% |
| First 50 moves → best 50-move stretch | 15% → 64% |
| Games (8+ moves) where Bob beat chance | 24 of 27 |
| Most predictable checkpoint (#21, left 56 times) | 73% vs 11% chance |
| Last 50 moves | 22% (over half the late routes were new to him) |

## Charts

1. `1_bob_accuracy_over_time.png`: rolling 50-move accuracy, Bob's confidence, and chance.
2. `2_bob_vs_baselines.png`: Bob against random guessing and a one-checkpoint habit model.
3. `3_bob_accuracy_by_game.png`: accuracy in each game, with chance for that game.
4. `4_bob_calibration.png`: how sure Bob was against how often he was right. He is overconfident.
5. `5_bob_accuracy_by_checkpoint.png`: which junctions give players away.

## How it was measured

- **Data:** `player_moves.csv` is the game's own log (`user://gru_test_data.csv`, last written 26 Nov 2026), copied here unchanged. `bob_memory.json` is Bob's saved memory from the same date, kept for reference.
- **Model:** `bob_replay.py` is a line-for-line Python port of the learning half of `bob_brain.gd`: Normal-Gamma arms with 0.9 forgetting, plus second-order "came from" rows. Before each move Bob picks the next checkpoint he rates highest, then learns from the real move, the same way `onNodeVisited` updates him in the game. A tie between top picks counts as a fractional hit, so a coin-flip is never scored as a win.
- **What it leaves out:** in the game, `decidePath` also weighs the player's distance and heading. This replay scores only what Bob *learned*, not those live cues.
- **Two data fixes:**
  - The log's `label` column mostly repeats the current checkpoint instead of the next one, a bug in `data_logger.gd:73`. So moves are rebuilt from the `node_seq` trail, which overlaps row to row. A break in that overlap marks a new game.
  - Re-triggering the same checkpoint is not counted as a move.
- **Choices at each checkpoint:** the log uses different checkpoint numbers from `graph.json`, so the ways on from each checkpoint come from the moves players actually made (6.5 on average). Random guessing is scored over those same choices.
