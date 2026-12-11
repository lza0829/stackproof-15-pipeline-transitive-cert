(** Pass_ConstFold.v —— 常量折叠：两个常量操作数的二元运算在编译期求值；运算产生故障时保留原式。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition fold_rule (e : expr) : expr :=
  match e with
  | EBin op (EConst a) (EConst b) =>
      match eval_binop op a b with
      | Ok v => EConst v
      | Err _ => e
      end
  | _ => e
  end.

Definition const_fold (e : expr) : expr := bottom_up fold_rule e.
