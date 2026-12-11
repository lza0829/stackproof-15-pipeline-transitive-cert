(** Env.v —— 变量环境（de Bruijn 下标，0 为最内层绑定）与定长暂存槽。 *)
From Coq Require Import Arith List.
From Stackproof Require Import Types.
Import ListNotations.

Definition env := list nat.

Definition lookup (g : env) (i : nat) : result nat :=
  match nth_error g i with
  | Some v => Ok v
  | None => Err FaultUnbound
  end.

(** 定长暂存槽：固定 scratch_size 个单元，越界访问产生 FaultScratch。 *)
Definition scratch_size : nat := 8.
Definition scratch := list nat.
Definition scratch_empty : scratch := repeat 0 scratch_size.

Fixpoint set_nth (l : list nat) (i v : nat) : list nat :=
  match l, i with
  | [], _ => []
  | _ :: t, 0 => v :: t
  | h :: t, S j => h :: set_nth t j v
  end.

Definition scratch_get (s : scratch) (i : nat) : result nat :=
  if Nat.ltb i scratch_size
  then (match nth_error s i with Some v => Ok v | None => Err FaultScratch end)
  else Err FaultScratch.

Definition scratch_set (s : scratch) (i v : nat) : result scratch :=
  if Nat.ltb i scratch_size then Ok (set_nth s i v) else Err FaultScratch.
