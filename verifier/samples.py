"""内置对拍样本：常规样本适用于全部阶段，边界冲突样本只对指定阶段启用。

样本只给出源表达式与初始局部环境；期望结果不在此处写死，
由 compare.py 同时运行源端求值与字节码执行后比较得出。
"""
from __future__ import annotations

from dataclasses import dataclass, field

from .lang import AND, B, C, IF, LET, NOT, OR, V


@dataclass(frozen=True)
class Sample:
    id: str
    title: str
    tag: str                      # normal | boundary
    expr: tuple
    env: tuple = ()
    stages: tuple = field(default=())   # 边界样本适用阶段；空表示全部阶段


def S(id, title, tag, expr, env=(), stages=()):
    return Sample(id, title, tag, expr, tuple(env), tuple(stages))


SAMPLES: list[Sample] = [
    # ---- 常规样本 ----
    S("n01", "加乘混合 1+2*3", "normal", B("add", C(1), B("mul", C(2), C(3)))),
    S("n02", "减法 10-3", "normal", B("sub", C(10), C(3))),
    S("n03", "嵌套括号 (2+3)*(4+5)", "normal", B("mul", B("add", C(2), C(3)), B("add", C(4), C(5)))),
    S("n04", "局部绑定 令 x=3 于 x+x", "normal", LET(C(3), B("add", V(0), V(0)))),
    S("n05", "条件分支 若 1<2 则 10 否则 20", "normal", IF(B("lt", C(1), C(2)), C(10), C(20))),
    S("n06", "布尔与 1 且 5", "normal", AND(C(1), C(5))),
    S("n07", "布尔或 0 或 7", "normal", OR(C(0), C(7))),
    S("n08", "逻辑非 非 (3<5)", "normal", NOT(B("lt", C(3), C(5)))),
    S("n09", "左移 1<<4", "normal", B("shl", C(1), C(4))),
    S("n10", "读取外部环境 #0+#1（环境 5,7）", "normal", B("add", V(0), V(1)), env=(5, 7)),
    S("n11", "除法与取模 100/7+100%7", "normal",
      B("add", B("div", C(100), C(7)), B("mod", C(100), C(7)))),
    S("n12", "两层绑定 令 a=2 于 令 b=a+1 于 a*b", "normal",
      LET(C(2), LET(B("add", V(0), C(1)), B("mul", V(1), V(0))))),
    # ---- 边界冲突样本 ----
    S("b01", "减法下溢 2-5", "boundary", B("sub", C(2), C(5)),
      stages=("constfold", "pipeline")),
    S("b02", "下溢嵌套 (1+1)-(2+3)", "boundary", B("sub", B("add", C(1), C(1)), B("add", C(2), C(3))),
      stages=("constfold", "peephole", "pipeline")),
    S("b03", "除零后乘零 (1/0)*0", "boundary", B("mul", B("div", C(1), C(0)), C(0)),
      stages=("divmod", "pipeline")),
    S("b04", "取模一 (7%1)+0", "boundary", B("add", B("mod", C(7), C(1)), C(0)),
      stages=("divmod", "pipeline")),
    S("b05", "短路与 0 且 (1/0)", "boundary", AND(C(0), B("div", C(1), C(0))),
      stages=("shortcircuit", "pipeline")),
    S("b06", "短路或 (1/0) 或 1", "boundary", OR(B("div", C(1), C(0)), C(1)),
      stages=("shortcircuit", "pipeline")),
    S("b07", "短路或 1 或 (1/0)", "boundary", OR(C(1), B("div", C(1), C(0))),
      stages=("shortcircuit", "pipeline")),
    S("b08", "同名遮蔽 令 x=5 于 令 y=x+1 于 令 z=y*2 于 z+y", "boundary",
      LET(C(5), LET(B("add", V(0), C(1)), LET(B("mul", V(0), C(2)), B("add", V(0), V(1))))),
      stages=("letshadow", "constprop", "pipeline")),
    S("b09", "常量绑定后嵌套 令 a=4 于 令 b=a+1 于 b*a", "boundary",
      LET(C(4), LET(B("add", V(0), C(1)), B("mul", V(0), V(1)))),
      stages=("letshadow", "constprop", "pipeline")),
    S("b10", "外部变量下的内联 令 k=3 于 #1+k", "boundary",
      LET(C(3), B("add", V(1), V(0))), env=(10,),
      stages=("letshadow", "constprop", "pipeline")),
    S("b11", "位移合并不越界 (1<<3)<<4", "boundary",
      B("shl", B("shl", C(1), C(3)), C(4)), stages=("shift", "pipeline")),
    S("b12", "位移合并和等于位宽 (1<<16)<<16", "boundary",
      B("shl", B("shl", C(1), C(16)), C(16)), stages=("shift", "pipeline")),
    S("b13", "位移合并和超位宽 (3<<20)<<20", "boundary",
      B("shl", B("shl", C(3), C(20)), C(20)), stages=("shift", "pipeline")),
    S("b14", "位移量等于位宽 1<<32", "boundary", B("shl", C(1), C(32)),
      stages=("shift", "pipeline", "base")),
    S("b15", "常量条件取非 1 值 若 2 则 7 否则 9", "boundary", IF(C(2), C(7), C(9)),
      stages=("deadbranch", "pipeline")),
    S("b16", "常量条件取零 若 0 则 (1/0) 否则 9", "boundary", IF(C(0), B("div", C(1), C(0)), C(9)),
      stages=("deadbranch", "pipeline")),
    S("b17", "故障顺序 (1/0)+((2-5)+0)", "boundary",
      B("add", B("div", C(1), C(0)), B("add", B("sub", C(2), C(5)), C(0))),
      stages=("commute", "pipeline")),
    S("b18", "深浅两侧无故障 1+((2+3)+4)", "boundary",
      B("add", C(1), B("add", B("add", C(2), C(3)), C(4))), stages=("commute", "pipeline")),
    S("b19", "深度不等的故障 #0 + (2+3)", "boundary",
      B("add", V(0), B("add", C(2), C(3))), env=(), stages=("commute", "pipeline")),
    S("b20", "比较取反 非 (3<=3)", "boundary", NOT(B("le", C(3), C(3))),
      stages=("cmpnegate", "pipeline")),
    S("b21", "比较取反 非 (4<4)", "boundary", NOT(B("lt", C(4), C(4))),
      stages=("cmpnegate", "pipeline")),
    S("b22", "公共子式 (2+3)*(2+3)", "boundary",
      B("mul", B("add", C(2), C(3)), B("add", C(2), C(3))), stages=("cse", "pipeline")),
    S("b23", "公共子式在绑定内 令 x=2 于 (x+1)*(x+1)", "boundary",
      LET(C(2), B("mul", B("add", V(0), C(1)), B("add", V(0), C(1)))), stages=("cse", "pipeline")),
    S("b24", "公共子式含故障 (1/0)+(1/0)", "boundary",
      B("add", B("div", C(1), C(0)), B("div", C(1), C(0))), stages=("cse", "pipeline")),
    S("b25", "重复展开 3*(4-1)", "boundary", B("mul", C(3), B("sub", C(4), C(1))),
      stages=("repeat", "pipeline")),
    S("b26", "重复展开含故障 3*(1-4)", "boundary", B("mul", C(3), B("sub", C(1), C(4))),
      stages=("repeat", "pipeline")),
    S("b27", "零次重复含故障 0*(1/0)", "boundary", B("mul", C(0), B("div", C(1), C(0))),
      stages=("repeat", "pipeline")),
    S("b28", "条件值参与后续常量运算 (若 1<2 则 1 否则 2)+5", "boundary",
      B("add", IF(B("lt", C(1), C(2)), C(1), C(2)), C(5)), stages=("peephole", "pipeline")),
    S("b29", "条件后接常量运算 (若 1<2 则 3 否则 4)*2", "boundary",
      B("mul", IF(B("lt", C(1), C(2)), C(3), C(4)), C(2)), stages=("peephole", "pipeline")),
    S("b30", "未绑定变量 #3", "boundary", V(3), stages=("stacksuffix", "scratch", "base")),
    S("b31", "深层嵌套栈后缀 ((1+2)+(3+4))+((5+6)+(7+8))", "boundary",
      B("add", B("add", B("add", C(1), C(2)), B("add", C(3), C(4))),
        B("add", B("add", C(5), C(6)), B("add", C(7), C(8)))),
      stages=("stacksuffix", "base")),
    S("b32", "多遍串联综合 非 (((2*3)-7) < 1)", "boundary",
      NOT(B("lt", B("sub", B("mul", C(2), C(3)), C(7)), C(1))), stages=("pipeline",)),
    S("b33", "多遍串联综合 令 x=2 于 (x*3)>>1 加 (3<<2)<<2", "boundary",
      LET(C(2), B("add", B("shr", B("mul", V(0), C(3)), C(1)), B("shl", B("shl", C(3), C(2)), C(2)))),
      stages=("pipeline",)),
]


def samples_for(stage_id: str) -> list[Sample]:
    return [s for s in SAMPLES if s.tag == "normal" or not s.stages or stage_id in s.stages]


def by_id(sample_id: str) -> Sample | None:
    return next((s for s in SAMPLES if s.id == sample_id), None)
