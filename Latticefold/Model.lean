/-! # The HP model on the square lattice

These definitions fix what the certificates mean. Everything else in the library is proof. -/

abbrev Site := Int × Int

/-- Neighbouring sites of the square lattice. -/
def Adj (p q : Site) : Prop :=
  (p.1 = q.1 ∧ (p.2 = q.2 + 1 ∨ q.2 = p.2 + 1)) ∨ (p.2 = q.2 ∧ (p.1 = q.1 + 1 ∨ q.1 = p.1 + 1))

instance (p q : Site) : Decidable (Adj p q) := by unfold Adj; infer_instance

/-- Each site is a neighbour of the next one. -/
def Linked : List Site → Prop
  | [] => True
  | [_] => True
  | p :: q :: rest => Adj p q ∧ Linked (q :: rest)

instance decLinked : (f : List Site) → Decidable (Linked f)
  | [] => .isTrue trivial
  | [_] => .isTrue trivial
  | p :: q :: rest => have := decLinked (q :: rest); by unfold Linked; infer_instance

/-- A self-avoiding walk with one site for each residue of the chain. -/
def IsFold (chain : List Bool) (f : List Site) : Prop :=
  f.length = chain.length ∧ f.Nodup ∧ Linked f

instance (chain : List Bool) (f : List Site) : Decidable (IsFold chain f) := by
  unfold IsFold; infer_instance

/-- H-H contacts: pairs of H residues on neighbouring sites that are not consecutive in the chain. -/
def contacts : List (Bool × Site) → Nat
  | [] => 0
  | r :: rest =>
    (if r.1 then (rest.drop 1).countP (fun q => q.1 && decide (Adj r.2 q.2)) else 0) + contacts rest

/-- The score of a fold. The energy of the fold is minus this number. -/
def score (chain : List Bool) (f : List Site) : Nat := contacts (chain.zip f)

/-- `m` is the best score of the chain: some fold reaches it and no fold exceeds it. -/
def IsOptimum (chain : List Bool) (m : Nat) : Prop :=
  (∃ f, IsFold chain f ∧ score chain f = m) ∧ ∀ f, IsFold chain f → score chain f ≤ m

/-- Reads a chain written with the letters H and P. -/
def hp (s : String) : List Bool := s.toList.map (· == 'H')
