(** Proof_ConstProp.v —— 常量传播保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_ConstProp.
Import ListNotations.

Theorem const_prop_sound : forall g e, eval g (const_prop_top e) = eval g e.
Proof.
Admitted.
