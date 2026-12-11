(** Proof_ConstFold.v —— 常量折叠保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_ConstFold.
Import ListNotations.

Theorem const_fold_sound : forall g e, eval g (const_fold e) = eval g e.
Proof.
Admitted.

Lemma fold_rule_const : forall n, fold_rule (EConst n) = EConst n.
Proof.
Admitted.
