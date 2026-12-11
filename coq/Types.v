(** Types.v —— 基础数值与故障类型。
    全部数值为无符号自然数（nat），位宽上限由 word_bits 约束移位。 *)
From Coq Require Import Arith List Bool.
Import ListNotations.

Definition word := nat.
Definition word_bits : nat := 32.

(** 运行故障：源端求值与栈机执行共用同一组故障构造子。 *)
Inductive fault : Type :=
  | FaultArithUnderflow   (* 无符号减法下溢 *)
  | FaultStackUnderflow   (* 栈深度不足 *)
  | FaultDivZero          (* 除数或模数为零 *)
  | FaultUnbound          (* 变量或局部槽未绑定 *)
  | FaultBadJump          (* 跳转目标标号不存在 *)
  | FaultFuel             (* 步数用尽 *)
  | FaultShift            (* 位移量不小于位宽 *)
  | FaultScratch.         (* 暂存槽下标越界 *)

Inductive result (A : Type) : Type :=
  | Ok : A -> result A
  | Err : fault -> result A.
Arguments Ok {A} _.
Arguments Err {A} _.

Inductive binop : Type :=
  | OpAdd | OpSub | OpMul | OpDiv | OpMod
  | OpLt | OpLe | OpEq | OpShl | OpShr.

Definition binop_code (op : binop) : nat :=
  match op with
  | OpAdd => 0 | OpSub => 1 | OpMul => 2 | OpDiv => 3 | OpMod => 4
  | OpLt => 5 | OpLe => 6 | OpEq => 7 | OpShl => 8 | OpShr => 9
  end.

Definition b2n (b : bool) : nat := if b then 1 else 0.

(** 无符号二元运算：减法下溢、除零、位移越界均产生故障。 *)
Definition eval_binop (op : binop) (x y : nat) : result nat :=
  match op with
  | OpAdd => Ok (x + y)
  | OpSub => if Nat.ltb x y then Err FaultArithUnderflow else Ok (x - y)
  | OpMul => Ok (x * y)
  | OpDiv => if Nat.eqb y 0 then Err FaultDivZero else Ok (Nat.div x y)
  | OpMod => if Nat.eqb y 0 then Err FaultDivZero else Ok (Nat.modulo x y)
  | OpLt => Ok (b2n (Nat.ltb x y))
  | OpLe => Ok (b2n (Nat.leb x y))
  | OpEq => Ok (b2n (Nat.eqb x y))
  | OpShl => if Nat.leb word_bits y then Err FaultShift else Ok (x * Nat.pow 2 y)
  | OpShr => if Nat.leb word_bits y then Err FaultShift else Ok (Nat.div x (Nat.pow 2 y))
  end.
