(** Pass_CmpNegate.v —— 比较取反融合：逻辑非作用于比较时改写为互补比较，须保持等号边界。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition cmpneg_rule (e : expr) : expr :=
  match e with
  | ENot (EBin OpLt a b) => if total a && total b then EBin OpLe b a else e
  | ENot (EBin OpLe a b) => if total a && total b then EBin OpLt b a else e
  | _ => e
  end.

Definition cmp_negate (e : expr) : expr := bottom_up cmpneg_rule e.
