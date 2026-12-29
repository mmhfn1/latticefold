import Latticefold.Model

/-! # The parity bound

Colour each site by the parity of `x + y`. Neighbours have different colours, so every contact joins
one H residue of each colour. An H residue has four neighbouring sites, and its chain neighbours use
one or two of them. `contacts_add_waste` counts what is left. -/

abbrev Res := Bool × Site

def colour (s : Site) : Int := (s.1 + s.2) % 2

theorem Adj.colour_ne {p q : Site} (h : Adj p q) : colour p ≠ colour q := by
  unfold Adj at h; unfold colour; omega

theorem Adj.symm {p q : Site} (h : Adj p q) : Adj q p := by unfold Adj at *; omega

theorem Adj.comm {p q : Site} : Adj p q ↔ Adj q p := ⟨Adj.symm, Adj.symm⟩

theorem Adj.irrefl (p : Site) : ¬ Adj p p := by unfold Adj; omega

/-- A self-avoiding walk, with the type of each residue. -/
def Walk (l : List Res) : Prop := (l.map (·.2)).Nodup ∧ Linked (l.map (·.2))

theorem Walk.tail {r : Res} {l : List Res} (h : Walk (r :: l)) : Walk l := by
  obtain ⟨h1, h2⟩ := h
  refine ⟨(List.nodup_cons.mp h1).2, ?_⟩
  cases l with
  | nil => trivial
  | cons t m => exact h2.2

theorem Walk.adj {r t : Res} {m : List Res} (h : Walk (r :: t :: m)) : Adj r.2 t.2 := h.2.1

theorem Walk.notMem {r : Res} {l : List Res} (h : Walk (r :: l)) : ∀ q ∈ l, q.2 ≠ r.2 := by
  intro q hq e
  exact (List.nodup_cons.mp h.1).1 (List.mem_map.mpr ⟨q, hq, e⟩)

/-- Residues of type `h` next to site `s`. -/
def near (h : Bool) (s : Site) (l : List Res) : Nat := l.countP fun q => q.1 == h && decide (Adj s q.2)

/-- Residues of type `h` on site `s`. -/
def on (h : Bool) (s : Site) (l : List Res) : Nat := l.countP fun q => q.1 == h && decide (q.2 = s)

theorem near_cons (h : Bool) (s : Site) (r : Res) (l : List Res) :
    near h s (r :: l) = near h s l + if r.1 = h ∧ Adj s r.2 then 1 else 0 := by
  simp [near, List.countP_cons]

theorem on_cons (h : Bool) (s : Site) (r : Res) (l : List Res) :
    on h s (r :: l) = on h s l + if r.1 = h ∧ r.2 = s then 1 else 0 := by
  simp [on, List.countP_cons]

theorem near_eq_on (h : Bool) (s : Site) (l : List Res) :
    near h s l = on h (s.1 + 1, s.2) l + on h (s.1 - 1, s.2) l
      + on h (s.1, s.2 + 1) l + on h (s.1, s.2 - 1) l := by
  induction l with
  | nil => simp [near, on]
  | cons r l ih =>
    simp only [near_cons, on_cons, ih]
    obtain ⟨b, x, y⟩ := r
    obtain ⟨u, v⟩ := s
    by_cases hb : b = h
    · simp only [hb, true_and, Adj, Prod.mk.injEq]
      repeat' split
      all_goals omega
    · simp [hb]

theorem on_le_one (s : Site) (l : List Res) (hn : (l.map (·.2)).Nodup) :
    on true s l + on false s l ≤ 1 := by
  induction l with
  | nil => simp [on]
  | cons r l ih =>
    have hc := List.nodup_cons.mp hn
    have := ih hc.2
    simp only [on_cons]
    by_cases e : r.2 = s
    · have h0 : ∀ h, on h s l = 0 := by
        intro h
        simp only [on, List.countP_eq_zero]
        intro q hq
        have : q.2 ≠ s := fun e' => hc.1 (List.mem_map.mpr ⟨q, hq, e'.trans e.symm⟩)
        simp [this]
      rw [h0, h0]
      cases h : r.1 <;> simp [e]
    · simp [e, this]

/-- At most four residues are next to any site. -/
theorem near_le_four (s : Site) (l : List Res) (hn : (l.map (·.2)).Nodup) :
    near true s l + near false s l ≤ 4 := by
  rw [near_eq_on, near_eq_on]
  have a := on_le_one (s.1 + 1, s.2) l hn
  have b := on_le_one (s.1 - 1, s.2) l hn
  have c := on_le_one (s.1, s.2 + 1) l hn
  have d := on_le_one (s.1, s.2 - 1) l hn
  omega

/-- 1 for an H residue of colour `e`, else 0. -/
def isH (e : Int) (r : Res) : Nat := if r.1 = true ∧ colour r.2 = e then 1 else 0

/-- Neighbours in `l`, summed over the H residues of colour `e` in `m`. -/
def total (e : Int) : List Res → List Res → Nat
  | [], _ => 0
  | r :: m, l => isH e r * (near true r.2 l + near false r.2 l) + total e m l

def countH (e : Int) : List Res → Nat
  | [] => 0
  | r :: m => isH e r + countH e m

/-- H residues of colour `e` next to site `s`. -/
def nearH (e : Int) (s : Site) : List Res → Nat
  | [] => 0
  | r :: m => (if Adj s r.2 then isH e r else 0) + nearH e s m

theorem nearH_eq (e : Int) (s : Site) (m : List Res) (he : e = 0 ∨ e = 1) :
    nearH e s m = if colour s = e then 0 else near true s m := by
  induction m with
  | nil => simp [nearH, near]
  | cons r m ih =>
    simp only [nearH, ih, near_cons, isH]
    by_cases ha : Adj s r.2
    · have := ha.colour_ne
      have h1 : colour s = 0 ∨ colour s = 1 := by unfold colour; omega
      have h2 : colour r.2 = 0 ∨ colour r.2 = 1 := by unfold colour; omega
      by_cases hs : colour s = e
      · have : colour r.2 ≠ e := by omega
        simp [hs, this]
      · have : colour r.2 = e := by omega
        simp [hs, this, ha]; omega
    · simp [ha]

theorem total_cons_right (e : Int) (r : Res) (m l : List Res) :
    total e m (r :: l) = total e m l + nearH e r.2 m := by
  induction m with
  | nil => rfl
  | cons q m ih =>
    simp only [total, ih, near_cons, nearH, isH, @Adj.comm r.2 q.2]
    by_cases hq : q.1 = true ∧ colour q.2 = e <;> by_cases ha : Adj q.2 r.2 <;>
      cases hr : r.1 <;> simp [hq, ha] <;> omega

theorem total_le (e : Int) (m l : List Res) (hn : (l.map (·.2)).Nodup) :
    total e m l ≤ 4 * countH e m := by
  induction m with
  | nil => simp [total, countH]
  | cons r m ih =>
    have := near_le_four r.2 l hn
    simp only [total, countH, isH]
    split <;> omega

/-- H-P adjacencies that use up a neighbouring site of an H residue of colour `e`. -/
def waste (e : Int) : List Res → Nat
  | [] => 0
  | r :: l =>
    (if r.1 then (if colour r.2 = e then near false r.2 (l.drop 1) else 0)
      else (if colour r.2 = e then 0 else near true r.2 (l.drop 1))) + waste e l

/-- Neighbouring sites of H residues of colour `e` that are used by the chain itself. -/
def links (e : Int) : List Res → Nat
  | r :: t :: m => isH e r + isH e t + links e (t :: m)
  | _ => 0

theorem contacts_cons (r : Res) (l : List Res) :
    contacts (r :: l) = (if r.1 then near true r.2 (l.drop 1) else 0) + contacts l := by
  simp [contacts, near]

theorem total_eq (e : Int) (he : e = 0 ∨ e = 1) (l : List Res) (hw : Walk l) :
    total e l l = contacts l + waste e l + links e l := by
  induction l with
  | nil => rfl
  | cons r l ih =>
    have ih := ih hw.tail
    rw [total, total_cons_right, near_cons, near_cons, nearH_eq e _ _ he, ih, contacts_cons, waste]
    simp only [Adj.irrefl, and_false, ite_false, Nat.add_zero]
    cases l with
    | nil => simp [links, near]
    | cons t m =>
      have ha := hw.adj
      have hc := ha.colour_ne
      have h1 : colour r.2 = 0 ∨ colour r.2 = 1 := by unfold colour; omega
      have h2 : colour t.2 = 0 ∨ colour t.2 = 1 := by unfold colour; omega
      simp only [near_cons, links, List.drop_succ_cons, List.drop_zero, isH, ha, and_true]
      by_cases hs : colour r.2 = e
      · have h3 : colour t.2 ≠ e := by omega
        cases hr : r.1 <;> cases ht : t.1 <;> simp [hs, h3] <;> omega
      · have h3 : colour t.2 = e := by omega
        cases hr : r.1 <;> cases ht : t.1 <;> simp [hs, h3] <;> omega

/-- The parity bound, sharpened by the neighbouring sites already lost to P residues. -/
theorem contacts_add_waste (e : Int) (he : e = 0 ∨ e = 1) (l : List Res) (hw : Walk l) :
    contacts l + waste e l + links e l ≤ 4 * countH e l := by
  rw [← total_eq e he l hw]; exact total_le e l l hw.1

/-- Contacts available to the H residues whose distance from the end of the chain has parity `b`:
two for a residue inside the chain, three for a residue at an end. -/
def slots (b : Nat) : List Bool → Nat
  | [] => 0
  | h :: t => (if h ∧ t.length % 2 = b then (if t.isEmpty then 3 else 2) else 0) + slots b t

def capacity (b : Nat) : List Bool → Nat
  | [] => 0
  | h :: t => (if h ∧ t.length % 2 = b then 1 else 0) + slots b (h :: t)

/-- The walk ends at the origin. -/
def Rooted (l : List Res) : Prop := ∀ s, (l.map (·.2)).getLast? = some s → s = (0, 0)

theorem Rooted.tail {r t : Res} {m : List Res} (h : Rooted (r :: t :: m)) : Rooted (t :: m) := by
  intro s hs; apply h; simpa using hs

theorem colour_eq (r : Res) (l : List Res) (hw : Walk (r :: l)) (h0 : Rooted (r :: l)) :
    colour r.2 = (l.length % 2 : Nat) := by
  induction l generalizing r with
  | nil => have := h0 r.2 (by simp); simp [this, colour]
  | cons t m ih =>
    have := ih t hw.tail h0.tail
    have hc := hw.adj.colour_ne
    have h1 : colour r.2 = 0 ∨ colour r.2 = 1 := by unfold colour; omega
    simp only [List.length_cons]; omega

theorem capacity_eq (b : Nat) (hb : b < 2) (l : List Res) (hw : Walk l) (h0 : Rooted l) :
    4 * countH b l = links b l + capacity b (l.map (·.1)) := by
  induction l with
  | nil => rfl
  | cons r l ih =>
    have hr := colour_eq r l hw h0
    cases l with
    | nil =>
      have : b = 0 ∨ b = 1 := by omega
      simp only [countH, links, capacity, slots, isH, hr, List.map]
      by_cases h : r.1 = true <;> rcases this with rfl | rfl <;> simp [h]
    | cons t m =>
      have ih := ih hw.tail h0.tail
      have ht := colour_eq t m hw.tail h0.tail
      have e1 : isH b r = if r.1 = true ∧ (m.length + 1) % 2 = b then 1 else 0 := by
        simp only [isH, hr, List.length_cons, Int.natCast_inj]
      have e2 : isH b t = if t.1 = true ∧ m.length % 2 = b then 1 else 0 := by
        simp only [isH, ht, Int.natCast_inj]
      have k1 : capacity b ((r :: t :: m).map (·.1)) = 3 * isH b r + slots b ((t :: m).map (·.1)) := by
        rw [e1, List.map_cons, capacity, slots]
        simp only [List.length_map, List.length_cons, List.map_cons, List.isEmpty_cons]
        split <;> simp <;> omega
      have k2 : capacity b ((t :: m).map (·.1)) = isH b t + slots b ((t :: m).map (·.1)) := by
        rw [e2, List.map_cons, capacity]
        simp only [List.length_map]
      rw [k1, links, countH]
      rw [k2] at ih
      omega

/-- **Parity bound.** Contacts plus wasted sites never exceed the capacity of either colour. -/
theorem parity_bound (b : Nat) (hb : b < 2) (l : List Res) (hw : Walk l) (h0 : Rooted l) :
    contacts l + waste b l ≤ capacity b (l.map (·.1)) := by
  have h1 := contacts_add_waste b (by omega) l hw
  have h2 := capacity_eq b hb l hw h0
  omega
