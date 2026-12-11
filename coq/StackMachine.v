(** StackMachine.v —— 栈式指令集与带步数上限的虚拟机执行语义。
    程序执行到末尾（pc = 长度）视为正常停机，返回最终操作数栈（栈顶在表头）。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env.
Import ListNotations.

Inductive instr : Type :=
  | IPush : nat -> instr
  | IBin : binop -> instr
  | INot : instr
  | ILoad : nat -> instr      (* 读取局部槽 *)
  | IBind : instr             (* 弹栈顶并压入局部槽 *)
  | IUnbind : instr           (* 弹出最内层局部槽 *)
  | IDup : instr
  | IPop : instr
  | ISwap : instr
  | ILabel : nat -> instr
  | IJmp : nat -> instr
  | IJz : nat -> instr.       (* 弹栈顶，为零则跳转 *)

Definition code := list instr.

Definition default_fuel : nat := 1000.

Fixpoint find_label (p : code) (l idx : nat) : option nat :=
  match p with
  | [] => None
  | ILabel l' :: rest =>
      if Nat.eqb l l' then Some idx else find_label rest l (S idx)
  | _ :: rest => find_label rest l (S idx)
  end.

Fixpoint run (fuel : nat) (p : code) (pc : nat) (stk loc : list nat) : result (list nat) :=
  match fuel with
  | 0 => Err FaultFuel
  | S fuel' =>
      if Nat.eqb pc (length p) then Ok stk
      else
        match nth_error p pc with
        | None => Err FaultBadJump
        | Some ins =>
            match ins with
            | IPush k => run fuel' p (S pc) (k :: stk) loc
            | ILoad i =>
                (match nth_error loc i with
                 | Some v => run fuel' p (S pc) (v :: stk) loc
                 | None => Err FaultUnbound
                 end)
            | IBin op =>
                (match stk with
                 | y :: x :: rest =>
                     (match eval_binop op x y with
                      | Ok v => run fuel' p (S pc) (v :: rest) loc
                      | Err f => Err f
                      end)
                 | _ => Err FaultStackUnderflow
                 end)
            | INot =>
                (match stk with
                 | x :: rest => run fuel' p (S pc) (b2n (Nat.eqb x 0) :: rest) loc
                 | [] => Err FaultStackUnderflow
                 end)
            | IBind =>
                (match stk with
                 | x :: rest => run fuel' p (S pc) rest (x :: loc)
                 | [] => Err FaultStackUnderflow
                 end)
            | IUnbind =>
                (match loc with
                 | _ :: l => run fuel' p (S pc) stk l
                 | [] => Err FaultUnbound
                 end)
            | IDup =>
                (match stk with
                 | x :: rest => run fuel' p (S pc) (x :: x :: rest) loc
                 | [] => Err FaultStackUnderflow
                 end)
            | IPop =>
                (match stk with
                 | _ :: rest => run fuel' p (S pc) rest loc
                 | [] => Err FaultStackUnderflow
                 end)
            | ISwap =>
                (match stk with
                 | x :: y :: rest => run fuel' p (S pc) (y :: x :: rest) loc
                 | _ => Err FaultStackUnderflow
                 end)
            | ILabel _ => run fuel' p (S pc) stk loc
            | IJmp l =>
                (match find_label p l 0 with
                 | Some t => run fuel' p t stk loc
                 | None => Err FaultBadJump
                 end)
            | IJz l =>
                (match stk with
                 | c :: rest =>
                     if Nat.eqb c 0
                     then (match find_label p l 0 with
                           | Some t => run fuel' p t rest loc
                           | None => Err FaultBadJump
                           end)
                     else run fuel' p (S pc) rest loc
                 | [] => Err FaultStackUnderflow
                 end)
            end
        end
  end.

(** 单条指令的栈弹出与压入个数（供栈深分析使用）。 *)
Definition instr_pops (i : instr) : nat :=
  match i with
  | IPush _ => 0 | IBin _ => 2 | INot => 1 | ILoad _ => 0 | IBind => 1
  | IUnbind => 0 | IDup => 1 | IPop => 1 | ISwap => 2
  | ILabel _ => 0 | IJmp _ => 0 | IJz _ => 1
  end.

Definition instr_pushes (i : instr) : nat :=
  match i with
  | IPush _ => 1 | IBin _ => 1 | INot => 1 | ILoad _ => 1 | IBind => 0
  | IUnbind => 0 | IDup => 2 | IPop => 0 | ISwap => 2
  | ILabel _ => 0 | IJmp _ => 0 | IJz _ => 0
  end.
