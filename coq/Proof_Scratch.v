(** Proof_Scratch.v —— 暂存槽读写的长度不变式。
    证明目标待补全（Admitted）；闭合后须通过 coqc 与 coqchk 核查。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_Scratch.
Import ListNotations.

Lemma set_nth_length : forall l i v, length (set_nth l i v) = length l.
Proof.
Admitted.

Lemma scratch_index_ok_lt : forall i, scratch_index_ok i = true -> i < scratch_size.
Proof.
  intros i H. unfold scratch_index_ok in H.
  apply Nat.ltb_lt in H. exact H.
Qed.
