"""Exact optimum of the HP model on the square lattice, by branch and bound.

python runs/hp2d.py          runs the benchmark chains and prints the results table
python runs/hp2d.py check    compares the search with exhaustive enumeration
Scores are H-H contacts, so the energy is minus the score.
"""
import itertools
import sys
import time

STEPS = ((1, 0), (0, 1), (-1, 0), (0, -1))
CHAINS = ("HPPHPPHPPH", "HPHPPHHPHPPHPH", "HPHPPHHPHPPHPHHPPHPH", "HHPPHPPHPPHPPHPPHPPHPPHH")
WALKS = (4, 12, 36, 100, 284, 780, 2172, 5916, 16268)


def slots(chain, i):
    """Most contacts residue i can make: four neighbours less those taken by the chain."""
    return 0 if chain[i] != "H" else 3 if i in (0, len(chain) - 1) else 2


def parity_bound(chain):
    return min(sum(slots(chain, i) for i in range(p, len(chain), 2)) for p in (0, 1))


def contacts(chain, fold):
    """Score of a complete fold, computed independently of the search."""
    assert len(set(fold)) == len(fold) == len(chain)
    assert all(abs(a - c) + abs(b - d) == 1 for (a, b), (c, d) in zip(fold, fold[1:]))
    at = {p: i for i, p in enumerate(fold)}
    pairs = ((i, at.get((x + a, y + b), -1)) for (x, y), i in at.items() for a, b in STEPS)
    return sum(j > i + 1 and chain[i] == chain[j] == "H" for i, j in pairs)


def better_than(chain, k):
    """(a fold with more than k contacts, or None if there is none; nodes visited)."""
    n, at, nodes = len(chain), {(0, 0): 0, (1, 0): 1}, 0
    future = [[sum(slots(chain, j) for j in range(i, n) if j % 2 == p) for p in (0, 1)] for i in range(n + 1)]

    def extend(i, tip, score, turned):
        nonlocal nodes
        nodes += 1
        if score > k and i == n:
            return list(at)
        if i == n:
            return None
        # Every later contact joins an even and an odd residue, at least one of them not yet placed.
        # The estimate must never be too low, or a branch holding the optimum could be cut.
        room = list(future[i])
        for (x, y), j in at.items():
            if chain[j] == "H":
                room[j % 2] += sum((x + a, y + b) not in at for a, b in STEPS) - (j == i - 1)
        if score + min(*room, sum(future[i])) <= k:
            return None
        for a, b in STEPS:
            site = tip[0] + a, tip[1] + b
            if site in at or (b == -1 and not turned):  # mirror images are searched once
                continue
            near = (at.get((site[0] + c, site[1] + d), i - 1) for c, d in STEPS)
            gain = sum(j != i - 1 and chain[j] == "H" for j in near) if chain[i] == "H" else 0
            at[site] = i
            found = extend(i + 1, site, score + gain, turned or b != 0)
            del at[site]
            if found:
                return found
        return None

    return extend(2, (1, 0), 0, False), nodes


def optimum(chain):
    """(best score, a fold reaching it, nodes needed to exclude anything better)."""
    best, fold = -1, None
    while True:
        found, nodes = better_than(chain, best)
        if not found:
            return best, fold, nodes
        best, fold = contacts(chain, found), found


def walks(n):
    """All self-avoiding walks of n steps from the origin."""
    def grow(walk):
        if len(walk) == n + 1:
            yield walk
            return
        for a, b in STEPS:
            site = walk[-1][0] + a, walk[-1][1] + b
            if site not in walk:
                yield from grow(walk + [site])
    return grow([(0, 0)])


def check():
    assert tuple(sum(1 for _ in walks(n)) for n in range(1, 10)) == WALKS
    for n in range(3, 9):
        folds = list(walks(n - 1))
        for chain in map("".join, itertools.product("HP", repeat=n)):
            true = max(contacts(chain, f) for f in folds)
            best, fold, _ = optimum(chain)
            assert best == contacts(chain, fold) == true <= parity_bound(chain), chain
    print("walk counts match; search equals enumeration on every H/P chain of 3 to 8 residues")


def main():
    print("| Chain | Length | Parity bound | Optimum | Nodes to exclude better | Seconds |")
    print("|---|---|---|---|---|---|")
    for chain in CHAINS:
        start = time.perf_counter()
        best, fold, nodes = optimum(chain)
        print(f"| `{chain}` | {len(chain)} | {parity_bound(chain)} | {best} | {nodes:,} | {time.perf_counter() - start:.1f} |", flush=True)


if __name__ == "__main__":
    check() if sys.argv[1:] == ["check"] else main()
