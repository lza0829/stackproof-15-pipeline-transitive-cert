# 栈码证明（stackproof）· 编译变换核验底座

小型表达式编译器的形式化核验工程：**源表达式 → 优化变换 → 栈式字节码 → 虚拟机执行**，
同时用 Coq 8.18 证明变换保持语义，并用样本对拍在源端与栈机端交叉验证。

| 项目 | 内容 |
| --- | --- |
| 前端工作台 | http://localhost:8070 （React + Vite，上下分屏核验工作台） |
| 后端核验接口 | http://localhost:13070 （Python 3.12 / FastAPI） |
| 形式化工程 | `coq/`（`coqc` 编译，`coqchk` 内核依赖校验） |
| 样本对拍引擎 | `verifier/`（与 Coq 定义逐条同构的 Python 求值器与虚拟机） |

## 目录

```
coq/        Types.v Env.v Expr.v StackMachine.v Compile.v   基础定义与基础编译
            Pass_*.v / Proof_*.v                            16 个变换阶段的变换与定理
            Proof_Base.v                                    已闭合的冒烟定理（零 Admitted）
            Makefile _CoqProject                            逐文件 coqc 编译
verifier/   lang.py passes.py samples.py compare.py         求值、变换、样本、双侧对拍
            smoke.py coq_crosscheck.py                      命令行对拍、与 Coq 的同源核对
backend/    FastAPI 服务与 Dockerfile（镜像内含 Coq 8.18）
frontend/   Vite + React 工作台与 nginx 配置
data/       核验状态持久化目录（verify_state.json、reports/）
```

## 变换阶段（16 个）

00 基础算术编译 · 01 常量折叠 · 02 栈后缀保持 · 03 布尔短路 · 04 局部绑定内联 · 05 除零与代数消去 ·
06 窥孔优化 · 07 位移合并 · 08 死分支剪枝 · 09 交换律重排 · 10 常量传播 · 11 比较取反融合 ·
12 公共子式共享 · 13 有界重复展开 · 14 定长暂存槽 · 15 多遍串联。

阶段 00 的 `Proof_Base.v` 已完全闭合：`coqc` 可生成 `.vo`，`coqchk` 核查零公理。
其余阶段的变换函数在 Coq 与 Python 两侧均已实现且样本对拍全绿，
但 `Proof_*.v` 中的等价性定理保持 `Admitted`，等待证明工作补全。

## 启动

```
docker compose up -d --build
```

- 前端 8070，后端 13070；`coq/`、`verifier/`、`backend/app/`、`data/` 以卷挂载，改动后无需重建镜像。
- 后端镜像基于 `coqorg/coq:8.18`，内置 `coqc`、`coqchk`、`make` 与 Python 3.12。
- 核验状态写入 `data/verify_state.json`，服务重启后自动重读。

不使用 Docker 时：本机安装 Coq 8.18 与 Python 3.12，执行
`pip install -r backend/requirements.txt`，再在 `backend/` 下运行
`uvicorn app.main:app --port 13070`；前端 `cd frontend && npm install && npm run dev`。

## 冒烟路径

容器内（或本机已装 Coq 8.18）：

```
docker compose exec backend bash -lc "cd /app && make verify-smoke"
```

`make verify-smoke` 依次完成：

1. `coqc --version`，确认 Coq 8.18 可用；
2. `coqc` 编译 `Types Env Expr StackMachine Compile Pass_Base Proof_Base`，生成 `.vo`；
   `coqchk` 核查 `Stackproof.Proof_Base` 的内核依赖；
3. `python -m verifier.smoke --stage base`：基础阶段的常规样本与边界样本，源端求值与字节码执行逐条对拍；
4. `python -m verifier.coq_crosscheck`：把全部样本交给 Coq 的 `vm_compute` 求值，与 Python 结果逐项比较，
   防止评估器偏离 Coq 定义。

说明：Coq 的 `nat` 是一元自然数，`vm_compute` 无法计算 2 的数十次方量级的数值，
所以同源核对会自动跳过数值超过 50000 的样本（目前为 b12、b13、b14 三个位移边界样本），这些样本仍由 Python 侧完整核验。

只看样本对拍（无需 Coq）：`make compare`，对全部 16 个阶段运行 `python -m verifier.smoke --all`。

## 工作台走查

1. 打开 http://localhost:8070 ，「变换阶段总览」列出 16 个阶段。
2. 点击「执行样本对拍」：「源式与字节码对照」「虚拟机步进轨迹」「样本对拍与反例表」出现真实数据；
   点击对拍表中任意一行，可切换对照与轨迹。
3. 点击「运行定理编译」：`coqc` 真实编译当前阶段的 `Proof_*.v`，「定理编译状态」显示结果与诊断。
4. 点击「核查证明依赖」：`coqchk` 与源码扫描给出未证占位、公理与依赖闭包；阶段 00 通过，其余阶段显示待证。
5. 点击「运行全套回归」「导出文本核验报告」：回归表与纯文本报告出现，同时下载报告文件。
6. 重启后端（`docker compose restart backend`）后刷新页面，核验结果与计数仍然保留。

## 观察边界反例（可复现的坏现象）

每个变换阶段内置了一个已知缺陷变体，默认关闭。设置环境变量即可启用，用来观察源端与栈机端结果分歧：

```
STACKPROOF_DEFECTS=constfold python -m verifier.smoke --stage constfold
docker compose up -d   # 使用 STACKPROOF_DEFECTS=constfold 环境变量重新启动后端
```

可选值：`constfold shortcircuit letshadow divmod peephole shift deadbranch commute constprop cmpnegate cse repeat`
（逗号分隔）。例如 `constfold` 会让 `2-5` 在源端报“无符号减法下溢”，在栈机端却得到 `0`。

## 接口

| 方法与路径 | 作用 |
| --- | --- |
| `GET /api/health` | 服务与 Coq 工具链状态 |
| `GET /api/state` | 工作台完整状态（阶段总览、最近一次对拍、回归、报告） |
| `GET /api/samples` | 内置样本清单 |
| `GET /api/trace?stage=&sample_id=` | 指定样本的虚拟机步进轨迹 |
| `POST /api/evaluate/run` | 样本对拍，体：`{"stage": "constfold", "sample_id": null}` |
| `POST /api/proof/compile` | `coqc` 编译阶段定理，体：`{"stage": "base"}`，`"all"` 表示全部模块 |
| `POST /api/proof/check-deps` | `coqchk` 与源码扫描，体：`{"stage": "base"}` |
| `POST /api/regression/run` | 跨阶段回归 |
| `POST /api/report/export` | 生成纯文本核验报告 |
| `POST /api/workspace/reload` | 重新加载工作区并刷新闭合进度 |

## 联合验收口径

同一轮核验同时满足：定理 `coqc` 编译通过；依赖闭包零 `Admitted`、零 `Axiom`/`Parameter` 且 `coqchk` 通过；
源端求值、栈顶结果与栈深三者在常规与边界样本上吻合；其余已闭合阶段回归全绿，
单次编译加核验耗时不超过 `STACKPROOF_BUDGET_MS`（默认 15000 毫秒）。
