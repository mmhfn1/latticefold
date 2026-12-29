# Certified folding

## Proving, rather than estimating, how good a predicted fold is

**Project brief · 29 December 2026 · written for a reader with a biology background, no computing assumed**

---

## The one-sentence version

For a simplified model protein, this project returns the best-folded conformation it can find **together with a mathematical proof that no conformation exists which is more than X better** — a guarantee, not a confidence score.

---

## Why this is not what AlphaFold does

This is the first objection, so it goes first.

AlphaFold 2 and 3, RoseTTAFold and ESMFold predict the structure of a real protein from its sequence, and for single chains they do it very well. Each returns a **confidence estimate** — pLDDT, PAE — which is a *learned prediction of its own likely accuracy*. It is trained, empirical, and usually reliable. It is not a guarantee. A high pLDDT means "structures that looked like this were accurate in the past". Nothing forbids it from being confidently wrong, and on novel folds it sometimes is.

This project answers a different question:

| | AlphaFold-type predictors | This project |
|---|---|---|
| Question asked | What is the structure of this real protein? | For this stated energy model, what is the lowest-energy conformation, and how certain is that? |
| Output | Coordinates plus a confidence score | A conformation plus a **proven bound** |
| Guarantee | None. The score is an estimate | Machine-checked. The bound is a theorem |
| Protein realism | High | Low. A deliberately simplified model |
| Already solved? | Largely, for single chains | No |

**There is no competition between them.** They are not solving the same problem, and this project is not an attempt to beat AlphaFold — that would not be winnable, and the plan says so explicitly. The trade is deliberate: accept a much cruder protein model, and in exchange get certainty of a kind no current predictor offers.

---

## The biology this rests on

### Anfinsen: sequence determines structure
Anfinsen's experiments on ribonuclease A showed that a denatured protein can refold spontaneously to its native, active form with no external machinery. The thermodynamic hypothesis that followed — the native state is the thermodynamic minimum of free energy accessible under physiological conditions — is what makes "find the lowest-energy conformation" a biologically meaningful question rather than an arbitrary maths puzzle.

Caveats a reviewer will raise, all real: chaperone-assisted folding, kinetically trapped states, intrinsically disordered regions, amyloid, and proteins whose functional state is an ensemble rather than a single structure. The project targets the thermodynamic question and does not claim to address the kinetic one.

### Levinthal: why this is computationally hard
Levinthal's paradox: a 100-residue chain with only three conformations per residue has roughly 3¹⁰⁰ ≈ 5 × 10⁴⁷ possible conformations. Sampling them at 10¹³ per second would take vastly longer than the age of the universe, yet real proteins fold in milliseconds to seconds.

Biology resolves this with folding funnels — the energy landscape is biased, not flat, so the chain is guided downhill rather than searching blindly. **Computation does not get that for free.** An algorithm asked to *prove* that nothing is better still has to account for every conformation it did not examine. That accounting is the entire technical content of this project.

Counted directly for this brief: the number of self-avoiding chains on a square grid grows by about 2.64× per residue added, roughly 4.7× on a 3D grid. The first nine values are 4, 12, 36, 100, 284, 780, 2,172, 5,916, 16,268. This is Levinthal in miniature, and it is why the honest output is a bound rather than a claim of certainty.

### Hydrophobic collapse
Burying hydrophobic side chains away from water is a dominant driver of folding. The simplified model used here — the HP model (Dill) — keeps exactly that one force and discards the rest: every residue is labelled either **H** (hydrophobic) or **P** (polar), the chain occupies a grid, and energy counts how many H residues end up adjacent without being neighbours in the chain. Crude, deliberately, and a workhorse of the theory literature for forty years.

The project does not stay there. Real parameters — the full 20-residue contact energies, measured helix and sheet propensities, charge, side-chain volume, pH, temperature, ionic strength — are layered in afterwards as an exact integer energy table. But H/P is the starting point where the proofs are tractable.

---

## Why a simplified model, defended properly

The objection: *a grid protein is not a protein.* Correct, and the brief does not pretend otherwise.

The defence is the standard one for model systems. *E. coli* is not a human; a knockout mouse is not a patient. They are used because they are tractable, manipulable, and support conclusions that generalise as principles rather than as measurements. The lattice protein is that kind of model organism for folding: it is the simplest system in which the question *"is this really the lowest-energy state?"* can be answered exactly rather than approximately.

Three things the lattice keeps: the chain cannot pass through itself, burying hydrophobic residues is favourable, and the number of possible shapes explodes combinatorially. Three things it loses: continuous backbone torsion angles (φ, ψ, ω collapse to a few discrete turns), side-chain geometry, and explicit solvent.

**Decision taken and fixed: lattice only.** There will be no all-atom refinement stage at any point. The reason is not aesthetic — proof requires a finite set of possibilities to reason over, and continuous space has uncountably many. Adding an all-atom stage would mean the final deliverable was the one part carrying no proof, which defeats the point. Consequently: no atomic coordinates, no RMSD or TM-score comparisons, no like-for-like benchmarking against AlphaFold.

---

## What "proof" means here

This is the part most likely to be misread, so it is stated bluntly.

The proofs are checked by **Lean 4**, a proof assistant: software that verifies mathematical arguments step by step and rejects anything that does not follow. It is used in mainstream mathematics — the Liquid Tensor Experiment, parts of the classification of finite simple groups — and in verifying safety-critical software.

This project does not start from nothing. A Lean 4 library for exactly this model already exists and is actively maintained — [Ptyche](https://github.com/bjoernkjoshanssen/ptyche), "Dill's hydrophobic-polar protein folding model in Lean 4", last updated six weeks ago, around 136 KB of Lean including a verified backtracking algorithm, with **no unproved steps anywhere in it**. It is Apache-2.0 licensed, so it can be built on with attribution. The work here extends it to real energy tables and tighter bounds rather than reproving it.

What Lean will establish:

1. The energy of this conformation is exactly E. *Arithmetic, verified.*
2. This conformation is physically legal in the model — the chain does not cross itself.
3. **No conformation in this model has energy below B.** *The hard one, and the point of the exercise.*

Therefore the answer is at most **E − B** away from perfect. When E = B, it is provably optimal.

What Lean will **not** establish, and no amount of work will change this:

- That the energy model matches real physics. The proof is relative to a stated table of values. Change the table and the theorem is about a different model.
- That a real protein adopts this conformation.
- That the machine learning component is "correct". It checks each answer, never the model that produced it.

Every result will be reported in the form **"lowest energy under table T and rule set R"**, with T and R named. A result quoted without its table is meaningless, and the plan treats dropping that qualifier as a reporting error.

---

## How the gap gets closed

Two independent levers, and most people only think about the first:

```
          E = best energy actually found      (push DOWN: better searching)
          B = proven bound on what exists     (push UP:   better reasoning)
   E - B  = how far from perfect we might be
```

**Pushing E down — the search.** The literature's current best for this model is replica-exchange Monte Carlo using "pull moves": several simulated copies of the protein run at different temperatures simultaneously, hot copies escaping energy barriers, cold ones refining, with copies periodically swapping. The physical intuition is familiar — it is simulated annealing with the temperature ladder run in parallel, and it produces a Boltzmann-correct ensemble rather than just a single best answer.

**Pushing B up — the bound.** Counter-intuitively, this is where most of the remaining gap usually lives. The naive approach, implemented here as a baseline, stalls at around 24 residues. The established alternative (CPSP, Backofen and Will) inverts the problem: rather than searching conformations, it searches **hydrophobic cores** — optimal packings of the buried residues as bare geometric point sets, computed once and independent of any particular sequence. Given an optimal core, threading a sequence through it is a comparatively small problem, and any solution is provably optimal. Biologically this is satisfying: it formalises "the hydrophobic core forms first, the rest accommodates it".

### One caveat the project refuses to hide

Folding each segment to its own best local shape and then packing those shapes together **does not always give the true global minimum.** Sometimes a helix must sit in a strained, locally suboptimal conformation so that the protein as a whole packs better. This is a genuine physical phenomenon, not an artefact.

Most prediction methods quietly absorb this error. This project measures it: that is precisely what the number **E − B** reports.

---

## Parameters, and which ones actually matter

Four categories go into the energy function:

| Category | Examples | How it enters the model |
|---|---|---|
| **Primary sequence** | residue identity, hydrophobicity, charge, side-chain volume, pKa | per-residue weights |
| **Structural** | φ, ψ, ω torsions; bond geometry; steric clash | torsions become a few discrete turn types; clash becomes self-avoidance |
| **Environmental** | temperature, pH, ionic strength, dielectric | selects which energy table is used |
| **Interaction** | H-bonds, electrostatics, van der Waals, solvation, disulfides | the energy table itself |

Thermodynamics enters as ΔG = ΔH − TΔS. One modelling point worth flagging: **entropy is charged per structural unit, not per residue.** An α-helix pays its conformational entropy cost once for the whole run, not once per residue in it, so the energy sum runs over units — helix, strand, loop — plus the contacts between them.

**Which parameters matter most is treated as a result to be measured, not a fact to be cited.** The published literature does not agree: one ablation study ranks solvent accessibility first; another finds evolutionary conservation carries roughly twice the weight of stability terms; a 2026 study ranks network-topology features above the classic hydrophobic-core features. Different datasets, different targets, no transfer. The plan therefore ablates each parameter on this project's own task and reports importance **split by protein class** — chain length, hydrophobic fraction, soluble versus membrane — because a single global ranking is almost certainly the wrong object to look for.

---

## Data

All thermodynamic values are collected and checked **before any experiment runs**, each stored with its uncertainty, units, temperature and source:

Every source below was probed directly on 29 December 2026; status is as found on that date.

- **ThermoMutDB** — measured ΔG, ΔH, ΔS. Live, but it has moved from Melbourne to the University of Queensland; the old hostname survives only as an alias and fails over HTTPS. Full dataset downloads as a single 17 MB JSON file.
- **ProThermDB** — ~31,500 stability measurements. Site live at IIT Madras, but the dataset sits behind a request form asking for name, email, designation and organisation, so it has to be requested by hand.
- **PDB** — live, direct download confirmed.
- **Miyazawa–Jernigan** contact energies — no machine-readable copy found. The 1996 *J. Mol. Biol.* paper is available as a PDF; the matrix will have to be transcribed and checked, or an AAindex entry verified.
- **Pace & Scholtz** helix propensities (alanine 0 kcal/mol, glycine ~1 kcal/mol less favourable; reported error ~0.05 kcal/mol) — these figures are **second-hand and unverified**: the PMC article returns a bot-check page rather than the text.
- **β-sheet propensities** — note that **two different scales exist and are not interchangeable.** Minor & Kim (1994, *Nature* 367:660–663) measured theirs in the protein G B1 domain; Kim & Berg (1993, *Nature* 362:267–270) used a zinc-finger host. The Minor & Kim scale spans ~2 kcal/mol excluding proline. Whichever is used must be named in every result, as with the contact table. *An earlier draft of this brief conflated the two.*
- PDB structures for evaluation

Two controls worth naming:

- **Consistency check.** Any record carrying ΔG, ΔH and ΔS is tested against ΔG = ΔH − TΔS. Records disagreeing beyond their stated error are **excluded and listed**, never quietly corrected.
- **Split by sequence similarity, not at random.** Randomly dividing proteins into training and test sets puts homologues on both sides, and the resulting performance figures are inflated. This is the most common way work of this kind deceives itself.

---

## Validation against real proteins

Since no atomic coordinates are produced, the usual metrics (RMSD, TM-score, GDT-TS, lDDT) are unavailable. The coordinate-free tests that remain:

- **Contact-map overlap** — do the residue pairs brought together on the lattice correspond to pairs genuinely in contact in the crystal or cryo-EM structure?
- **Secondary-structure agreement** against DSSP assignments.
- **The falsification test.** Take the real structure's own contact map, project it onto the lattice, and score it under the same energy table. *If the real protein scores better than the conformation proved optimal, the energy model is demonstrably wrong — and the proof states by exactly how much.*

That last test is the real payoff of insisting on proofs. A predictor reporting a confidence score cannot be caught out this way; one reporting a bound can be, cleanly and quantitatively. Being able to falsify your own energy function is worth more than another point of accuracy.

---

## Honest limitations

- The protein model is crude. Conclusions are principles, not structures.
- Proofs are relative to a stated energy table. They say nothing about physics beyond it.
- Finding the optimal conformation in these models is NP-complete. No method escapes that in general; the aim is tight bounds on real instances, not a complexity breakthrough.
- Several key references date from 2009 or earlier; some software may no longer build and some data may no longer download. Verification of this is the first task, and the plan changes if they are gone.
- Benchmark energies quoted across the literature use different move sets and computational budgets and are **not** directly comparable.
- Machine-learning training is currently blocked on a hardware fault on the development machine.

## Status

Plan locked. No project code written yet. Sources were verified on 29 December 2026: nothing is dead, but ProThermDB needs a request form submitted by hand, and two reference figures (Miyazawa–Jernigan, Pace & Scholtz) are not yet confirmed against the primary papers. Next step is confirming that the existing Lean library compiles locally before anything is built on top of it.

---

*Quantitative figures labelled as counted or measured were produced on a single CPU core on 29 December 2026 and are prototype measurements, not machine-checked proofs. Figures attributed to the literature are drawn from search results pending retrieval of the primary papers.*
