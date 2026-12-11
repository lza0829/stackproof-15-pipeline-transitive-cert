(** Proof_Shift.v —— 位移合并保持源端语义（含位宽边界）。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Shift.
Import ListNotations.

Theorem shift_merge_sound : forall g e, eval g (shift_merge e) = eval g e.
Proof.
Admitted.
