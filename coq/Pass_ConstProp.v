(** Pass_ConstProp.v —— 跨绑定常量传播：沿 let 链记录已知常量，按下标把变量替换为常量。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile.
Import ListNotations.

Fixpoint const_prop (known : list (option nat)) (e : expr) : expr :=
  match e with
  | EConst _ => e
  | EVar i =>
      match nth_error known i with
      | Some (Some k) => EConst k
      | _ => e
      end
  | EBin op a b => EBin op (const_prop known a) (const_prop known b)
  | ELet a b =>
      let a' := const_prop known a in
      ELet a' (const_prop ((match a' with EConst k => Some k | _ => None end) :: known) b)
  | EIf c t f => EIf (const_prop known c) (const_prop known t) (const_prop known f)
  | EAnd a b => EAnd (const_prop known a) (const_prop known b)
  | EOr a b => EOr (const_prop known a) (const_prop known b)
  | ENot a => ENot (const_prop known a)
  end.

Definition const_prop_top (e : expr) : expr := const_prop [] e.
