(** Expr.v —— 源表达式语法与求值规约。
    求值顺序固定为从左到右；条件与短路运算只求值被选中的分支。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env.
Import ListNotations.

Inductive expr : Type :=
  | EConst : nat -> expr
  | EVar : nat -> expr
  | EBin : binop -> expr -> expr -> expr
  | ELet : expr -> expr -> expr
  | EIf : expr -> expr -> expr -> expr
  | EAnd : expr -> expr -> expr
  | EOr : expr -> expr -> expr
  | ENot : expr -> expr.

Fixpoint eval (g : env) (e : expr) : result nat :=
  match e with
  | EConst n => Ok n
  | EVar i => lookup g i
  | EBin op a b =>
      match eval g a with
      | Err f => Err f
      | Ok x =>
          (match eval g b with
           | Err f => Err f
           | Ok y => eval_binop op x y
           end)
      end
  | ELet a b =>
      match eval g a with
      | Err f => Err f
      | Ok x => eval (x :: g) b
      end
  | EIf c t f =>
      match eval g c with
      | Err x => Err x
      | Ok v => if Nat.eqb v 0 then eval g f else eval g t
      end
  | EAnd a b =>
      match eval g a with
      | Err f => Err f
      | Ok x =>
          if Nat.eqb x 0 then Ok 0
          else (match eval g b with
                | Err f => Err f
                | Ok y => Ok (b2n (negb (Nat.eqb y 0)))
                end)
      end
  | EOr a b =>
      match eval g a with
      | Err f => Err f
      | Ok x =>
          if Nat.eqb x 0
          then (match eval g b with
                | Err f => Err f
                | Ok y => Ok (b2n (negb (Nat.eqb y 0)))
                end)
          else Ok 1
      end
  | ENot a =>
      match eval g a with
      | Err f => Err f
      | Ok x => Ok (b2n (Nat.eqb x 0))
      end
  end.

(** ---- 各变换阶段共用的语法工具 ---- *)

(** 自底向上应用局部重写规则。 *)
Fixpoint bottom_up (r : expr -> expr) (e : expr) : expr :=
  r (match e with
     | EConst _ => e
     | EVar _ => e
     | EBin op a b => EBin op (bottom_up r a) (bottom_up r b)
     | ELet a b => ELet (bottom_up r a) (bottom_up r b)
     | EIf c t f => EIf (bottom_up r c) (bottom_up r t) (bottom_up r f)
     | EAnd a b => EAnd (bottom_up r a) (bottom_up r b)
     | EOr a b => EOr (bottom_up r a) (bottom_up r b)
     | ENot a => ENot (bottom_up r a)
     end).

(** 表达式一定不会产生故障（保守判定）。 *)
Fixpoint total (e : expr) : bool :=
  match e with
  | EConst _ => true
  | EVar _ => false
  | EBin op a b =>
      match op with
      | OpAdd | OpMul | OpLt | OpLe | OpEq => total a && total b
      | _ => false
      end
  | ELet _ _ => false
  | EIf c t f => total c && total t && total f
  | EAnd a b => total a && total b
  | EOr a b => total a && total b
  | ENot a => total a
  end.

Fixpoint height (e : expr) : nat :=
  match e with
  | EConst _ => 1
  | EVar _ => 1
  | EBin _ a b => S (Nat.max (height a) (height b))
  | ELet a b => S (Nat.max (height a) (height b))
  | EIf c t f => S (Nat.max (height c) (Nat.max (height t) (height f)))
  | EAnd a b => S (Nat.max (height a) (height b))
  | EOr a b => S (Nat.max (height a) (height b))
  | ENot a => S (height a)
  end.

Fixpoint expr_eqb (a b : expr) : bool :=
  match a, b with
  | EConst x, EConst y => Nat.eqb x y
  | EVar x, EVar y => Nat.eqb x y
  | EBin o1 a1 b1, EBin o2 a2 b2 =>
      Nat.eqb (binop_code o1) (binop_code o2) && expr_eqb a1 a2 && expr_eqb b1 b2
  | ELet a1 b1, ELet a2 b2 => expr_eqb a1 a2 && expr_eqb b1 b2
  | EIf c1 t1 f1, EIf c2 t2 f2 => expr_eqb c1 c2 && expr_eqb t1 t2 && expr_eqb f1 f2
  | EAnd a1 b1, EAnd a2 b2 => expr_eqb a1 a2 && expr_eqb b1 b2
  | EOr a1 b1, EOr a2 b2 => expr_eqb a1 a2 && expr_eqb b1 b2
  | ENot a1, ENot a2 => expr_eqb a1 a2
  | _, _ => false
  end.

(** 把深度 d 处的绑定替换为常量 k，并把更外层下标整体减一。 *)
Fixpoint subst0 (d k : nat) (e : expr) : expr :=
  match e with
  | EConst _ => e
  | EVar i =>
      if Nat.eqb i d then EConst k
      else if Nat.ltb d i then EVar (i - 1)
      else e
  | EBin op a b => EBin op (subst0 d k a) (subst0 d k b)
  | ELet a b => ELet (subst0 d k a) (subst0 (S d) k b)
  | EIf c t f => EIf (subst0 d k c) (subst0 d k t) (subst0 d k f)
  | EAnd a b => EAnd (subst0 d k a) (subst0 d k b)
  | EOr a b => EOr (subst0 d k a) (subst0 d k b)
  | ENot a => ENot (subst0 d k a)
  end.
