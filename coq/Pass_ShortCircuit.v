(** Pass_ShortCircuit.v —— 布尔短路：左操作数为常量时，直接决定结果或退化为右操作数的布尔规范化。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition sc_rule (e : expr) : expr :=
  match e with
  | EAnd (EConst 0) _ => EConst 0
  | EAnd (EConst _) b => ENot (ENot b)
  | EOr (EConst 0) b => ENot (ENot b)
  | EOr (EConst _) _ => EConst 1
  | _ => e
  end.

Definition short_circuit (e : expr) : expr := bottom_up sc_rule e.
