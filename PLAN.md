# Certified folding: proven bounds on the lowest-energy conformation

## Context

The target, chosen 29 December 2026: **given a sequence and its conditions, return the best conformation found, plus a machine-checked proof that nothing beats it by more than X.** Not a pathway predictor, not another AlphaFold. The value is the proof, which nobody currently ships.

The attached document (*Protein Folding Prediction*, 9 pp.) describes an all-atom neural predictor. Its parameter taxonomy is adopted in full. Its architecture is not, for a reason given below.

### Decided: lattice only, no all-atom stage
Settled 29 December 2026. **Every result in this project is provable.** There is no all-atom refinement stage, at any phase.

This is a hard limit, not a preference. Lean proves optimality only over a finite, discrete set of shapes. All-atom folding is continuous: Lean could check the arithmetic of an energy sum, but could never prove "no other conformation is lower", because there are uncountably many of them. The chosen target — lowest-energy shape plus a proven bound — therefore requires a lattice. Bolting on an all-atom stage would mean the thing finally shipped was the one part carrying no proof, which defeats the purpose.

Progression: 2D → 3D cubic → face-centred cubic (FCC), which packs like real protein cores and is the lattice serious work uses.

**What this rules out, stated plainly so nobody is surprised later:** no atomic coordinates, no side-chain placement, no competing on RMSD or TM-score against experimental structures, no like-for-like comparison with AlphaFold. What is produced instead is a conformation on a lattice carrying a machine-checked bound on how far it can possibly be from optimal. The claim is the bound, not the coordinates.

---

## Lit review: what is already known

### Exact global optima already exist for the HP model — use them
The naive branch-and-bound in the previous draft settles about 20 residues. That is far behind the field. **CPSP** (Constraint-based Protein Structure Prediction, Backofen and Will) solves the 3D cubic and FCC HP model *exactly*, by precomputing **H-cores**: optimal packings of the hydrophobic residues as point sets, independent of sequence. Given an optimal core, threading the sequence through it is a constraint-satisfaction problem, and any solution is provably optimal. It also counts all optimal structures (degeneracy).

This reverses the architecture. **Do not** search conformations and hope to prune. Search *cores*, which are far fewer, then fit. This is the single biggest change to the plan, and it is how the E − B gap actually closes.

- [CPSP-tools](https://www.bioinf.uni-freiburg.de/subpage/software/cpsptools.html) · [source](https://github.com/BackofenLab/CPSP-tools) · [web server](http://cpsp.informatik.uni-freiburg.de/) · [CPSP-web-tools paper](https://academic.oup.com/bioinformatics/article/25/5/676/183386)
- **Checked 29 December 2026.** Repository live, not archived, last pushed 8 March 2023; web server still up. Licence is a permissive BSD/MIT-style grant — use, copy, modify, distribute and license for any purpose, provided copyright notices are retained — so reuse is fine, though GitHub does not auto-detect it. C++ with an autotools build (`configure`, `Makefile.am`), which on Windows means MSYS2 or WSL; **whether it compiles here is still unverified** and is the first thing to try.
- The README confirms more than the plan assumed: exact and complete prediction of **all** globally optimal *and* suboptimal structures, plus sequence design and neutral-network exploration, on cubic and FCC lattices, with side-chain models as well as backbone. Its "Motivation" paragraph is a copy-paste error about small regulatory RNAs and should be ignored.

### When exactness runs out, bound it rather than guess
Integer programming gives a **dual bound**: the LP relaxation yields a value no conformation can beat, so E − B is computable even when optimality is not proven. Cutting planes reportedly closed 94–100% of the integer/LP gap on the tested instances ([IP approach to lattice folding](https://www.researchgate.net/publication/253236183_Protein_Folding_on_Lattices_An_Integer_Programming_Approach)). The same bound-convergence pattern appears in exact side-chain placement via Lagrangian relaxation ([arXiv:1103.1503](https://arxiv.org/pdf/1103.1503)).

So the gap has two independent levers: push E down with better search, and push B up with better bounds. **Most of the remaining gap is usually bound weakness, not search weakness.** Parity counting, used in the previous draft, is the weakest bound available.

### Search: what actually wins, and why ACO does not
State of the art on standard HP benchmarks is **replica-exchange Monte Carlo with pull moves**, which outperformed PERM, GTabu and ACO-HPPFP-3 on most instances, 2D and 3D ([Thachuk, Shmygelska and Hoos 2007](https://bmcbioinformatics.biomedcentral.com/articles/10.1186/1471-2105-8-342)). PERM still wins on at least one sequence, so it is not a clean sweep.

**Why ant colony optimisation is weak on this problem** (asked directly):

1. **Credit assignment fails.** ACO lays pheromone on local decisions — "residue 14 turns left". But whether that turn is good depends on the whole fold, which does not exist yet when the decision is made. The same local move is excellent in one global shape and fatal in another, so the pheromone table averages over contradictory evidence and converges to mush.
2. **Dead ends.** Building a self-avoiding walk forward can paint itself into a corner with no legal next step. Construction methods waste a large fraction of effort on walks that cannot be completed, and need backtracking or repair bolted on.
3. **No transfer.** Pheromone is indexed by chain position, so a good motif discovered at residues 10–16 teaches the colony nothing about residues 40–46. The problem's structure is translation-invariant; the representation is not.
4. **The real work is non-local.** Pull moves relocate a whole segment while keeping the chain connected, escaping traps that no sequence of single-residue construction choices can. ACO-HPPFP-3 did include local search and still lost.
5. **REMC matches the physics.** Multiple temperatures run at once; hot replicas escape barriers, cold ones refine, and swaps obey detailed balance. The output is a Boltzmann-correct ensemble, not merely a best-found point — which matters because the document's Equation 3 is exactly that distribution.

**Particle swarm, which you suggested:** PSO is built for continuous spaces. A self-avoiding walk has no meaningful "velocity", so discrete encodings need repair operators that do most of the real work. Results are mixed: one 3D study beat earlier GAs, yet a variant was worse on 7 of 10 longer sequences; on a triangular lattice at length 48, a simple GA reached −32, a hybrid −41, PSO −40 ([IET Syst. Biol.](https://ietresearch.onlinelibrary.wiley.com/doi/10.1049/iet-syb.2015.0059)). Meanwhile a GA using ELP-pull moves reports the lowest known energies on ten 2D benchmarks of length 20–100. **Conclusion: the move set matters more than the metaheuristic wrapped around it.** PSO and GA are still built, as baselines, because the comparison should be ours and not borrowed.

**Known bug to avoid.** Pull moves were proven *complete* by Lesh, Mitzenmacher and Whitesides ([MERL TR2003-03](https://www.merl.com/publications/docs/TR2003-03.pdf)), but the reversibility proof was later shown flawed: 4 of 18 end pull moves in 2D and 8 of 25 in 3D are irreversible (Györffy, Závodszky and Szilágyi). Irreversible moves break detailed balance and silently corrupt any Boltzmann sampling. The corrected set must be used, and a detailed-balance test is in the verification list.

### TSP, which you also suggested
Folding is not a TSP: the TSP orders a fixed set of cities, folding chooses a path on an open grid with contact energies. The honest bridge is the **Hamiltonian walk** — a self-avoiding walk visiting every site, which models maximally compact folds and *is* a special case of TSP-style problems. So TSP machinery (Lin–Kernighan-style segment reversals, or a solver's branch-and-cut) is borrowable for the compact-fold case only. Worth one arm, not the backbone.

### Where the field is genuinely open
Single-chain structure prediction is largely settled by AlphaFold 2/3, RoseTTAFold and ESMFold, all named in the attached document. Competing there is not winnable at this scale. What remains open, and what this project sits in: **proven optimality for a stated energy model.** No predictor in that list reports a bound; they report confidence scores, which are learned estimates, not proofs. That is the niche.

---

## The maths

### Model
A conformation is a self-avoiding path on a lattice, one residue per site. Two residues are **in contact** when their sites are adjacent but they are not chain neighbours. Energy sums `pair(a,b)` over contacts, plus the local-unit terms below. Lower is better.

### Why search at all
Self-avoiding paths by number of steps, counted here 29 December 2026:

| steps | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| paths | 4 | 12 | 36 | 100 | 284 | 780 | 2,172 | 5,916 | 16,268 |

About 2.64× per step in 2D, roughly 4.7× in 3D cubic. At 60 residues that is ~10²⁵ in 2D. Optimal folding in these models is NP-complete, so no method escapes this in general; the aim is to prove tight bounds on real instances, not to beat complexity theory.

### The parity bound, explained
Colour the lattice like a chessboard. Every step changes colour, so **position in the chain fixes the colour** — even-numbered residues on one colour, odd on the other. Adjacent sites always differ in colour, so **every contact joins an even-numbered residue to an odd-numbered one**.

Count contact slots: an interior residue has 4 neighbouring sites (6 in 3D cubic) with two spent on its chain neighbours; an end residue spends only one. Summing free slots separately over even and odd positions, and taking the smaller total, caps the contact count with no search at all. For `HPHPPHHPHPPHPHHPPHPH` that is 11.

It is a true bound but a loose one, and loose bounds are where the E − B gap comes from.

### The pruning rule, explained
Build the conformation residue by residue. At each partial fold:

```
energy committed so far
  + the best the remaining residues could conceivably add
  >= the target already achieved
      -> abandon: no completion of this partial fold can win
```

Abandoning one branch at residue 10 of 20 discards every conformation that would have grown from it — millions at once. The optimistic estimate must never overstate what is achievable, or a true optimum is discarded; proving it never does is the main theorem. Measured here (Python prototype, one core, 29 December 2026):

| chain | parity bound | best found | branches to prove nothing better |
|---|---|---|---|
| 10 | 5 | 4 | 184 |
| 14 | 7 | 6 | 1,686 |
| 20 | 11 | 9 | 73,919 (0.3 s) |
| 24 | 11 | 9 or 10 | >1,500,000, unsettled |

Honest reading: **this is the weak baseline the H-core method replaces**, kept only to measure the improvement.

### Energy and the parameter categories
`ΔG = ΔH − T·ΔS`, with the document's four categories mapped onto the lattice:

| Category | On a lattice | Status |
|---|---|---|
| **Primary sequence** | residue identity per site; hydrophobicity, charge, side-chain volume, pKa, flexibility as per-residue weights | essential, direct |
| **Structural** | φ/ψ/ω collapse to the handful of discrete turn types a lattice allows; bond lengths and angles are fixed by the lattice; steric clash becomes self-avoidance | partly free, partly lost |
| **Environmental** | T enters through `−T·ΔS` and the Boltzmann weight; pH shifts charge states; ionic strength and dielectric scale the electrostatic term | enters as table selection per condition |
| **Interaction** | contact pair table, H-bond term for helix/sheet units, screened electrostatic term by charge and separation, solvation per exposed face | the energy function itself |

**Chaining of entropy.** Energies add along the chain, but entropy does not add per residue: a helix pays its conformational cost once for the whole run. The sum therefore runs over **units** — helix run, sheet strand, free turn — each carrying its own ΔH and ΔS, plus inter-unit contacts. That unit decomposition is what the search explores and what Lean checks.

**Numbers in Lean.** Lean proves nothing safe about floating point. Every energy is converted once at load time to an exact integer in units of 0.01 kcal/mol, and all proofs concern those integers. Conversion is checked in both directions.

### Secondary structure as local optimum, tertiary as global
A residue run becomes a helix when that shape wins locally; on a lattice an α-helix is a short repeating turn pattern and a β-sheet is two straight runs alongside each other. Short windows are cheap, so Lean proves local results exactly.

Packing those units is the second search. **The honest caveat stays:** assembling locally optimal units does not always reach the global optimum — sometimes a segment must sit in a worse local shape for the whole to pack better. That is why the project reports a gap instead of claiming optimality:

```
Lean proves:  energy(answer) = E        exact arithmetic
              no conformation beats B   H-core argument / LP dual bound
              => the answer is at most (E - B) from perfect
```

E = B means proven optimal. Otherwise, a number instead of a hope.

---

## Approach

New local repository. Order fixed: **data → basics → dashboard → 3D and real structures.**

### Phase 0 — parameter database, before any experiment
One SQLite file, every value traced to source, with uncertainty, units, temperature and the exact integer used in proofs.

**Source check carried out 29 December 2026.** Every source below was probed directly; status is as found on that date.

| Source | Status | What it needs |
|---|---|---|
| **ThermoMutDB** | **Live, moved.** Now hosted at the University of Queensland; `biosig.unimelb.edu.au` is only a CNAME alias and its HTTPS fails. Full dataset downloads as 17 MB JSON from `biosig.lab.uq.edu.au/thermomutdb/static/data/thermomutdb.json` | nothing — direct download works |
| **ProThermDB** | **Live but gated.** Site up at IIT Madras; the entire dataset is behind a form posting to `cgi-bin/prothermdb/file_download.py` | **you must request it**: the form demands name, email, designation and organisation. Not something to submit on your behalf |
| **PDB** | Live, direct download confirmed | nothing |
| **Miyazawa–Jernigan** | **No machine-readable copy found.** The 1996 J. Mol. Biol. paper is available as PDF; AAindex entries MIYS960101/MIYS960102 are candidates but unconfirmed | transcribe from the paper, or verify an AAindex entry |
| **Pace & Scholtz helix scale** | **Unverified.** PMC serves a bot-check page, not the article | open [PMC20282](https://pmc.ncbi.nlm.nih.gov/articles/PMC20282) in a browser, or find another copy |
| **Minor & Kim sheet scale** | **Found, and the earlier citation was wrong.** Minor & Kim 1994, *Nature* 367:660–663, [doi:10.1038/367660a0](https://www.nature.com/articles/367660a0), uses the **protein G B1 domain** as host, not a zinc finger. The zinc-finger scale is a different paper, Kim & Berg 1993, *Nature* 362:267–270. Scale spans ~2 kcal/mol excluding proline | paywalled; values still not obtained |

- **Structures for evaluation:** PDB, with train/test split by **sequence similarity, not at random** — the document makes this point and it is the single most common way this kind of work fools itself.

Two scales exist for sheet propensity and they are not interchangeable. Whichever is used must be named in every result, as with the contact table.

Consistency check on load: ΔG against ΔH − T·ΔS for every row holding all three. Rows disagreeing beyond stated error are **excluded and listed**, never patched.

### Phase 1 — Lean foundations
- Define lattice, chain, legality, units, energy over integer tables.
- Prove `cannotBeat chain k = true → ∀ f, legal chain f → k ≤ energy chain f`.
- Prove the parity lemma. Then the harder and more valuable one: **a core-based bound** in the CPSP style, since that is what makes the bound tight.
- Mirror/rotation symmetry removal skipped in Lean: up to 8× (48× in 3D) more branches, but it avoids a fiddly proof. Revisit if branch counts demand it.
- `decide +kernel` for short chains (trusts only Lean's core); `native_decide` for longer (also trusts the compiler). Every result states which.
- Lean 4.37.1 already installed locally, with a working Python bridge pattern (JSON output, timeout, low priority).

**Prior Lean work, checked 29 December 2026 — this changes Phase 1.** The formalisation cited in earlier drafts was not stale and is not where the earlier link pointed. It has been renamed to [bjoernkjoshanssen/ptyche](https://github.com/bjoernkjoshanssen/ptyche) ("Dill's hydrophobic-polar protein folding model in Lean 4"), last pushed 12 November 2026 — six weeks ago, actively maintained. The old `jxm` docs URL is a 404.

What it contains: `HydrophobicPolarModel.lean` (43 KB), `HydrophobicPolarModelBacktracking.lean` (46 KB), `HydrophobicPolarModelBasic.lean` (28 KB) and `BacktrackingVerification.lean` (19 KB), the last proving a general `backtracking_verification` theorem. **Zero occurrences of `sorry` across all four** — everything stated is proved. Licensed **Apache-2.0**, chosen deliberately so modules can move between it, Mathlib, Physlib and LeanBio without relicensing. Reuse is permitted with attribution.

**The cost, and it is a real one.** Ptyche builds on **Mathlib** at Lean **v4.35.0**. The plan previously said "No Mathlib, nothing to download". Reusing this work means taking Mathlib (a multi-gigabyte dependency) and pinning to 4.35.0 rather than the 4.37.1 installed here. The alternative is re-proving from scratch what someone has already proved and given away under a permissive licence, which is hard to justify. **Recommendation: take Mathlib, pin 4.35.0, and build on Ptyche.** Phase 1 then becomes extending a verified backtracking framework to the integer energy tables and the H-core bound, not building one.

First task of Phase 1 is therefore a build check: clone Ptyche, `lake build`, confirm it compiles here before committing to it.

### Phase 2 — search and bounds
- **Primary:** REMC with the *corrected* pull-move set.
- **Baselines, run on identical budgets:** PSO, GA, plus the naive branch-and-bound above.
- **TSP arm:** Hamiltonian-walk formulation for maximally compact folds only.
- **Bounds:** H-core enumeration first; LP dual bound where cores do not apply.
- Only values rebuilt from checked numbers cross into Lean — never raw model text.

### Phase 3 — the model, GPU training
A network proposes moves from local neighbourhood, upcoming residues and remaining chain, guiding beam search and REMC proposals. GPU training on the 3090, alongside low-priority CPU Lean runs. Mandatory for long chains.

- **Training data:** chains whose optima are settled, generated continuously.
- **Fair test, fixed in advance:** identical budget across model-guided, PSO, GA, REMC-alone, greedy, random. Report both the hit rate on proven optima and the **mean proven gap** — the second is the real metric.
- **Success:** beats REMC-alone across three seeds. If not, that is the result. No design changes in response to scores.
- **Feature importance, as you asked.** Ablate each parameter category and each individual parameter, and report importance **split by protein class** — size, hydrophobic fraction, soluble vs membrane. The literature does not agree on a universal ranking: solvent accessibility leads in one ablation study, evolutionary conservation carries roughly twice the weight of stability terms in another ([Cell Reports 2021](https://www.cell.com/cell-reports/pdfExtended/S2211-1247(21)01711-3)), and a 2026 study puts network topology above the classic hydrophobic-core features ([StrucNS](https://academic.oup.com/bioinformatics/article/42/10/btag718/8853818)). Different datasets and targets, so none transfers. Measure it here rather than cite it.

**Blocked on hardware.** Project notes record five sudden power losses since 26 December and forbid heavy load until the PSU rattle is explained. Phases 0–2 are CPU-only, low priority, short runs. Phase 3 waits, and the crash logger runs during its first long session.

### Phase 4 — dashboard
Local page: chains solved, proven gaps, bound vs incumbent over time, branch counts, training curves, trust level per proof.

### Phase 5 — 3D and real structures
3D cubic, then FCC. Real structures enter as a **sanity check, not a scoreboard**. The document's metrics — TM-score, GDT-TS, lDDT, RMSD — all need atomic coordinates, which this project does not produce, so they are out.

What can be compared honestly is coordinate-free: **contact-map overlap** against PDB structures (do the residue pairs the lattice fold brings together match the ones that are together in reality?), secondary-structure agreement against DSSP assignments, and whether the real structure's own contact map, mapped onto the lattice, ever scores better than the proven optimum. That last one is the sharpest test available: if nature beats the proven optimum, the energy model is wrong, and the proof says exactly by how much.

---

## Limits
- Lean proves arithmetic and model-internal optimality, never physical truth. Every claim names its table and rule set.
- A lattice is coarse: real torsion angles are continuous, side chains have shape. Results transfer as trends.
- Assembling local optima may miss the global optimum; the project measures that gap rather than assuming it away.
- Sources were probed on 29 December 2026 and none is dead, but three are not yet usable: ProThermDB needs a request form submitted by you, the Miyazawa–Jernigan matrix exists only as a paper PDF, and the Pace & Scholtz values could not be read past a bot check. Two builds are unverified — CPSP (autotools C++) and Ptyche (Mathlib, Lean 4.35.0).
- Taking Ptyche means taking Mathlib, reversing the earlier "no large dependencies" stance, and pinning to Lean 4.35.0 rather than the 4.37.1 installed here.
- Benchmark energies across the cited papers use different move sets and budgets and are **not** directly comparable.
- Phase 3 blocked on the power fault.

## Verification
1. Lean compiles with no `sorry`; axiom check shows only Lean's standard axioms.
2. Lean reproduces the nine path counts above.
3. For every chain to length 8, the pruned search agrees with exhaustive enumeration.
4. Python and Lean agree on energy for 1,000 random conformations.
5. Lean rejects a self-crossing fold, an energy one unit too low, a bound one unit too tight.
6. **Detailed-balance test on the pull-move set** — forward and reverse move counts match over a long random walk, catching the known irreversibility bug.
7. Every database row round-trips to integer and back within half a unit.
8. ΔG vs ΔH − T·ΔS agrees within stated error; disagreements listed, not patched.
9. Reproduce published optimal energies on standard HP benchmarks, or explain each difference.
10. End to end: `HPHPPHHPHPPHPHHPPHPH` gives 9 contacts and a Lean proof that 10 is impossible.
11. Gap table: E, B and E − B per benchmark, per method.
12. Feature-importance table, split by protein class, all seeds shown.

## Order
Phase 0 alone first: no experiment before the data is in and checked. Then Phase 1 with checks 1–3, useful on its own. Review before Phase 3.
