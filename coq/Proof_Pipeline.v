(** Proof_Pipeline.v —— 串联后的表达式变换与字节码执行整体等价。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Pipeline Pass_Peephole.
Import ListNotations.

Theorem pipeline_sound : forall g e, eval g (pipeline e) = eval g e.
Proof.
Admitted.

Theorem pipeline_vm_sound : forall e g v,
  eval g e = Ok v ->
  exists fuel, run fuel (peephole (compile_top (pipeline e))) 0 [] g = Ok [v].
Proof.
Admitted.
