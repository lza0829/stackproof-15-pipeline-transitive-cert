# Coq 工程构建：由 coqc 逐文件编译，依赖关系显式列出。
COQC ?= coqc
COQCHK ?= coqchk
COQFLAGS ?= -R . Stackproof

CORE := Types Env Expr StackMachine Compile
STAGES := ConstFold StackSuffix ShortCircuit LetShadow DivMod Peephole Shift DeadBranch Commute ConstProp CmpNegate CSE Repeat Scratch Pipeline
PASSES := Pass_Base $(addprefix Pass_,$(STAGES))
PROOFS := Proof_Base $(addprefix Proof_,$(STAGES))
ALL := $(CORE) $(PASSES) $(PROOFS)

.PHONY: all smoke chk-smoke clean
all: $(addsuffix .vo,$(ALL))

smoke: Proof_Base.vo

chk-smoke: Proof_Base.vo
	$(COQCHK) -silent -o $(COQFLAGS) Stackproof.Proof_Base

%.vo: %.v
	$(COQC) $(COQFLAGS) $<

Env.vo: Types.vo
Expr.vo: Types.vo Env.vo
StackMachine.vo: Types.vo Env.vo
Compile.vo: Types.vo Env.vo Expr.vo StackMachine.vo
$(addsuffix .vo,$(PASSES)): Compile.vo
$(addsuffix .vo,$(PROOFS)): Compile.vo
Proof_Base.vo: Pass_Base.vo
$(foreach s,$(STAGES),$(eval Proof_$(s).vo: Pass_$(s).vo))
Pass_Pipeline.vo: $(addsuffix .vo,$(filter-out Pass_Pipeline,$(addprefix Pass_,$(STAGES)))) 
Proof_Pipeline.vo: Pass_Peephole.vo

clean:
	rm -f *.vo *.vok *.vos *.glob .*.aux
