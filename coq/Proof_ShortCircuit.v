(** Proof_ShortCircuit.v —— 短路改写保持源端语义。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_ShortCircuit.
Import ListNotations.

Theorem short_circuit_sound : forall g e, eval g (short_circuit e) = eval g e.
Proof.
Admitted.
