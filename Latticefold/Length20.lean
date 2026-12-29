import Latticefold.Search

/-! The chain of 20 residues, checked entirely by the Lean kernel. Needs about 5 GB of memory. -/

theorem optimum20 : IsOptimum (hp "HPHPPHHPHPPHPHHPPHPH") 9 :=
  isOptimum [(0, 0), (1, 0), (1, 1), (1, 2), (0, 2), (0, 1), (-1, 1), (-1, 2), (-2, 2), (-2, 3),
      (-3, 3), (-3, 2), (-3, 1), (-2, 1), (-2, 0), (-3, 0), (-3, -1), (-2, -1), (-1, -1), (-1, 0)]
    (by decide +kernel) (by decide +kernel)

#print axioms optimum20
