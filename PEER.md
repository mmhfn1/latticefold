# Proving how good a predicted fold is

Summary for readers with a biology background. The runs and full references are in the [README](https://github.com/mmhfn1/latticefold).

## The question

For a simplified model protein with a stated energy table, what is the lowest-energy conformation, and can that be proved?

The project aims to return the best conformation found, with energy *E*, and a proved lower limit *B* that no conformation in the model can go below. The answer is then at most *E − B* from the best possible. If the two are equal, it is optimal.

## How this differs from structure prediction

AlphaFold and similar methods predict the structure of real proteins and attach a confidence score, such as pLDDT. That score is a learned estimate of accuracy. This project works on a much cruder protein, where a mathematical guarantee is possible.

| | Structure predictors | This project |
|---|---|---|
| Question | What does this protein look like? | What is the lowest-energy state of this model? |
| Output | Coordinates and a confidence score | A lattice conformation and a bound |
| Certainty | Estimated | Proved, for the stated model |
| Realism | High | Low |

## Biological basis

**Thermodynamic hypothesis.** Anfinsen's refolding work on ribonuclease A supports the view that the native state is the free-energy minimum under physiological conditions. That makes the lowest-energy state a meaningful target. Chaperone-dependent folding, kinetic traps, amyloid and disordered proteins fall outside this picture and outside this project.

**Levinthal's paradox.** With three conformations per residue, a 100-residue chain has about 5 × 10⁴⁷ conformations. Real proteins do not search them all, because the energy landscape guides them. A proof of optimality has no such shortcut: it has to rule out every alternative, so it must dismiss large groups of them at once.

**Hydrophobic collapse.** The starting point is Dill's HP model. Residues are hydrophobic (H) or polar (P), the chain sits on a grid, and each contact between non-consecutive H residues lowers the energy.

## What the model keeps and loses

It keeps chain connectivity, excluded volume, the benefit of burying hydrophobic residues, and the rapid growth in the number of conformations. It loses continuous backbone angles, side-chain geometry and explicit solvent. The results are therefore about the model and do not predict atomic structures.

## Results so far

For four chains on a two-dimensional grid, the best possible number of H-H contacts is now known and proved.

| Residues | Simple upper limit | Best possible |
|---|---|---|
| 10 | 5 | 4 |
| 14 | 7 | 6 |
| 20 | 11 | 9 |
| 24 | 11 | 9 |

Each result has two halves: a conformation that reaches the number, and a proof that no conformation exceeds it. Both are checked by Lean 4, software that verifies each step of a mathematical proof. For 10, 14 and 20 residues, only Lean's small core has to be trusted. For 24 residues, the search was run as ordinary software for speed, so that result also relies on Lean's compiler.

Provably optimal HP folds are already available from the CPSP method. The contribution here is that the proof itself is checked by Lean. The next aim is to extend it to energies for all 20 amino acids.

## Towards realistic energies

**Free energy.** ΔG = ΔH − TΔS. Contact energies derived from known structures, such as the Miyazawa–Jernigan table, are effective free energies that already include some solvent effects. Adding a separate solvation term could count those effects twice.

**Secondary structure.** In helix-coil theory, every residue that joins a helix pays a conformational entropy cost, partly repaid by hydrogen bonding. Starting a helix carries an additional cost, paid once. The energy model needs both a per-residue term and an initiation term.

**Local and global minima.** Packing segments that are each in their own best shape does not always give the best overall fold, because a strained segment can allow better packing. *E − B* sets an upper limit on the resulting error.

**β-sheet scales.** Minor and Kim (1994, *Nature* 367:660–663) measured propensities in the protein G B1 domain, and Kim and Berg (1993, *Nature* 362:267–270) in a zinc-finger peptide. They are not interchangeable.

## Comparison with real proteins

The model gives no atomic coordinates, so RMSD and TM-score do not apply. Two comparisons remain possible:

- **Contact maps.** How many of the native contacts appear in the lattice optimum?
- **Energy of the native fold.** Take the lattice conformation closest to the native structure and score it with the same table. It cannot score better than a proved optimum. If it scores much worse, the energy table or the lattice is at fault.

## Limits

- A proof holds for the stated energy table and lattice, not for the real protein.
- Finding the optimum is NP-hard in general, so long chains may only get a bound.
- No thermodynamic values from the literature have been entered yet.
