(** Proof_CSE.v —— 公共子式共享保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_CSE.
Import ListNotations.

Theorem cse_sound : forall g e, eval g (cse_pass e) = eval g e.
Proof.
Admitted.
