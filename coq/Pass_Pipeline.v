(** Pass_Pipeline.v —— 多遍串联：按固定顺序串联各表达式级变换。 *)
From Coq Require Import Arith List Bool.
From Stackproof Require Import Types Env Expr StackMachine Compile Pass_ConstFold Pass_ShortCircuit Pass_LetShadow Pass_DivMod Pass_Shift Pass_DeadBranch Pass_Commute Pass_ConstProp Pass_CmpNegate Pass_CSE Pass_Repeat.
Import ListNotations.

Definition pipeline (e : expr) : expr :=
  repeat_unroll
    (cse_pass
      (cmp_negate
        (const_prop_top
          (commute_pass
            (dead_branch
              (shift_merge
                (divmod_pass
                  (let_shadow
                    (short_circuit
                      (const_fold e)))))))))).
