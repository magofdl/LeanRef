namespace LeanRef.Shootout

/-- Alternating attempts, first team starts. Retakes do not count as attempts. -/
inductive History : Nat → Nat → Nat → Nat → Prop where
  | start : History 0 0 0 0
  | first {n x y g : Nat} : History n n x y →
      (if n < 5 then x ≤ y + (5 - n) ∧ y ≤ x + (5 - n) else x = y) →
      g ≤ 1 → History (n + 1) n (x + g) y
  | second {n x y g : Nat} : History (n + 1) n x y →
      (n < 5 → x ≤ y + (5 - n) ∧ y ≤ x + (5 - (n + 1))) →
      g ≤ 1 → History (n + 1) (n + 1) x (y + g)

/-- During the first five rounds a single kick can move the margin only
one goal beyond catch-up. Sudden death starts each pair level. -/
def Valid (a b x y : Nat) : Prop :=
  b ≤ a ∧ a ≤ b + 1 ∧ x ≤ a ∧ y ≤ b ∧
  (if a ≤ 5 then x ≤ y + (5 - b) + 1 ∧ y ≤ x + (5 - a) + 1
   else if a = b then x ≤ y + 1 ∧ y ≤ x + 1 else y ≤ x ∧ x ≤ y + 1)

instance (a b x y : Nat) : Decidable (Valid a b x y) := by unfold Valid; infer_instance

theorem history_valid {a b x y : Nat} (h : History a b x y) : Valid a b x y := by
  induction h with
  | start => decide
  | first prev live kick ih =>
    unfold Valid at *
    split at live <;> split <;> try split
    all_goals omega
  | second prev live kick ih =>
    unfold Valid at *
    split at ih <;> try split at ih
    all_goals split <;> try split
    all_goals omega

/-- Reconstruct one legal last kick, reversing a goal if a miss would
have left the previous score already decided. -/
theorem valid_history (a b x y : Nat) (h : Valid a b x y) : History a b x y := by
  have shape := h
  unfold Valid at shape
  by_cases equal : a = b
  · subst a
    cases b with
    | zero =>
      have hx : x = 0 := by omega
      have hy : y = 0 := by omega
      subst x; subst y
      exact .start
    | succ n =>
      let g := if y > x ∨ y > n then 1 else 0
      have prev : Valid (n + 1) n x (y - g) ∧
          (n < 5 → x ≤ y - g + (5 - n) ∧ y - g ≤ x + (5 - (n + 1))) ∧
          g ≤ 1 ∧ y - g + g = y := by
        unfold Valid at *
        simp only [g] at *
        split at shape <;> try split at shape
        all_goals (repeat' split) <;> omega
      exact prev.2.2.2 ▸ History.second (valid_history _ _ _ _ prev.1) prev.2.1 prev.2.2.1
  · have turn : a = b + 1 := by omega
    subst a
    let g := if x > y then 1 else 0
    have prev : Valid b b (x - g) y ∧
        (if b < 5 then x - g ≤ y + (5 - b) ∧ y ≤ x - g + (5 - b) else x - g = y) ∧
        g ≤ 1 ∧ x - g + g = x := by
      unfold Valid at *
      simp only [g] at *
      split at shape <;> try split at shape
      all_goals (repeat' split) <;> omega
    exact prev.2.2.2 ▸ History.first (valid_history _ _ _ _ prev.1) prev.2.1 prev.2.2.1
termination_by a + b

theorem reachable_iff (a b x y : Nat) : History a b x y ↔ Valid a b x y :=
  ⟨history_valid, valid_history a b x y⟩

end LeanRef.Shootout
