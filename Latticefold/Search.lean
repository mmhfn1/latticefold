import Latticefold.Parity

/-! # The pruned search and its correctness

The walk is built one residue at a time, from the last residue of the chain to the first. Three
numbers bound the final score from above, and a branch is dropped once any of them is at most `k`:

* `A` and `B`, the capacity left for each of the two colours after the sites lost to P residues;
* `T`, the contacts made so far plus those the remaining residues could add.

Occupied sites are kept as bits of a natural number, which the Lean kernel handles quickly. -/

def bit (m n : Nat) : Nat := (m >>> n) % 2

def around (m n : Nat) : Nat := bit m (n + 1) + bit m (n - 1) + bit m (n + 64) + bit m (n - 64)

/-- Contacts a residue can add when placed: three if it is placed last, otherwise two. -/
def room : List Bool → Nat
  | [] => 3
  | _ :: _ => 2

/-- Returns true only if no way of placing the remaining residues gives more than `k` contacts.
`n` and `h₀` are the site and type of the residue placed last; `H` and `P` are the occupied sites. -/
def search (k : Nat) : List Bool → Nat → Bool → Nat → Nat → Nat → Nat → Nat → Bool
  | [], _, _, _, _, _, _, _ => false
  | h :: todo, n, h₀, H, P, A, B, T =>
    let go (n' : Nat) : Bool :=
      Nat.beq (bit (H ||| P) n') 1 ||
      match h with
      | true =>
        let A' := A - (around P n' - (!h₀).toNat)
        let T' := T + (around H n' - h₀.toNat) - room todo
        T'.ble k || A'.ble k || search k todo n' true (H ||| 1 <<< n') P B A' T'
      | false =>
        let B' := B - (around H n' - h₀.toNat)
        B'.ble k || search k todo n' false H (P ||| 1 <<< n') B' A T
    go (n + 1) && go (n - 1) && go (n + 64) && go (n - 64)

/-- Most contacts the residues still to be placed can add. -/
def future : List Bool → Nat
  | [] => 0
  | h :: todo => (if h then room todo else 0) + future todo

/-- `l` arises from `placed` by adding residues of the types in `todo`, in that order. -/
inductive Ext : List Bool → List Res → List Res → Prop
  | done (l) : Ext [] l l
  | step {h todo placed l} (s : Site) : Ext todo ((h, s) :: placed) l → Ext (h :: todo) placed l

theorem Ext.walk {todo placed l} (h : Ext todo placed l) : Walk l → Walk placed := by
  induction h with
  | done => exact id
  | step s _ ih => exact fun hw => (ih hw).tail

theorem Ext.waste_le {todo placed l} (e : Int) (h : Ext todo placed l) : waste e placed ≤ waste e l := by
  induction h with
  | done => exact Nat.le_refl _
  | step s _ ih => rw [waste] at ih; omega

theorem near_placed (t : Res) (m : List Res) (s : Site) (hw : Walk ((true, s) :: t :: m)) :
    near true s m ≤ 3 := by
  have h4 := near_le_four s (t :: m) hw.tail.1
  have ha : Adj s t.2 := hw.adj
  rw [near_cons, near_cons] at h4
  cases ht : t.1 <;> simp [ht, ha] at h4 <;> omega

theorem near_room {todo l} (t : Res) (m : List Res) (s : Site)
    (h : Ext todo ((true, s) :: t :: m) l) (hw : Walk l) : near true s m ≤ room todo := by
  cases h with
  | done => exact near_placed t m s hw
  | @step h' todo _ _ s' hx =>
    have w := hx.walk hw
    have n : ((((h', s') : Res) :: t :: m).map (·.2)).Nodup := by
      have := w.1
      simp only [List.map_cons, List.nodup_cons, List.mem_cons, not_or] at this ⊢
      exact ⟨⟨this.1.2.1, this.1.2.2⟩, this.2.2⟩
    have h4 := near_le_four s _ n
    have ha : Adj s t.2 := w.tail.adj
    have hb : Adj s s' := w.adj.symm
    simp only [near_cons, ha, hb, and_true] at h4
    simp only [room]
    cases ht : t.1 <;> cases h' <;> simp [ht] at h4 <;> omega

theorem contacts_le_future {todo placed l} (h : Ext todo placed l) (hp : placed ≠ []) (hw : Walk l) :
    contacts l ≤ contacts placed + future todo := by
  induction h with
  | done => exact Nat.le_add_right _ _
  | @step h' todo placed l s h ih =>
    have := ih (by simp) hw
    match placed, hp with
    | t :: m, _ =>
      rw [contacts_cons] at this
      rw [future]
      cases h' with
      | false => simp at this ⊢; omega
      | true =>
        have := near_room t m s h hw
        simp at *; omega

/-! ## Sites as bit positions -/

def Small (s : Site) : Prop := -32 < s.1 ∧ s.1 < 32 ∧ -32 < s.2 ∧ s.2 < 32

/-- The bit position of a site; the origin is 2080. -/
def pos (s : Site) : Nat := (2080 + s.1 + 64 * s.2).toNat

theorem pos_inj {p q : Site} (hp : Small p) (hq : Small q) : pos p = pos q ↔ p = q := by
  unfold Small at *; unfold pos
  constructor
  · intro h; apply Prod.ext <;> omega
  · intro h; rw [h]

/-- `m` has a bit set exactly at the residues of type `h`. -/
def Marks (h : Bool) (m : Nat) (l : List Res) : Prop := ∀ s, Small s → bit m (pos s) = on h s l

theorem bit_eq (m n : Nat) : bit m n = (m.testBit n).toNat := by
  rw [Nat.toNat_testBit, bit, Nat.shiftRight_eq_div_pow]

theorem Marks.put {h : Bool} {m : Nat} {l : List Res} {s : Site} (hm : Marks h m l) (hs : Small s)
    (h0 : on h s l = 0) : Marks h (m ||| 1 <<< pos s) ((h, s) :: l) := by
  intro q hq
  have := hm q hq
  rw [on_cons, bit_eq, Nat.testBit_or, Nat.one_shiftLeft, Nat.testBit_two_pow]
  rw [bit_eq] at this
  by_cases e : s = q
  · subst e; simp [h0]
  · have : pos s ≠ pos q := fun h => e ((pos_inj hs hq).mp h)
    simp [e, this]; omega

theorem Marks.keep {h : Bool} {m : Nat} {l : List Res} (hm : Marks h m l) (s : Site) :
    Marks h m ((!h, s) :: l) := by
  intro q hq
  rw [on_cons, hm q hq]; cases h <;> simp

theorem Marks.around {h : Bool} {m : Nat} {l : List Res} {s : Site} (hm : Marks h m l)
    (hs : -31 < s.1 ∧ s.1 < 31 ∧ -31 < s.2 ∧ s.2 < 31) : around m (pos s) = near h s l := by
  rw [near_eq_on, ← hm _ (by unfold Small; simp; omega), ← hm _ (by unfold Small; simp; omega),
    ← hm _ (by unfold Small; simp; omega), ← hm _ (by unfold Small; simp; omega)]
  unfold _root_.around pos
  congr 1
  · congr 1
    · congr 1 <;> congr 1 <;> simp <;> omega
    · congr 1; simp; omega
  · congr 1; simp; omega

theorem near_range (r : Res) (l : List Res) (hw : Walk (r :: l)) (h0 : Rooted (r :: l)) :
    -(l.length : Int) ≤ r.2.1 ∧ r.2.1 ≤ l.length ∧ -(l.length : Int) ≤ r.2.2 ∧ r.2.2 ≤ l.length := by
  induction l generalizing r with
  | nil => have := h0 r.2 (by simp); simp [this]
  | cons t m ih =>
    have := ih t hw.tail h0.tail
    have ha := hw.adj
    unfold Adj at ha
    simp only [List.length_cons]; omega

theorem on_new (h : Bool) (s : Site) (l : List Res) (hw : Walk ((h, s) :: l)) (h' : Bool) :
    on h' s l = 0 := by
  simp only [on, List.countP_eq_zero]
  intro q hq
  simp [hw.notMem q hq]

/-! ## Correctness -/

theorem Ext.rooted {todo t m l} (h : Ext todo (t :: m) l) (h0 : Rooted (t :: m)) : Rooted l := by
  generalize hp : t :: m = placed at h h0
  induction h generalizing t m with
  | done => exact h0
  | step s _ ih =>
    subst hp
    exact ih rfl (by intro x hx; apply h0; simpa using hx)

theorem ble_iff {a b : Nat} : a.ble b = true ↔ a ≤ b := by rw [Nat.ble_eq]

/-- If the search succeeds, no completion of the placed residues has more than `k` contacts. -/
theorem search_sound (k : Nat) (c : List Bool) (l : List Res) (hc : l.map (·.1) = c) (hw : Walk l)
    (hr : Rooted l) (todo : List Bool) :
    ∀ (t : Res) (m : List Res) (H P A B T : Nat), Ext todo (t :: m) l → m.length + 1 + todo.length ≤ 30 →
      Rooted (t :: m) → Marks true H (t :: m) → Marks false P (t :: m) →
      A = capacity ((m.length + 1) % 2) c - waste ((m.length + 1) % 2 : Nat) (t :: m) →
      B = capacity (m.length % 2) c - waste (m.length % 2 : Nat) (t :: m) →
      T = contacts (t :: m) + future todo →
      search k todo (pos t.2) t.1 H P A B T = true → contacts l ≤ k := by
  induction todo with
  | nil => intro t m H P A B T _ _ _ _ _ _ _ _ h; simp [search] at h
  | cons h todo ih =>
    intro t m H P A B T hx hl h0 hH hP hA hB hT hs
    cases hx with
    | step s hx =>
    have w := hx.walk hw
    have ha : Adj s t.2 := w.adj
    have h0' : Rooted ((h, s) :: t :: m) := by intro x hx; apply h0; simpa using hx
    have rg := near_range _ _ w h0'
    simp only [List.length_cons] at rg hl
    have hc1 := colour_eq _ _ w h0'
    simp only [List.length_cons] at hc1
    have small : Small s := by unfold Small; omega
    have free : bit (H ||| P) (pos s) = 0 := by
      have a := hH s small
      have b := hP s small
      rw [on_new h s _ w, bit_eq] at a b
      rw [bit_eq, Nat.testBit_or]
      cases h1 : H.testBit (pos s) <;> cases h2 : P.testBit (pos s) <;> simp_all
    have aH := hH.around (s := s) (by omega)
    have aP := hP.around (s := s) (by omega)
    rw [near_cons] at aH aP
    have parity : ∀ b : Nat, b < 2 → contacts l + waste b l ≤ capacity b c := by
      intro b hb; rw [← hc]; exact parity_bound b hb l hw hr
    have pb1 := parity ((m.length + 1) % 2) (by omega)
    have pb0 := parity (m.length % 2) (by omega)
    have wm1 := hx.waste_le ((m.length + 1) % 2 : Nat)
    have wm0 := hx.waste_le (m.length % 2 : Nat)
    have fut := contacts_le_future hx (by simp) hw
    have e2 : (m.length + 1 + 1) % 2 = m.length % 2 := by omega
    have ne : ¬ (((m.length + 1) % 2 : Nat) : Int) = ((m.length % 2 : Nat) : Int) := by omega
    -- the branch that places `s`
    have key : (Nat.beq (bit (H ||| P) (pos s)) 1 ||
      match h with
      | true =>
        let A' := A - (around P (pos s) - (!t.1).toNat)
        let T' := T + (around H (pos s) - t.1.toNat) - room todo
        T'.ble k || A'.ble k || search k todo (pos s) true (H ||| 1 <<< pos s) P B A' T'
      | false =>
        let B' := B - (around H (pos s) - t.1.toNat)
        B'.ble k || search k todo (pos s) false H (P ||| 1 <<< pos s) B' A T) = true := by
      simp only [search, Bool.and_eq_true] at hs
      obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := hs
      have rt := near_range _ _ w.tail h0
      have : pos s = pos t.2 + 1 ∨ pos s = pos t.2 - 1 ∨ pos s = pos t.2 + 64 ∨ pos s = pos t.2 - 64 := by
        unfold Adj at ha; unfold pos; omega
      rcases this with e | e | e | e <;> rw [e]
      · cases h <;> exact h1
      · cases h <;> exact h2
      · cases h <;> exact h3
      · cases h <;> exact h4
    rw [free] at key
    cases h with
    | true =>
      have aH' : around H (pos s) - t.1.toNat = near true s m := by
        rw [aH]; cases ht : t.1 <;> simp [ha]
      have aP' : around P (pos s) - (!t.1).toNat = near false s m := by
        rw [aP]; cases ht : t.1 <;> simp [ha]
      have w1 : waste ((m.length + 1) % 2 : Nat) ((true, s) :: t :: m)
          = near false s m + waste ((m.length + 1) % 2 : Nat) (t :: m) := by
        rw [waste]; simp [hc1]
      have w0 : waste (m.length % 2 : Nat) ((true, s) :: t :: m) = waste (m.length % 2 : Nat) (t :: m) := by
        rw [waste]; simp only [hc1, ne]; simp
      have ct : contacts ((true, s) :: t :: m) = near true s m + contacts (t :: m) := by
        rw [contacts_cons]; simp
      simp only [aH', aP', Nat.beq, Bool.false_or, Bool.or_eq_true, ble_iff] at key
      simp only [future, ite_true] at hT
      rcases key with (key | key) | key
      · omega
      · omega
      · refine ih (true, s) (t :: m) _ _ _ _ _ hx (by simp; omega) h0' (hH.put small (on_new _ _ _ w _))
          (hP.keep s) ?_ ?_ ?_ key
        · simp only [List.length_cons, e2]; omega
        · simp only [List.length_cons]; omega
        · omega
    | false =>
      have aH' : around H (pos s) - t.1.toNat = near true s m := by
        rw [aH]; cases ht : t.1 <;> simp [ha]
      have w1 : waste ((m.length + 1) % 2 : Nat) ((false, s) :: t :: m)
          = waste ((m.length + 1) % 2 : Nat) (t :: m) := by
        rw [waste]; simp [hc1]
      have w0 : waste (m.length % 2 : Nat) ((false, s) :: t :: m)
          = near true s m + waste (m.length % 2 : Nat) (t :: m) := by
        rw [waste]; simp only [hc1, ne]; simp
      have ct : contacts ((false, s) :: t :: m) = contacts (t :: m) := by
        rw [contacts_cons]; simp
      simp only [aH', Nat.beq, Bool.false_or, Bool.or_eq_true, ble_iff] at key
      simp only [future, Bool.false_eq_true, ite_false, Nat.zero_add] at hT
      rcases key with key | key
      · omega
      · refine ih (false, s) (t :: m) _ _ _ _ _ hx (by simp; omega) h0' (hH.keep s)
          (hP.put small (on_new _ _ _ w _)) ?_ ?_ ?_ key
        · simp only [List.length_cons, e2]; omega
        · simp only [List.length_cons]; omega
        · omega

/-! ## Moving any fold to the starting position -/

theorem contacts_map (g : Site → Site) (hg : ∀ p q, Adj (g p) (g q) ↔ Adj p q) (l : List Res) :
    contacts (l.map fun r => (r.1, g r.2)) = contacts l := by
  induction l with
  | nil => rfl
  | cons r l ih =>
    simp only [List.map_cons, contacts_cons, ih, near, ← List.map_drop, List.countP_map]
    simp only [Function.comp_def, hg]

theorem Walk.map (g : Site → Site) (hg : ∀ p q, Adj (g p) (g q) ↔ Adj p q)
    (hi : ∀ p q, g p = g q → p = q) (l : List Res) (hw : Walk l) :
    Walk (l.map fun r => (r.1, g r.2)) := by
  induction l with
  | nil => exact hw
  | cons r l ih =>
    have := ih hw.tail
    refine ⟨?_, ?_⟩
    · simp only [List.map_cons, List.nodup_cons]
      refine ⟨?_, this.1⟩
      simp only [List.map_map, List.mem_map, not_exists, not_and, Function.comp]
      intro q hq e
      exact hw.notMem q hq (hi _ _ e)
    · cases l with
      | nil => trivial
      | cons t m => exact ⟨(hg _ _).mpr hw.adj, this.2⟩

/-- A symmetry of the lattice that takes `z` to the origin and its neighbour `w` to `(1, 0)`. -/
theorem exists_move (z w : Site) (h : Adj w z) : ∃ g : Site → Site,
    (∀ p q, Adj (g p) (g q) ↔ Adj p q) ∧ (∀ p q, g p = g q → p = q) ∧ g z = (0, 0) ∧ g w = (1, 0) := by
  have : (w.1 = z.1 + 1 ∧ w.2 = z.2) ∨ (w.1 = z.1 - 1 ∧ w.2 = z.2) ∨
      (w.1 = z.1 ∧ w.2 = z.2 + 1) ∨ (w.1 = z.1 ∧ w.2 = z.2 - 1) := by unfold Adj at h; omega
  rcases this with h | h | h | h
  · refine ⟨fun p => (p.1 - z.1, p.2 - z.2), ?_, ?_, ?_, ?_⟩
    · intro p q; simp only [Adj]; omega
    · intro p q e; simp only [Prod.mk.injEq] at e; apply Prod.ext <;> omega
    · simp
    · simp only [Prod.mk.injEq]; omega
  · refine ⟨fun p => (z.1 - p.1, z.2 - p.2), ?_, ?_, ?_, ?_⟩
    · intro p q; simp only [Adj]; omega
    · intro p q e; simp only [Prod.mk.injEq] at e; apply Prod.ext <;> omega
    · simp
    · simp only [Prod.mk.injEq]; omega
  · refine ⟨fun p => (p.2 - z.2, z.1 - p.1), ?_, ?_, ?_, ?_⟩
    · intro p q; simp only [Adj]; omega
    · intro p q e; simp only [Prod.mk.injEq] at e; apply Prod.ext <;> omega
    · simp
    · simp only [Prod.mk.injEq]; omega
  · refine ⟨fun p => (z.2 - p.2, p.1 - z.1), ?_, ?_, ?_, ?_⟩
    · intro p q; simp only [Adj]; omega
    · intro p q e; simp only [Prod.mk.injEq] at e; apply Prod.ext <;> omega
    · simp
    · simp only [Prod.mk.injEq]; omega

/-- Bit masks of the first two residues, on `(0, 0)` and `(1, 0)`. -/
def mark (h a b : Bool) : Nat :=
  (if a = h then 1 <<< 2080 else 0) ||| (if b = h then 1 <<< 2081 else 0)

/-- True only if no fold of the chain has more than `k` contacts. -/
def noneAbove (k : Nat) (c : List Bool) : Bool :=
  c.length.ble 30 &&
  match c.reverse with
  | a :: b :: todo =>
    search k todo 2081 b (mark true a b) (mark false a b) (capacity 0 c) (capacity 1 c) (future todo)
  | _ => false

theorem marks_start (h a b : Bool) : Marks h (mark h a b) [(b, (1, 0)), (a, (0, 0))] := by
  have h0 : Marks h 0 [] := by intro s _; simp [bit, on]
  have p0 : pos (0, 0) = 2080 := rfl
  have p1 : pos (1, 0) = 2081 := rfl
  have s0 : Small (0, 0) := by unfold Small; decide
  have s1 : Small (1, 0) := by unfold Small; decide
  have h1 : Marks h (if a = h then 1 <<< 2080 else 0) [(a, (0, 0))] := by
    by_cases e : a = h
    · subst e; have := h0.put s0 (by simp [on]); simpa [p0] using this
    · have : a = !h := by cases a <;> cases h <;> simp_all
      subst this; simpa using h0.keep (0, 0)
  by_cases e : b = h
  · subst e; have := h1.put s1 (by simp [on]); simpa [mark, p1] using this
  · have : b = !h := by cases b <;> cases h <;> simp_all
    subst this; simpa [mark] using h1.keep (1, 0)

theorem ext_of_reverse (new placed : List Res) :
    Ext (new.map (·.1)) placed (new.reverse ++ placed) := by
  induction new generalizing placed with
  | nil => exact .done _
  | cons r new ih => simpa using Ext.step r.2 (ih (r :: placed))

theorem ext_of_append (new placed : List Res) :
    Ext (new.map (·.1)).reverse placed (new ++ placed) := by
  simpa [List.map_reverse] using ext_of_reverse new.reverse placed

theorem noneAbove_walk {k : Nat} {c : List Bool} (h : noneAbove k c = true) (l : List Res)
    (hc : l.map (·.1) = c) (hw : Walk l) : contacts l ≤ k := by
  unfold noneAbove at h
  rw [Bool.and_eq_true, ble_iff] at h
  obtain ⟨hlen, h⟩ := h
  -- the last two residues of the walk
  obtain ⟨new, y, z, rfl⟩ : ∃ new y z, l = new ++ [y, z] := by
    have hr : c.reverse = (l.reverse).map (·.1) := by rw [← hc, List.map_reverse]
    rw [hr] at h
    match hl : l.reverse with
    | [] => simp [hl] at h
    | [_] => simp [hl] at h
    | z :: y :: rest =>
      refine ⟨rest.reverse, y, z, ?_⟩
      have := congrArg List.reverse hl
      simpa using this
  have hyz : Adj y.2 z.2 := ((ext_of_append new [y, z]).walk hw).adj
  obtain ⟨g, g1, g2, g3, g4⟩ := exists_move z.2 y.2 hyz
  rw [← contacts_map g g1]
  have w' := hw.map g g1 g2
  have hc' : (List.map (fun r : Res => (r.1, g r.2)) (new ++ [y, z])).map (·.1) = c := by
    rw [← hc]; simp
  have hx := ext_of_append (new.map fun r : Res => (r.1, g r.2)) [(y.1, (1, 0)), (z.1, (0, 0))]
  have hl : List.map (fun r : Res => (r.1, g r.2)) (new ++ [y, z])
      = (new.map fun r : Res => (r.1, g r.2)) ++ [(y.1, (1, 0)), (z.1, (0, 0))] := by
    simp [g3, g4]
  rw [hl] at w' hc' ⊢
  have r0 : Rooted [(y.1, ((1, 0) : Site)), (z.1, (0, 0))] := by intro s hs; simpa using hs.symm
  have hcr : c.reverse = z.1 :: y.1 :: ((new.map fun r : Res => (r.1, g r.2)).map (·.1)).reverse := by
    rw [← hc']; simp
  have hlen' : (new.map fun r : Res => (r.1, g r.2)).length + 2 ≤ 30 := by
    rw [← hc'] at hlen; simpa using hlen
  rw [hcr] at h
  refine search_sound k c _ hc' w' (hx.rooted r0) _ (y.1, (1, 0)) [(z.1, (0, 0))]
    _ _ _ _ _ hx (by simp at hlen' ⊢; omega) r0 (marks_start true z.1 y.1) (marks_start false z.1 y.1)
    ?_ ?_ ?_ h
  · simp [waste, near]
  · simp [waste, near]
  · simp [contacts]

/-- **The pruned search is safe**: when it succeeds, no fold of the chain scores more than `k`. -/
theorem score_le_of_noneAbove {k : Nat} {c : List Bool} (h : noneAbove k c = true) (f : List Site)
    (hf : IsFold c f) : score c f ≤ k := by
  obtain ⟨h1, h2, h3⟩ := hf
  have e1 : (c.zip f).map (·.1) = c := List.map_fst_zip (by omega)
  have e2 : (c.zip f).map (·.2) = f := List.map_snd_zip (by omega)
  exact noneAbove_walk h _ e1 ⟨by rw [e2]; exact h2, by rw [e2]; exact h3⟩

/-- A fold that reaches `m`, with a successful search above `m`, settles the chain. -/
theorem isOptimum {c : List Bool} {m : Nat} (f : List Site) (hf : IsFold c f ∧ score c f = m)
    (h : noneAbove m c = true) : IsOptimum c m :=
  ⟨⟨f, hf⟩, score_le_of_noneAbove h⟩

/-- **The parity bound for every fold**: the score is at most the capacity of either colour. -/
theorem score_le_capacity (b : Nat) (hb : b < 2) (c : List Bool) (f : List Site) (hf : IsFold c f) :
    score c f ≤ capacity b c := by
  obtain ⟨h1, h2, h3⟩ := hf
  have e1 : (c.zip f).map (·.1) = c := List.map_fst_zip (by omega)
  have e2 : (c.zip f).map (·.2) = f := List.map_snd_zip (by omega)
  have hw : Walk (c.zip f) := ⟨by rw [e2]; exact h2, by rw [e2]; exact h3⟩
  let z := f.getLast?.getD (0, 0)
  let g : Site → Site := fun p => (p.1 - z.1, p.2 - z.2)
  have g1 : ∀ p q, Adj (g p) (g q) ↔ Adj p q := by intro p q; simp only [Adj, g]; omega
  have g2 : ∀ p q, g p = g q → p = q := by
    intro p q e; simp only [g, Prod.mk.injEq] at e; apply Prod.ext <;> omega
  have e3 : ((c.zip f).map fun r => (r.1, g r.2)).map (·.2) = f.map g := by
    rw [← congrArg (List.map g) e2]; simp
  have e4 : ((c.zip f).map fun r => (r.1, g r.2)).map (·.1) = c := by
    simpa [Function.comp_def] using e1
  have h0 : Rooted ((c.zip f).map fun r => (r.1, g r.2)) := by
    intro s hs
    rw [e3, List.getLast?_map] at hs
    cases hl : f.getLast? with
    | none => simp [hl] at hs
    | some w => simp [hl] at hs; rw [← hs]; simp [g, z, hl]
  have := parity_bound b hb _ (hw.map g g1 g2) h0
  rw [contacts_map g g1, e4] at this
  exact Nat.le_trans (Nat.le_add_right _ _) this
