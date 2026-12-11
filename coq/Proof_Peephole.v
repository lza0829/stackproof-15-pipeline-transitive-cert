(** Proof_Peephole.v —— 窥孔优化保持字节码执行结果。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Peephole.
Import ListNotations.

Theorem peephole_sound : forall e g v,
  eval g e = Ok v ->
  exists fuel, run fuel (peephole (compile_top e)) 0 [] g = Ok [v].
Proof.
Admitted.
