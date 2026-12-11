(** Pass_DeadBranch.v —— 条件死分支剪枝：条件为常量时只保留被选中的分支。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition dead_rule (e : expr) : expr :=
  match e with
  | EIf (EConst k) t f => if Nat.eqb k 0 then f else t
  | _ => e
  end.

Definition dead_branch (e : expr) : expr := bottom_up dead_rule e.
