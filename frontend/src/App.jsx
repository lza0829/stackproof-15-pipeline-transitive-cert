import React, { useCallback, useEffect, useMemo, useState } from 'react'

async function api(path, method = 'GET', body) {
  const res = await fetch(path, {
    method,
    headers: body ? { 'Content-Type': 'application/json' } : undefined,
    body: body ? JSON.stringify(body) : undefined,
  })
  if (!res.ok) {
    let msg = `${res.status}`
    try { msg = (await res.json()).detail || msg } catch { /* 忽略 */ }
    throw new Error(msg)
  }
  return res.json()
}

const stateText = (s) => (s === true ? '通过' : s === false ? '未通过' : '未运行')
const stateCls = (s) => (s === true ? 'ok' : s === false ? 'bad' : 'idle')

function Badge({ state, text }) {
  return <span className={`badge ${stateCls(state)}`}>{text ?? stateText(state)}</span>
}

function Panel({ title, note, dark, className = '', children }) {
  return (
    <section className={`panel ${dark ? 'dark' : ''} ${className}`}>
      <header className="panel-head">
        <h2>{title}</h2>
        {note && <span className="panel-note">{note}</span>}
      </header>
      <div className="panel-body">{children}</div>
    </section>
  )
}

const ms = (v) => (v == null ? '—' : `${v} 毫秒`)

export default function App() {
  const [st, setSt] = useState(null)
  const [stage, setStage] = useState('base')
  const [cmp, setCmp] = useState(null)       // { stage, summary, rows, trace }
  const [selId, setSelId] = useState(null)
  const [trace, setTrace] = useState(null)
  const [busy, setBusy] = useState('')
  const [msg, setMsg] = useState({ kind: 'idle', text: '正在读取工作区状态…' })

  const refresh = useCallback(async () => {
    const s = await api('/api/state')
    setSt(s)
    return s
  }, [])

  // 首次加载：读取后端持久化的核验状态
  useEffect(() => {
    refresh()
      .then((s) => {
        setStage(s.selected_stage || 'base')
        if (s.last_compare) {
          setCmp(s.last_compare)
          setTrace(s.last_compare.trace)
          setSelId(s.last_compare.trace?.sample_id ?? null)
        }
        setMsg({ kind: 'ok', text: `已读取工作区状态（上次更新 ${s.updated_at || '尚无记录'}）` })
      })
      .catch((e) => setMsg({ kind: 'bad', text: `后端不可达：${e.message}` }))
  }, [refresh])

  const run = async (name, fn) => {
    setBusy(name)
    setMsg({ kind: 'idle', text: `${name}执行中…` })
    try {
      const text = await fn()
      setMsg({ kind: 'ok', text: text || `${name}完成` })
    } catch (e) {
      setMsg({ kind: 'bad', text: `${name}失败：${e.message}` })
    } finally {
      setBusy('')
    }
  }

  const doReload = () => run('重新加载工作区', async () => {
    const s = await api('/api/workspace/reload', 'POST')
    setSt(s)
    if (s.last_compare) { setCmp(s.last_compare); setTrace(s.last_compare.trace) }
    return '工作区已重新加载，阶段闭合进度已按磁盘源码刷新'
  })

  const doCompare = () => run('执行样本对拍', async () => {
    const r = await api('/api/evaluate/run', 'POST', { stage })
    setCmp({ stage: r.stage, summary: r.summary, rows: r.rows, trace: r.trace })
    setTrace(r.trace)
    setSelId(r.trace?.sample_id ?? null)
    await refresh()
    const m = r.summary
    return `对拍完成：${m.total} 条样本，吻合 ${m.matched} 条，不吻合 ${m.mismatched} 条，耗时 ${r.elapsed_ms} 毫秒`
  })

  const doCompile = () => run('运行定理编译', async () => {
    const r = await api('/api/proof/compile', 'POST', { stage })
    await refresh()
    return r.ok ? `定理编译通过（${r.elapsed_ms} 毫秒）` : '定理编译未通过，诊断见「定理编译状态」'
  })

  const doDeps = () => run('核查证明依赖', async () => {
    const r = await api('/api/proof/check-deps', 'POST', { stage })
    await refresh()
    return r.ok ? '依赖核查通过：零未证占位、零公理' : `依赖核查未通过：未证占位 ${r.admitted}，公理或参数 ${r.axioms}`
  })

  const doRegression = () => run('运行全套回归', async () => {
    const r = await api('/api/regression/run', 'POST')
    await refresh()
    return r.ok ? '全套回归通过' : '全套回归未通过，详情见「回归测试套件」'
  })

  const doExport = () => run('导出文本核验报告', async () => {
    const r = await api('/api/report/export', 'POST')
    await refresh()
    const blob = new Blob([r.text], { type: 'text/plain;charset=utf-8' })
    const a = document.createElement('a')
    a.href = URL.createObjectURL(blob)
    a.download = r.file
    a.click()
    URL.revokeObjectURL(a.href)
    return `报告已生成：${r.file}`
  })

  const pickSample = async (id) => {
    setSelId(id)
    try {
      setTrace(await api(`/api/trace?stage=${stage}&sample_id=${id}`))
    } catch (e) {
      setMsg({ kind: 'bad', text: `读取步进轨迹失败：${e.message}` })
    }
  }

  const stageRow = useMemo(() => st?.stages.find((s) => s.id === stage), [st, stage])
  const selRow = useMemo(() => cmp?.rows?.find((r) => r.id === selId) ?? null, [cmp, selId])
  const cmpForStage = cmp && cmp.stage === stage ? cmp : null
  const gates = stageRow?.gates

  return (
    <div className="app">
      {/* ===== 顶部工具栏 ===== */}
      <header className="toolbar">
        <div className="brand">
          <strong>栈码证明</strong>
          <span>编译变换核验工作台</span>
        </div>
        <label className="stage-select">
          编译变换阶段
          <select value={stage} onChange={(e) => setStage(e.target.value)}>
            {st?.stages.map((s) => (
              <option key={s.id} value={s.id}>{String(s.no).padStart(2, '0')} {s.name}</option>
            ))}
          </select>
        </label>
        <div className="actions">
          <button disabled={!!busy} onClick={doReload}>重新加载工作区</button>
          <button disabled={!!busy} className="primary" onClick={doCompare}>执行样本对拍</button>
          <button disabled={!!busy} className="primary" onClick={doCompile}>运行定理编译</button>
          <button disabled={!!busy} className="primary" onClick={doDeps}>核查证明依赖</button>
          <button disabled={!!busy} onClick={doRegression}>运行全套回归</button>
          <button disabled={!!busy} onClick={doExport}>导出文本核验报告</button>
        </div>
        <div className="gatebar">
          {gates?.items.map((g) => (
            <div key={g.key} className={`gate ${stateCls(g.state)}`}>
              <span>{g.name}</span><b>{stateText(g.state)}</b>
            </div>
          ))}
          <div className={`gate total ${gates?.overall === '通过' ? 'ok' : gates?.overall === '未通过' ? 'bad' : 'idle'}`}>
            <span>联合门禁</span><b>{gates?.overall ?? '未验证'}</b>
          </div>
        </div>
      </header>
      <div className={`statusline ${msg.kind}`}>
        {busy ? '⏳ ' : ''}{msg.text}
        {st && (
          <span className="statusline-r">
            {st.coq.available ? st.coq.version : 'Coq 工具链不可用（请使用后端容器）'}
            ｜ 对拍 {st.counters.compare} 次 · 编译 {st.counters.compile} 次 · 核查 {st.counters.deps} 次 · 回归 {st.counters.regression} 次
          </span>
        )}
      </div>

      <main className="workbench">
        {/* ===== 变换阶段总览 ===== */}
        <Panel title="变换阶段总览" note={`共 ${st?.stages.length ?? 0} 个阶段 · 点击行切换当前阶段`} className="overview">
          <table className="grid">
            <thead>
              <tr>
                <th>编号</th><th>阶段</th><th>主题</th><th>定理文件</th><th>未证占位</th>
                <th>定理编译</th><th>依赖核查</th><th>样本对拍</th><th>联合门禁</th>
              </tr>
            </thead>
            <tbody>
              {st?.stages.map((s) => (
                <tr key={s.id} className={s.id === stage ? 'sel' : ''} onClick={() => setStage(s.id)}>
                  <td>{String(s.no).padStart(2, '0')}</td>
                  <td>{s.name}</td>
                  <td>{s.theme}</td>
                  <td className="mono">{s.proof_file}</td>
                  <td>
                    {s.static.closed
                      ? <Badge state={true} text="已闭合" />
                      : <Badge state={false} text={`待证 ${s.static.admitted}`} />}
                  </td>
                  <td>{s.compile ? <Badge state={s.compile.ok} /> : <Badge state={null} />}</td>
                  <td>{s.deps ? <Badge state={s.deps.ok} /> : <Badge state={null} />}</td>
                  <td>
                    {s.compare
                      ? <Badge state={s.compare.mismatched === 0} text={`${s.compare.matched}/${s.compare.total} 吻合`} />
                      : <span className="muted">共 {s.samples_total} 条，未运行</span>}
                  </td>
                  <td><Badge state={s.overall === '通过' ? true : s.overall === '未通过' ? false : null} text={s.overall} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        </Panel>

        {/* ===== 上半屏：左右双视窗 ===== */}
        <div className="split upper">
          <Panel title="源式与字节码对照" dark
                 note={selRow ? `${selRow.id} ${selRow.title}` : '请先执行样本对拍'}>
            {selRow ? (
              <>
                <div className="kv"><span>源表达式</span><code>{selRow.source_text}</code></div>
                <div className="kv"><span>变换后</span>
                  <code>{selRow.opt_text}{selRow.rewritten ? '' : '（本阶段未改写）'}</code></div>
                <div className="kv"><span>初始环境</span><code>[{selRow.env.join(', ')}]</code></div>
                <table className="grid code-table">
                  <thead><tr><th>位置</th><th>指令</th><th>静态栈深</th></tr></thead>
                  <tbody>
                    {selRow.code.map((c) => (
                      <tr key={c.idx}><td>{c.idx}</td><td className="mono">{c.text}</td><td>{c.depth}</td></tr>
                    ))}
                  </tbody>
                </table>
              </>
            ) : <p className="empty">点击「执行样本对拍」后，这里并排显示源表达式、变换后表达式与编译生成的栈式指令。</p>}
          </Panel>

          <Panel title="虚拟机步进轨迹" dark
                 note={trace ? `${trace.sample_id} · ${trace.final.text}` : '尚无轨迹'}>
            {trace ? (
              <table className="grid code-table">
                <thead><tr><th>拍</th><th>位置</th><th>指令</th><th>栈顶</th><th>栈深</th><th>局部槽</th><th>故障</th></tr></thead>
                <tbody>
                  {trace.steps.map((s) => (
                    <tr key={s.step} className={s.fault ? 'fault' : ''}>
                      <td>{s.step}</td><td>{s.pc}</td><td className="mono">{s.instr}</td>
                      <td>{s.top ?? '—'}</td><td>{s.depth}</td><td>{s.locals}</td>
                      <td>{s.fault ? s.fault : ''}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            ) : <p className="empty">选择对拍表中的样本后，逐拍列出每条指令执行后的栈顶数值、栈深度与运行故障。</p>}
          </Panel>
        </div>

        {/* ===== 下半屏：三联核验面板 ===== */}
        <div className="split lower">
          <Panel title="样本对拍与反例表"
                 note={cmpForStage ? `阶段「${stageRow?.name}」 吻合 ${cmpForStage.summary.matched}/${cmpForStage.summary.total} · ${cmpForStage.summary.elapsed_ms} 毫秒` : '当前阶段尚未对拍'}>
            {cmpForStage ? (
              <table className="grid">
                <thead><tr><th>样本</th><th>类别</th><th>源表达式直接求值</th><th>编译后字节码运行</th><th>底栈</th><th>结论</th></tr></thead>
                <tbody>
                  {cmpForStage.rows.map((r) => (
                    <tr key={r.id} className={`${r.id === selId ? 'sel' : ''} ${r.match ? '' : 'badrow'}`}
                        onClick={() => pickSample(r.id)}>
                      <td title={r.source_text}>{r.id} {r.title}</td>
                      <td>{r.tag === 'normal' ? '常规' : '边界冲突'}</td>
                      <td>{r.src.text}</td>
                      <td>{r.vm.text}</td>
                      <td>{r.suffix_ok ? '保持' : '被改动'}</td>
                      <td>{r.match ? <Badge state={true} text="吻合" /> : <Badge state={false} text="不吻合" />}
                        {!r.match && <div className="reason">{r.reason}</div>}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            ) : <p className="empty">执行样本对拍后，这里列出常规样本与边界冲突样本在源端与栈机端的结果差异。</p>}
          </Panel>

          <Panel title="定理编译状态" dark
                 note={stageRow?.compile ? `${stageRow.compile.at} · ${ms(stageRow.compile.elapsed_ms)}` : '未运行'}>
            {stageRow?.compile ? (
              <>
                <div className="line"><span>目标</span><code>{stageRow.proof_file}（含依赖闭包）</code></div>
                <div className="line"><span>coqc 结果</span><Badge state={stageRow.compile.ok} />
                  {stageRow.compile.within_budget === false && <Badge state={false} text="超出耗时门槛" />}</div>
                <div className="line"><span>主定理</span><code>{stageRow.theorem}</code></div>
                {stageRow.compile.diagnostics?.length > 0 && (
                  <table className="grid code-table">
                    <thead><tr><th>文件</th><th>行</th><th>诊断信息</th></tr></thead>
                    <tbody>
                      {stageRow.compile.diagnostics.map((d, i) => (
                        <tr key={i} className="fault"><td className="mono">{d.file}</td><td>{d.line}</td><td>{d.message}</td></tr>
                      ))}
                    </tbody>
                  </table>
                )}
                <pre className="log">{stageRow.compile.log || '（coqc 无输出，编译成功）'}</pre>
              </>
            ) : <p className="empty">点击「运行定理编译」，由 coqc 真实编译当前阶段的定理文件并生成 .vo。</p>}
          </Panel>

          <Panel title="公理与依赖核查" dark
                 note={stageRow?.deps ? `${stageRow.deps.at} · ${ms(stageRow.deps.elapsed_ms)}` : '未运行'}>
            {stageRow?.deps ? (
              <>
                <div className="line"><span>核查结论</span><Badge state={stageRow.deps.ok} /></div>
                <div className="counts">
                  <div><b>{stageRow.deps.admitted}</b><span>未证占位</span></div>
                  <div><b>{stageRow.deps.axioms}</b><span>公理或参数</span></div>
                  <div><b>{stageRow.deps.kernel_axioms.length}</b><span>coqchk 内核公理</span></div>
                  <div><b>{stageRow.deps.closure.length}</b><span>依赖模块</span></div>
                </div>
                {stageRow.deps.hits.length > 0 && (
                  <table className="grid code-table">
                    <thead><tr><th>模块</th><th>行</th><th>类型</th><th>内容</th></tr></thead>
                    <tbody>
                      {stageRow.deps.hits.map((h, i) => (
                        <tr key={i} className="fault"><td className="mono">{h.module}</td><td>{h.line}</td><td>{h.kind}</td><td className="mono">{h.text}</td></tr>
                      ))}
                    </tbody>
                  </table>
                )}
                <div className="line"><span>依赖闭包</span><code>{stageRow.deps.closure.join('、')}</code></div>
                <pre className="log">{stageRow.deps.coqchk_log || '（coqchk 无输出）'}</pre>
              </>
            ) : <p className="empty">点击「核查证明依赖」，由 coqchk 审查内核依赖闭包，并扫描未证占位与新增公理。</p>}
          </Panel>
        </div>

        {/* ===== 底部：回归与报告 ===== */}
        <div className="split bottom">
          <Panel title="回归测试套件"
                 note={st?.last_regression ? `${st.last_regression.at} · ${ms(st.last_regression.elapsed_ms)}` : '未运行'}>
            {st?.last_regression ? (
              <>
                <div className="line"><span>总结论</span><Badge state={st.last_regression.ok} />
                  <span className="muted">同源核对：{st.last_regression.crosscheck.log}</span></div>
                <table className="grid">
                  <thead><tr><th>阶段</th><th>样本吻合</th><th>定理闭合</th><th>已闭合阶段编译</th></tr></thead>
                  <tbody>
                    {st.last_regression.rows.map((r) => (
                      <tr key={r.stage} className={r.mismatched_ids.length ? 'badrow' : ''}>
                        <td>{r.name}</td>
                        <td>{r.matched}/{r.total}{r.mismatched_ids.length ? `（${r.mismatched_ids.join('、')}）` : ''}</td>
                        <td>{r.closed ? '已闭合' : `待证 ${r.admitted}`}</td>
                        <td>{r.compile_ok == null ? '—' : <Badge state={r.compile_ok} />}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </>
            ) : <p className="empty">点击「运行全套回归」，跨全部阶段重跑样本，并重新编译已闭合阶段，监测上下游是否被破坏。</p>}
          </Panel>

          <Panel title="核验报告导出" dark
                 note={st?.last_report ? `${st.last_report.file}` : '未导出'}>
            {st?.last_report
              ? <pre className="log tall">{st.last_report.text}</pre>
              : <p className="empty">点击「导出文本核验报告」，生成含各门禁结论、反例摘要、依赖核查结果与累计核验计数的纯文本报告。</p>}
          </Panel>
        </div>
      </main>
    </div>
  )
}
