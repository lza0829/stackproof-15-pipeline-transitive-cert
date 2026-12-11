(** Proof_LetShadow.v —— 常量 let 内联保持源端语义（含同名遮蔽下标重排）。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_LetShadow.
Import ListNotations.

Theorem let_shadow_sound : forall g e, eval g (let_shadow e) = eval g e.
Proof.
Admitted.
