# stackproof 顶层构建入口。Coq 步骤需要 coqc / coqchk 8.18（后端容器内已安装）。
PY ?= python3
COQ_DIR := coq

.PHONY: verify-smoke coq-all coq-smoke compare crosscheck up down clean

# 冒烟：coqc 生成 .vo → coqchk 核查小定理 → 源端与栈机样本对拍 → 与 Coq 同源核对
verify-smoke:
	@echo "== 1/4 coqc 版本 =="
	coqc --version
	@echo "== 2/4 coqc 编译基础模块并生成 .vo，coqchk 核查 Proof_Base =="
	$(MAKE) -C $(COQ_DIR) smoke chk-smoke
	@echo "== 3/4 样本对拍（基础阶段）=="
	$(PY) -m verifier.smoke --stage base
	@echo "== 4/4 与 Coq 同源核对 =="
	$(PY) -m verifier.coq_crosscheck
	@echo "verify-smoke 通过"

coq-all:
	$(MAKE) -C $(COQ_DIR) all

coq-smoke:
	$(MAKE) -C $(COQ_DIR) smoke chk-smoke

compare:
	$(PY) -m verifier.smoke --all

crosscheck:
	$(PY) -m verifier.coq_crosscheck

up:
	docker compose up -d --build

down:
	docker compose down

clean:
	$(MAKE) -C $(COQ_DIR) clean
