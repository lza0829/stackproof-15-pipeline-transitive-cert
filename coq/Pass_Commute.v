(** Pass_Commute.v —— 交换律重排：两个操作数都不会产生故障时，把较深的子式放到左侧以降低栈深。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition comm_op (op : binop) : bool :=
  match op with
  | OpAdd | OpMul | OpEq => true
  | _ => false
  end.

Definition commute_rule (e : expr) : expr :=
  match e with
  | EBin op a b =>
      if comm_op op && total a && total b && Nat.ltb (height a) (height b)
      then EBin op b a else e
  | _ => e
  end.

Definition commute_pass (e : expr) : expr := bottom_up commute_rule e.
