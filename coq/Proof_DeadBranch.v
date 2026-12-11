(** Proof_DeadBranch.v —— 死分支剪枝保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_DeadBranch.
Import ListNotations.

Theorem dead_branch_sound : forall g e, eval g (dead_branch e) = eval g e.
Proof.
Admitted.
