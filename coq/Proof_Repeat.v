(** Proof_Repeat.v —— 有界重复展开保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Repeat.
Import ListNotations.

Theorem repeat_unroll_sound : forall g e, eval g (repeat_unroll e) = eval g e.
Proof.
Admitted.
