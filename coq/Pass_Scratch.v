(** Pass_Scratch.v —— 定长暂存槽：Env.v 提供固定大小暂存槽的读写与越界故障；本阶段变换待特性题补全。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Definition scratch_pass (e : expr) : expr := e.

Definition scratch_index_ok (i : nat) : bool := Nat.ltb i scratch_size.
