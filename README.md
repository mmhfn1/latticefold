# latticefold

Lowest-energy conformations of lattice proteins, with optimality bounds checked in Lean 4.

Given a sequence and an energy table, the aim is to return the best conformation found (energy *E*) and a proved lower bound (*B*) on the energy of every conformation in the model. The answer is then at most *E − B* from optimal, and optimal when *E = B*.

**Current state.** The optima of the four benchmark chains below are proved in Lean 4. The proofs for 10, 14 and 20 residues are checked entirely by the Lean kernel. The proof for 24 residues also relies on the Lean compiler.

## Model

A conformation is a self-avoiding walk on a lattice, one residue per site. Two residues are in contact when they occupy adjacent sites but are not neighbours in the chain. In the hydrophobic-polar (HP) model [1], each H-H contact contributes −1 to the energy. The tables below give the number of contacts, so higher is better.

## Runs

### 1. Exact optima on the square lattice

29 December 2026, Python 3.14, one CPU core.

| Chain | Length | Parity bound | Optimum | Nodes to exclude better | Seconds |
|---|---|---|---|---|---|
| `HPPHPPHPPH` | 10 | 5 | 4 | 184 | 0.0 |
| `HPHPPHHPHPPHPH` | 14 | 7 | 6 | 1,686 | 0.0 |
| `HPHPPHHPHPPHPHHPPHPH` | 20 | 11 | 9 | 73,919 | 2.3 |
| `HHPPHPPHPPHPPHPPHPPHPPHH` | 24 | 11 | 9 | 2,243,105 | 39.1 |

Node counts cover the final search only, the one that shows no conformation scores higher. Seconds cover the whole run.

```
python runs/hp2d.py          # reproduces the table, about a minute
python runs/hp2d.py check    # compares the search with exhaustive enumeration
```

The check reproduces the number of self-avoiding walks of 1 to 9 steps (4, 12, 36, 100, 284, 780, 2172, 5916, 16268). It also confirms that search and enumeration agree on every H/P chain of 3 to 8 residues.

### 2. Existing Lean formalisation

29 December 2026, [Ptyche](https://github.com/bjoernkjoshanssen/ptyche) [2] at commit `1e64465`, Lean 4.35.0 with Mathlib.

| Check | Result |
|---|---|
| Default build | succeeds |
| `HydrophobicPolarModelBacktracking`, not part of the default build | succeeds |
| Axioms of the five theorems in `runs/ptyche_axioms.lean` | `propext`, `Classical.choice`, `Quot.sound` only |

Ptyche proves that its backtracking search counts exactly the conformations reaching a given score. Its general theorem allows pruning on any condition that every partial conformation inherits from its extensions. The HP version uses self-avoidance as that condition and tests the score only on complete conformations. It contains no score bound to prune on, which is what keeps the node counts above small. Run 3 proves such a bound, with its own search.

### 3. Optima certified in Lean

29 December 2026, Lean 4.35.0, no Mathlib. For each chain Lean checks that a stated conformation reaches the optimum and that no conformation exceeds it.

| Length | Certified optimum | Checked by | Axioms beyond Lean's standard three | Seconds |
|---|---|---|---|---|
| 10 | 4 | kernel | none | 1 |
| 14 | 6 | kernel | none | 1 |
| 20 | 9 | kernel | none | 34 |
| 24 | 9 | kernel and `native_decide` | one, trusting the compiled search | 32 |

The standard three are `propext`, `Classical.choice` and `Quot.sound`. Lengths 10 and 14 were timed together. Length 20 needs about 5 GB of memory.

| File | Content |
|---|---|
| `Latticefold/Model.lean` | Definitions of conformation, contact, score and optimum |
| `Latticefold/Parity.lean` | The parity bound |
| `Latticefold/Search.lean` | The pruned search, `score_le_of_noneAbove` (the search is safe) and `score_le_capacity` (the parity bound for every conformation) |
| `Latticefold/Short.lean`, `Length20.lean`, `Length24.lean` | The certificates |
| `Latticefold/Tests.lean` | False claims that must be rejected |

```
lake build     # checks everything
```

The parity bound holds for chains of any length. The search theorem covers chains of up to 30 residues, the limit of its 64 × 64 grid encoding. The definitions are independent of Ptyche, and equivalence with Ptyche's definitions has not been proved.

## Method

**Parity bound.** On the square and cubic lattices, adjacent sites have opposite parity, so every contact joins an even-numbered residue to an odd-numbered one. An interior residue has at most two free neighbours on the square lattice and a terminal residue at most three. Summing over H residues of each parity and taking the smaller total bounds the number of contacts. The face-centred cubic (FCC) lattice is not bipartite, so this argument does not apply there.

**Pruning.** A partial conformation is abandoned when its score plus an upper bound on the contacts still possible cannot exceed the target. The search is correct only if that bound never underestimates what is still possible. The Lean search uses three bounds: the capacity left for each parity after sites lost to P residues, and the current score plus the most the remaining residues can add.

**Hydrophobic cores.** For the cubic and FCC lattices, CPSP [3] finds provably optimal HP structures by threading the sequence through precomputed optimal H-cores. It is the reference method for longer chains.

**Heuristic search.** Replica-exchange Monte Carlo with pull moves [4] will supply *E* where exact search is out of reach. The original pull-move set [5] is not fully reversible, so the corrected set [6] is required for unbiased sampling.

## Next runs

1. Compare replica exchange with particle swarm, genetic and greedy searches at equal budgets.
2. Replace the HP energies with a 20-residue integer contact table.
3. Move to the cubic lattice, then FCC.

A summary for readers with a biology background is in [PEER.md](PEER.md).

## References

1. Dill, K. A. Theory for the folding and stability of globular proteins. *Biochemistry* 24, 1501–1509 (1985). [doi:10.1021/bi00327a032](https://doi.org/10.1021/bi00327a032)
2. Kjos-Hanssen, B. Ptyche: Dill's hydrophobic-polar protein folding model in Lean 4. [github.com/bjoernkjoshanssen/ptyche](https://github.com/bjoernkjoshanssen/ptyche)
3. Mann, M., Will, S. & Backofen, R. CPSP-tools – Exact and complete algorithms for high-throughput 3D lattice protein studies. *BMC Bioinformatics* 9, 230 (2008). [doi:10.1186/1471-2105-9-230](https://doi.org/10.1186/1471-2105-9-230)
4. Thachuk, C., Shmygelska, A. & Hoos, H. H. A replica exchange Monte Carlo algorithm for protein folding in the HP model. *BMC Bioinformatics* 8, 342 (2007). [doi:10.1186/1471-2105-8-342](https://doi.org/10.1186/1471-2105-8-342)
5. Lesh, N., Mitzenmacher, M. & Whitesides, S. A complete and effective move set for simplified protein folding. RECOMB (2003). [MERL TR2003-03](https://www.merl.com/publications/docs/TR2003-03.pdf)
6. Györffy, D., Závodszky, P. & Szilágyi, A. "Pull moves" for rectangular lattice polymer models are not fully reversible. (2012). [doi:10.1109/TCBB.2012.129](https://doi.org/10.1109/TCBB.2012.129)

## Licence

Apache-2.0.
