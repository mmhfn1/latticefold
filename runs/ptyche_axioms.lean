/- Lists the axioms behind the theorems of Ptyche that this project builds on.
From a built checkout of Ptyche: lake build Ptyche.HydrophobicPolarModelBacktracking
then: lake env lean <path to this file> -/
import Ptyche.HydrophobicPolarModelBacktracking

#print axioms backtracking_verification
#print axioms using_backtracking_verification₀
#print axioms using_backtracking_verification₁
#print axioms towards_orderly
#print axioms goodFolds_monotone
