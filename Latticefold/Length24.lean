import Latticefold.Search

/-! The chain of 24 residues. The search is about 40 times longer than for 20 residues, so
`native_decide` runs it outside the kernel. This certificate therefore also relies on the Lean compiler. -/

theorem optimum24 : IsOptimum (hp "HHPPHPPHPPHPPHPPHPPHPPHH") 9 :=
  isOptimum [(0, 0), (1, 0), (2, 0), (3, 0), (3, 1), (2, 1), (1, 1), (0, 1), (0, 2), (-1, 2),
      (-1, 1), (-2, 1), (-2, 0), (-1, 0), (-1, -1), (-1, -2), (0, -2), (0, -3), (1, -3), (1, -2),
      (2, -2), (2, -1), (1, -1), (0, -1)]
    (by decide +kernel) (by native_decide)

#print axioms optimum24
