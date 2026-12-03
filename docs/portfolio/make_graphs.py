from collections import defaultdict

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

from bob_replay import HERE, load_moves, neighbours, replay

BLUE, GRAY, INK2, GRID, AXIS = "#257de0", "#9a9a9a", "#666666", "#e7e7e7", "#c2c2c2"
WINDOW = 50

plt.rcParams.update({
    "font.family": ["Segoe UI", "DejaVu Sans"], "font.size": 12, "text.color": "#191919",
    "axes.edgecolor": AXIS, "axes.labelcolor": INK2, "axes.labelsize": 12.5, "xtick.color": INK2, "ytick.color": INK2,
    "axes.spines.top": False, "axes.spines.right": False, "axes.grid": True, "grid.color": GRID,
    "grid.linewidth": 0.8, "axes.axisbelow": True, "figure.dpi": 200, "savefig.bbox": "tight",
    "legend.frameon": False,
})


def pct(ax, axis="y"):
    fmt = matplotlib.ticker.PercentFormatter(1.0, decimals=0)
    (ax.yaxis if axis == "y" else ax.xaxis).set_major_formatter(fmt)


def save(fig, ax, title, name):
    bb = fig.get_tightbbox()
    fig.suptitle(title, x=(bb.x0 + bb.x1) / 2 / fig.get_figwidth(), fontsize=19, fontweight="bold")
    fig.savefig(HERE / name)


def rolling(x):
    return np.convolve(x, np.ones(WINDOW) / WINDOW, mode="valid")


moves = load_moves()
prior = neighbours(moves)
bob = replay(moves, prior)
habit = replay(moves, prior, second_order=False)
hits = np.array([h for h, _ in bob])
sure = np.array([s for _, s in bob])
chance = np.array([1.0 / len(prior[m[2]]) for m in moves])
runs = np.array([m[0] for m in moves])
n = len(moves)
stats = {}

fig, ax = plt.subplots(figsize=(9, 4.8))
x = np.arange(WINDOW, n + 1)
ax.plot(x, rolling(hits), color=BLUE, lw=2.2, label="Bob")
ax.plot(x, rolling(chance), "--", color=GRAY, lw=2, label="Random guessing")
ax.set_xlim(0, n + 5)
ax.set_ylim(0, 0.8)
pct(ax)
ax.set_xlabel("Player moves watched")
ax.set_ylabel(f"Accuracy (last {WINDOW} moves)")
ax.legend(loc="upper left", ncol=2)
save(fig, ax, "Bob's Accuracy vs Player Moves Watched", "1_bob_accuracy_over_time.png")
stats["overall"] = hits.mean()
stats["first_window"], stats["peak_window"], stats["last_window"] = rolling(hits)[0], rolling(hits).max(), rolling(hits)[-1]

fig, ax = plt.subplots(figsize=(9, 3.4))
rows = [("Random guessing", chance.mean(), GRAY),
        ("1-checkpoint memory", np.mean([h for h, _ in habit]), GRAY),
        ("Bob, 2-checkpoint memory", hits.mean(), BLUE)]
for i, (name, v, colour) in enumerate(rows):
    ax.barh(i, v, color=colour, height=0.55)
    ax.text(v + 0.008, i, f"{v:.0%}", va="center", fontsize=13, fontweight="bold" if colour == BLUE else None)
ax.set_yticks(range(len(rows)), [r[0] for r in rows])
ax.set_xlim(0, 0.5)
pct(ax, "x")
ax.grid(axis="y", visible=False)
ax.set_xlabel("Accuracy")
save(fig, ax, "Accuracy vs Prediction Method", "2_bob_vs_baselines.png")
stats.update(chance=chance.mean(), habit=rows[1][1])

games = [g for g in range(runs.max() + 1) if (runs == g).sum() >= 8]
fig, ax = plt.subplots(figsize=(9, 4.4))
acc = [hits[runs == g].mean() for g in games]
ax.bar(range(len(games)), acc, color=BLUE, width=0.7, label="Bob")
ax.scatter(range(len(games)), [chance[runs == g].mean() for g in games], marker="_", s=260, color="#191919", lw=2,
           label="Random guessing", zorder=3)
ax.set_xticks(range(len(games)), [str(i + 1) for i in range(len(games))], fontsize=10)
ax.set_ylim(0, 1)
pct(ax)
ax.grid(axis="x", visible=False)
ax.set_xlabel("Game")
ax.set_ylabel("Accuracy")
ax.legend(*[h[::-1] for h in ax.get_legend_handles_labels()], loc="upper left", ncol=2)
save(fig, ax, "Bob's Accuracy vs Game", "3_bob_accuracy_by_game.png")
stats["games_above_chance"] = sum(a > chance[runs == g].mean() for a, g in zip(acc, games)), len(games)

edges = np.array([0, 0.2, 0.35, 0.5, 0.65, 1.0])
fig, ax = plt.subplots(figsize=(6, 5.6))
ax.plot([0, 1], [0, 1], "--", color=GRAY, lw=1.5, label="Perfect calibration")
bx, by, bn = [], [], []
for lo, hi in zip(edges[:-1], edges[1:]):
    sel = (sure >= lo) & (sure < hi)
    if sel.sum() >= 10:
        bx.append(sure[sel].mean()); by.append(hits[sel].mean()); bn.append(int(sel.sum()))
ax.plot(bx, by, "-o", color=BLUE, lw=2, ms=8, markeredgecolor="white", markeredgewidth=2, label="Bob")
ax.set_xlim(0, 1); ax.set_ylim(0, 1)
pct(ax); pct(ax, "x")
ax.set_xlabel("Bob's confidence")
ax.set_ylabel("Accuracy")
ax.legend(loc="upper left")
save(fig, ax, "Accuracy vs Confidence", "4_bob_calibration.png")
stats["calibration (confidence, accuracy, moves)"] = [(round(a, 2), round(b, 2), k) for a, b, k in zip(bx, by, bn)]

by_node = defaultdict(list)
for (_, _, frm, _), h in zip(moves, hits):
    by_node[frm].append(h)
nodes = sorted((k for k, v in by_node.items() if len(v) >= 20), key=lambda k: -np.mean(by_node[k]))
fig, ax = plt.subplots(figsize=(9, 4.4))
ax.bar(range(len(nodes)), [np.mean(by_node[k]) for k in nodes], color=BLUE, width=0.7, label="Bob")
ax.scatter(range(len(nodes)), [1 / len(prior[k]) for k in nodes], marker="_", s=260, color="#191919", lw=2,
           label="Random guessing", zorder=3)
ax.set_xticks(range(len(nodes)), [f"#{k}" for k in nodes], fontsize=10)
ax.set_ylim(0, 1)
pct(ax)
ax.grid(axis="x", visible=False)
ax.set_xlabel("Checkpoint")
ax.set_ylabel("Accuracy")
ax.legend(*[h[::-1] for h in ax.get_legend_handles_labels()], loc="upper right", ncol=2)
save(fig, ax, "Bob's Accuracy vs Checkpoint", "5_bob_accuracy_by_checkpoint.png")
stats["checkpoints (id, accuracy, chance, times left)"] = [
    (k, round(float(np.mean(by_node[k])), 2), round(1 / len(prior[k]), 2), len(by_node[k])) for k in nodes]
stats["games (n, accuracy, chance, moves)"] = [
    (i + 1, round(float(a), 2), round(float(chance[runs == g].mean()), 2), int((runs == g).sum()))
    for i, (a, g) in enumerate(zip(acc, games))]

for k, v in stats.items():
    print(k, v)
