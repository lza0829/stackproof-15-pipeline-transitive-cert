"""源表达式直接求值 与 编译后字节码执行 的双侧对拍。

每一行结果都来自真实运行：
  源端  = lang.eval_expr(原始表达式)
  栈机端 = lang.run_vm(后处理(compile(变换(原始表达式))))
"""
from __future__ import annotations

import time

from .lang import (FAULT_TEXT, compile_top, eval_expr, run_vm, show_expr, show_instr,
                   stack_depths)
from .passes import STAGE_BY_ID, STAGES
from .samples import Sample, by_id, samples_for

SENTINEL = [901, 902]   # 用于核对「底栈保持」的预置栈内容（栈顶在前）


def _src_view(r):
    if r[0] == "ok":
        return {"status": "ok", "value": r[1], "text": f"值 {r[1]}"}
    return {"status": "err", "fault": r[1], "text": f"故障：{FAULT_TEXT.get(r[1], r[1])}"}


def _vm_view(r):
    if r[0] == "ok":
        stk = r[1]
        top = stk[0] if stk else None
        text = f"栈顶 {top}，栈深 {len(stk)}" if stk else "栈为空，栈深 0"
        return {"status": "ok", "top": top, "depth": len(stk), "stack": stk, "text": text}
    return {"status": "err", "fault": r[1], "text": f"故障：{FAULT_TEXT.get(r[1], r[1])}"}


def compare_sample(stage_id: str, sample: Sample) -> dict:
    stage = STAGE_BY_ID[stage_id]
    t0 = time.perf_counter()
    expr = sample.expr
    opt = stage.opt(expr)
    code = stage.post(compile_top(opt))
    src = eval_expr(expr, sample.env)
    vm = run_vm(code, [], sample.env)

    reason = ""
    if src[0] == "ok":
        if vm[0] != "ok":
            reason = f"源端得值 {src[1]}，栈机端故障 {FAULT_TEXT.get(vm[1], vm[1])}"
        elif vm[1] != [src[1]]:
            if vm[1] and vm[1][0] != src[1]:
                reason = f"栈顶不同：源端 {src[1]}，栈机端 {vm[1][0]}"
            else:
                reason = f"执行结束栈深为 {len(vm[1])}，应为 1"
    else:
        if vm[0] == "ok":
            reason = f"源端故障 {FAULT_TEXT.get(src[1], src[1])}，栈机端得值 {vm[1][0] if vm[1] else '空栈'}"
        elif vm[1] != src[1]:
            reason = f"故障种类不同：源端 {FAULT_TEXT.get(src[1], src[1])}，栈机端 {FAULT_TEXT.get(vm[1], vm[1])}"

    # 底栈保持：在预置栈之上执行，应得到「原结果栈 + 预置栈」
    based = run_vm(code, SENTINEL, sample.env)
    if vm[0] == "ok":
        suffix_ok = based[0] == "ok" and based[1] == vm[1] + SENTINEL
    else:
        suffix_ok = based == vm
    if not suffix_ok and not reason:
        reason = "在预置栈之上执行时，底栈内容被改动"

    depths = stack_depths(code)
    return {
        "stage": stage_id,
        "id": sample.id,
        "title": sample.title,
        "tag": sample.tag,
        "source_text": show_expr(expr),
        "opt_text": show_expr(opt),
        "rewritten": opt != expr,
        "env": list(sample.env),
        "src": _src_view(src),
        "vm": _vm_view(vm),
        "match": reason == "",
        "suffix_ok": suffix_ok,
        "reason": reason,
        "code": [{"idx": i, "text": show_instr(ins), "depth": depths[i]} for i, ins in enumerate(code)],
        "elapsed_us": int((time.perf_counter() - t0) * 1e6),
    }


def compare_stage(stage_id: str, sample_ids=None) -> list[dict]:
    pool = samples_for(stage_id)
    if sample_ids:
        pool = [s for s in pool if s.id in sample_ids]
    return [compare_sample(stage_id, s) for s in pool]


def trace_sample(stage_id: str, sample_id: str) -> dict | None:
    s = by_id(sample_id)
    if s is None:
        return None
    stage = STAGE_BY_ID[stage_id]
    code = stage.post(compile_top(stage.opt(s.expr)))
    steps: list = []
    res = run_vm(code, [], s.env, trace=steps)
    return {
        "stage": stage_id, "sample_id": s.id, "title": s.title,
        "steps": steps, "final": _vm_view(res),
    }


def stage_summary(stage_id: str) -> dict:
    rows = compare_stage(stage_id)
    bad = [r for r in rows if not r["match"]]
    return {
        "stage": stage_id,
        "total": len(rows),
        "matched": len(rows) - len(bad),
        "normal_total": sum(1 for r in rows if r["tag"] == "normal"),
        "boundary_total": sum(1 for r in rows if r["tag"] == "boundary"),
        "mismatched_ids": [r["id"] for r in bad],
    }


def compare_all() -> dict:
    return {s.id: stage_summary(s.id) for s in STAGES}
