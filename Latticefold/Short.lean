import Latticefold.Search

/-! Chains of 10 and 14 residues, checked entirely by the Lean kernel. -/

theorem optimum10 : IsOptimum (hp "HPPHPPHPPH") 4 :=
  isOptimum [(0, 0), (1, 0), (1, 1), (0, 1), (0, 2), (-1, 2), (-1, 1), (-2, 1), (-2, 0), (-1, 0)]
    (by decide +kernel) (by decide +kernel)

theorem optimum14 : IsOptimum (hp "HPHPPHHPHPPHPH") 6 :=
  isOptimum [(0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2), (0, 2), (0, 3), (-1, 3), (-2, 3),
      (-2, 2), (-1, 2), (-1, 1), (0, 1)]
    (by decide +kernel) (by decide +kernel)

#print axioms optimum10
#print axioms optimum14
