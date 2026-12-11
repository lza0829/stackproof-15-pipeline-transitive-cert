(** Proof_CmpNegate.v —— 比较取反融合保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_CmpNegate.
Import ListNotations.

Theorem cmp_negate_sound : forall g e, eval g (cmp_negate e) = eval g e.
Proof.
Admitted.
