(** Pass_CSE.v —— 公共子式共享：左右操作数相同的非原子子式只求值一次，存入局部槽后引用两次。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition is_atom (e : expr) : bool :=
  match e with
  | EConst _ => true
  | EVar _ => true
  | _ => false
  end.

Definition cse_rule (e : expr) : expr :=
  match e with
  | EBin op a b =>
      if expr_eqb a b && negb (is_atom a)
      then ELet a (EBin op (EVar 0) (EVar 0)) else e
  | _ => e
  end.

Definition cse_pass (e : expr) : expr := bottom_up cse_rule e.
