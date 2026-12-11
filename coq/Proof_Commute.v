(** Proof_Commute.v —— 交换律重排保持源端语义（含故障顺序）。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Commute.
Import ListNotations.

Theorem commute_sound : forall g e, eval g (commute_pass e) = eval g e.
Proof.
Admitted.
