(** Proof_StackSuffix.v —— 编译产物不改动其下的栈内容。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_StackSuffix.
Import ListNotations.

Theorem compile_stack_suffix : forall e g s rest,
  run default_fuel (compile_top e) 0 [] g = Ok s ->
  run default_fuel (compile_top e) 0 rest g = Ok (s ++ rest).
Proof.
Admitted.

Lemma suffix_pass_id : forall c, suffix_pass c = c.
Proof.
  intros c. reflexivity.
Qed.
