(** Pass_Repeat.v —— 有界重复展开：常量乘数在 2 到 4 之间时展开为有限次加法。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Fixpoint sum_n (n : nat) (x : expr) : expr :=
  match n with
  | 0 => EConst 0
  | S 0 => x
  | S m => EBin OpAdd (sum_n m x) x
  end.

Definition repeat_rule (e : expr) : expr :=
  match e with
  | EBin OpMul (EConst n) x =>
      if Nat.leb 2 n && Nat.leb n 4 then sum_n n x else e
  | _ => e
  end.

Definition repeat_unroll (e : expr) : expr := bottom_up repeat_rule e.
