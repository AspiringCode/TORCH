import csv
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).parent
KAPPA0, ALPHA0, BETA0, FORGET = 1.0, 1.0, 0.05, 0.9


def load_moves():
    trails, prev = [], None
    with open(HERE / "player_moves.csv", newline="") as f:
        for row in csv.DictReader(f):
            seq = row["node_seq"].split(",")
            if prev is not None and seq[:2] == prev[1:]:
                trails[-1].append(seq[2])
            else:
                trails.append(list(seq))
            prev = seq
    moves = []
    for run, trail in enumerate(trails):
        walk = [n for i, n in enumerate(trail) if i == 0 or n != trail[i - 1]]
        moves += [(run, walk[i - 2] if i >= 2 else "", walk[i - 1], walk[i]) for i in range(1, len(walk))]
    return moves


class Brain:

    def __init__(self, prior, second_order=True, forget=FORGET):
        self.prior, self.second, self.forget, self.post = prior, second_order, forget, {}

    def _params(self, frm, to, came="", create=False):
        first = self.post.setdefault(frm, {}).setdefault(to, [self.prior[frm][to], KAPPA0, ALPHA0, BETA0])
        if not came or not self.second:
            return first
        key = came + ">" + frm
        if to not in self.post.get(key, {}):
            if not create:
                return first
            self.post.setdefault(key, {})[to] = [first[0], KAPPA0, ALPHA0, BETA0]
        return self.post[key][to]

    def _update(self, p, x):
        p[1] *= self.forget
        p[2] = ALPHA0 + (p[2] - ALPHA0) * self.forget
        p[3] = BETA0 + (p[3] - BETA0) * self.forget
        k1 = p[1] + 1.0
        p[3] += p[1] * (x - p[0]) ** 2 / (2.0 * k1)
        p[0] = (p[1] * p[0] + x) / k1
        p[1] = k1
        p[2] += 0.5

    def mean(self, frm, to, came=""):
        return self._params(frm, to, came)[0]

    def observe(self, frm, to, x, came=""):
        self._update(self._params(frm, to), x)
        if came and self.second:
            self._update(self._params(frm, to, came, True), x)


def replay(moves, prior, **kw):
    brain, out, last_run = Brain(prior, **kw), [], None
    for run, came, frm, to in moves:
        if run != last_run:
            came, last_run = "", run
        scores = {n: brain.mean(frm, n, came) for n in prior[frm]}
        best = max(scores.values())
        tied = [n for n, s in scores.items() if s == best]
        out.append((1.0 / len(tied) if to in tied else 0.0, best))
        for n in prior[frm]:
            brain.observe(frm, n, 1.0 if n == to else 0.0, came)
    return out


def neighbours(moves):
    seen = defaultdict(set)
    for _, _, frm, to in moves:
        seen[frm].add(to)
    return {f: {t: 1.0 / len(ts) for t in sorted(ts)} for f, ts in seen.items()}


if __name__ == "__main__":
    moves = load_moves()
    prior = neighbours(moves)
    bob = replay(moves, prior)
    chance = [1.0 / len(prior[m[2]]) for m in moves]
    b = Brain({"a": {"b": 0.5}})
    b.observe("a", "b", 1.0)
    assert abs(b.mean("a", "b") - 1.45 / 1.9) < 1e-9
    print(len(moves), "moves,", moves[-1][0] + 1, "runs")
    print("Bob", sum(h for h, _ in bob) / len(bob), "chance", sum(chance) / len(chance))
    print("avg choices", sum(len(v) for v in prior.values()) / len(prior), "self-loops", sum(f == t for _, _, f, t in moves))
    from collections import Counter
    print(sorted(Counter(m[0] for m in moves).items()))
