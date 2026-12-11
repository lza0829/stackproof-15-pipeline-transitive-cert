(** Compile.v —— 源表达式到栈式字节码的基础编译。
    compile 携带标号计数器，返回字节码与新的计数器值。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine.
Import ListNotations.

Fixpoint compile (n : nat) (e : expr) : code * nat :=
  match e with
  | EConst k => ([IPush k], n)
  | EVar i => ([ILoad i], n)
  | EBin op a b =>
      let (ca, n1) := compile n a in
      let (cb, n2) := compile n1 b in
      (ca ++ cb ++ [IBin op], n2)
  | ELet a b =>
      let (ca, n1) := compile n a in
      let (cb, n2) := compile n1 b in
      (ca ++ [IBind] ++ cb ++ [IUnbind], n2)
  | ENot a =>
      let (ca, n1) := compile n a in
      (ca ++ [INot], n1)
  | EIf c t f =>
      let (cc, n1) := compile n c in
      let (ct, n2) := compile n1 t in
      let (cf, n3) := compile n2 f in
      (cc ++ [IJz n3] ++ ct ++ [IJmp (S n3); ILabel n3] ++ cf ++ [ILabel (S n3)], S (S n3))
  | EAnd a b =>
      let (ca, n1) := compile n a in
      let (cb, n2) := compile n1 b in
      (ca ++ [IJz n2] ++ cb ++ [INot; INot; IJmp (S n2); ILabel n2; IPush 0; ILabel (S n2)],
       S (S n2))
  | EOr a b =>
      let (ca, n1) := compile n a in
      let (cb, n2) := compile n1 b in
      (ca ++ [IJz n2; IPush 1; IJmp (S n2); ILabel n2] ++ cb ++ [INot; INot; ILabel (S n2)],
       S (S n2))
  end.

Definition compile_top (e : expr) : code := fst (compile 0 e).
