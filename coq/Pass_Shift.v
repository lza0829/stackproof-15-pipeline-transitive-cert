(** Pass_Shift.v —— 位移合并：同向连续常量位移合并为一次，要求每个位移量与其和都小于位宽。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition shift_ok (a b : nat) : bool :=
  Nat.ltb a word_bits && Nat.ltb b word_bits && Nat.ltb (a + b) word_bits.

Definition shift_rule (e : expr) : expr :=
  match e with
  | EBin OpShl (EBin OpShl x (EConst a)) (EConst b) =>
      if shift_ok a b then EBin OpShl x (EConst (a + b)) else e
  | EBin OpShr (EBin OpShr x (EConst a)) (EConst b) =>
      if shift_ok a b then EBin OpShr x (EConst (a + b)) else e
  | _ => e
  end.

Definition shift_merge (e : expr) : expr := bottom_up shift_rule e.
