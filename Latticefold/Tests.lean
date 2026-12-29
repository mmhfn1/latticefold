import Latticefold.Search

/-! False claims are rejected, and the parity bounds in the README are reproduced. -/

-- the search does not succeed one contact below the optimum
example : noneAbove 3 (hp "HPPHPPHPPH") = false := by decide +kernel
example : noneAbove 5 (hp "HPHPPHHPHPPHPH") = false := by decide +kernel

-- a walk that crosses itself, one that jumps, and one of the wrong length are not folds
example : ¬ IsFold (hp "HPPHP") [(0, 0), (1, 0), (1, 1), (0, 1), (0, 0)] := by decide +kernel
example : ¬ IsFold (hp "HPPH") [(0, 0), (1, 0), (1, 1), (3, 1)] := by decide +kernel
example : ¬ IsFold (hp "HPPH") [(0, 0), (1, 0), (1, 1)] := by decide +kernel

-- one square of four residues has one contact, and chain neighbours do not count
example : score (hp "HPPH") [(0, 0), (1, 0), (1, 1), (0, 1)] = 1 := by decide +kernel
example : score (hp "HHHH") [(0, 0), (1, 0), (2, 0), (3, 0)] = 0 := by decide +kernel

def parityBound (c : List Bool) : Nat := min (capacity 0 c) (capacity 1 c)
example : parityBound (hp "HPPHPPHPPH") = 5 := by decide +kernel
example : parityBound (hp "HPHPPHHPHPPHPH") = 7 := by decide +kernel
example : parityBound (hp "HPHPPHHPHPPHPHHPPHPH") = 11 := by decide +kernel
example : parityBound (hp "HHPPHPPHPPHPPHPPHPPHPPHH") = 11 := by decide +kernel

#print axioms score_le_capacity
#print axioms score_le_of_noneAbove
