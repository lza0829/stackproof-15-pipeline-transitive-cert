(** Pass_Peephole.v —— 窥孔优化：只合并相邻的常量二元运算与无用的压栈弹栈对，不跨越跳转标号。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Fixpoint peephole (c : code) : code :=
  match c with
  | IPush a :: IPush b :: IBin op :: rest =>
      match eval_binop op a b with
      | Ok v => IPush v :: peephole rest
      | Err _ => IPush a :: IPush b :: IBin op :: peephole rest
      end
  | IPush _ :: IPop :: rest => peephole rest
  | i :: rest => i :: peephole rest
  | [] => []
  end.
