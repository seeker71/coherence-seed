// SVG Visualizers & Side-by-Side O0 vs O1 WAT Diff Renderer
import { escapeHtml, renderKvGrid } from './dom.js';

export function renderS3Sparkline(svg, frames, activeIdx) {
  if (!svg || frames.length < 2) return;
  const W = 460;
  const H = 92;
  const pad = 6;
  const n = frames.length;
  const maxNodes = Math.max(...frames.map((f) => f.nodes), 1);
  const maxFrames = Math.max(...frames.map((f) => f.frames), 1);
  const maxChoices = Math.max(...frames.map((f) => f.choices), 1);
  const xAt = (i) => pad + (i / (n - 1)) * (W - pad * 2);
  const yAt = (v, max) => H - pad - (v / max) * (H - pad * 2);
  const poly = (fn, max) => frames.map((f, i) => `${xAt(i).toFixed(1)},${yAt(fn(f), max).toFixed(1)}`).join(' ');
  const cx = xAt(activeIdx).toFixed(1);
  svg.innerHTML =
    `<line x1="${pad}" y1="${H - pad}" x2="${W - pad}" y2="${H - pad}" stroke="#334155" stroke-width="1"/>` +
    `<polyline fill="none" stroke="#38bdf8" stroke-width="1.8" points="${poly((f) => f.nodes, maxNodes)}"/>` +
    `<polyline fill="none" stroke="#f59e0b" stroke-width="1.8" points="${poly((f) => f.frames, maxFrames)}"/>` +
    `<polyline fill="none" stroke="#ef4444" stroke-width="1.5" points="${poly((f) => f.choices, maxChoices)}"/>` +
    `<line x1="${cx}" y1="${pad}" x2="${cx}" y2="${H - pad}" stroke="#ffffff" stroke-width="1.5" stroke-dasharray="3,2"/>` +
    `<circle cx="${cx}" cy="${yAt(frames[activeIdx].frames, maxFrames).toFixed(1)}" r="3.5" fill="#f59e0b"/>`;
}

export function renderS4FlowSvg(svg, result) {
  if (!svg || !result || !result.ok) return;
  const fb = result.fb || {};
  const rb = fb.rollbacks || 0;
  const cuts = fb.cuts || 0;
  const af = fb.afterFired || 0;
  const ad = fb.afterDropped || 0;
  const ans = escapeHtml(String(result.output?.words || '').slice(0, 26));
  const outcomeColor = result.kind === 'node' ? '#3fb97a' : result.kind === 'nothing' ? '#f0b44c' : '#f47067';
  const branchTopLabel = cuts > 0 && rb > 0
    ? `cut ×${cuts} · fail ×${rb}${ad > 0 ? ` · drop ×${ad}` : ''}`
    : cuts > 0
      ? `cut ×${cuts} (pruned siblings)`
      : rb > 0
        ? `fail ×${rb} (undo${ad > 0 ? ' + drop after×' + ad : ''})`
        : 'no rollbacks';
  const branchTopStroke = cuts > 0 ? '#f0b44c' : rb > 0 ? '#f47067' : '#475569';
  const settleLabel = af > 0 ? `after fired ×${af}` : `steps: ${fb.steps || 0}`;
  svg.innerHTML =
    `<defs><marker id="s4arr" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse"><path d="M0,1 L9,5 L0,9 z" fill="#94a3b8"/></marker></defs>` +
    `<rect x="10" y="48" width="84" height="36" rx="7" fill="#1e293b" stroke="#58a6ff" stroke-width="1.5"/>` +
    `<text x="52" y="64" text-anchor="middle" fill="#e2e8f0" font-size="10.5" font-weight="700">Offer</text>` +
    `<text x="52" y="77" text-anchor="middle" fill="#94a3b8" font-size="9">steps=${Number(fb.steps || 0)}</text>` +
    `<path d="M94,58 C120,30 142,24 166,24" fill="none" stroke="${branchTopStroke}" stroke-width="1.8" stroke-dasharray="${rb > 0 || cuts > 0 ? '4,3' : ''}" marker-end="url(#s4arr)"/>` +
    `<rect x="168" y="8" width="136" height="32" rx="7" fill="#171923" stroke="${branchTopStroke}" stroke-width="1.4"/>` +
    `<text x="236" y="28" text-anchor="middle" fill="${branchTopStroke}" font-size="9.5" font-weight="600">${escapeHtml(branchTopLabel)}</text>` +
    `<path d="M94,74 C122,96 142,102 166,102" fill="none" stroke="#3fb97a" stroke-width="1.8" marker-end="url(#s4arr)"/>` +
    `<rect x="168" y="86" width="136" height="32" rx="7" fill="#11241c" stroke="#3fb97a" stroke-width="1.5"/>` +
    `<text x="236" y="106" text-anchor="middle" fill="#86efac" font-size="9.5" font-weight="600">Settled (${escapeHtml(settleLabel)})</text>` +
    `<path d="M304,102 C322,102 326,66 342,66" fill="none" stroke="${outcomeColor}" stroke-width="1.8" marker-end="url(#s4arr)"/>` +
    `<rect x="344" y="42" width="108" height="48" rx="8" fill="#0f172a" stroke="${outcomeColor}" stroke-width="1.8"/>` +
    `<text x="398" y="60" text-anchor="middle" fill="${outcomeColor}" font-size="10" font-weight="700">${escapeHtml(String(result.kind || '').toUpperCase())}</text>` +
    `<text x="398" y="76" text-anchor="middle" fill="#f8fafc" font-size="9.5" font-family="ui-monospace,monospace">${ans}</text>`;
}

const STANCE_COLORS = new Map([
  ['with', '#3fb97a'],
  ['over', '#f47067'],
  ['under', '#a78bfa'],
  ['away', '#94a3b8'],
]);

export function renderS7Compass(svg, pillsEl, res) {
  if (!svg || !pillsEl || !res?.ok) return;

  const color = STANCE_COLORS.get(res.netStance) || '#3fb97a';
  const cx = 90;
  const cy = 90;
  const rOuter = 48;
  const rad = ((res.netPhaseDeg - 90) * Math.PI) / 180;
  const nx = cx + Math.cos(rad) * 36;
  const ny = cy + Math.sin(rad) * 36;

  let spokes = '';
  const maxAmp = Math.max(...(res.bands || []).map((b) => b.amplitude), 600);
  for (const b of (res.bands || [])) {
    const a = ((b.index * 30) - 90) * Math.PI / 180;
    const len = b.amplitude > 0 ? 10 + Math.min(34, (b.amplitude / maxAmp) * 34) : 5;
    const x2 = cx + Math.cos(a) * len;
    const y2 = cy + Math.sin(a) * len;
    const bc = b.amplitude > 0 ? (STANCE_COLORS.get(b.stance) || '#58a6ff') : '#1e293b';
    const sw = b.amplitude > 0 ? 3.0 : 1;
    spokes += `<line x1="${cx}" y1="${cy}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="${bc}" stroke-width="${sw}" stroke-linecap="round" opacity="${b.amplitude > 0 ? 0.65 : 0.4}"><title>${escapeHtml(b.name)}: ${escapeHtml(b.stance)} (amp=${Number(b.amplitude)})</title></line>`;
  }

  const label = `${String(res.netStance || 'with').toUpperCase()} (${Number(res.netPhaseDeg || 0)}°)`;
  svg.innerHTML =
    `<circle cx="${cx}" cy="${cy}" r="${rOuter}" fill="none" stroke="#334155" stroke-width="1.5"/>` +
    `<circle cx="${cx}" cy="${cy}" r="24" fill="none" stroke="#1e293b" stroke-width="1" stroke-dasharray="2,3"/>` +
    spokes +
    `<text x="${cx}" y="24" text-anchor="middle" fill="${res.netStance === 'with' ? '#3fb97a' : '#94a3b8'}" font-size="9.5" font-weight="700">WITH 0°</text>` +
    `<text x="176" y="93" text-anchor="end" fill="${res.netStance === 'over' ? '#f47067' : '#94a3b8'}" font-size="9" font-weight="700">OVER</text>` +
    `<text x="${cx}" y="172" text-anchor="middle" fill="${res.netStance === 'away' ? '#e2e8f0' : '#64748b'}" font-size="9" font-weight="600">AWAY 180°</text>` +
    `<text x="4" y="93" text-anchor="start" fill="${res.netStance === 'under' ? '#a78bfa' : '#94a3b8'}" font-size="9" font-weight="700">UNDER</text>` +
    `<line x1="${cx}" y1="${cy}" x2="${nx.toFixed(1)}" y2="${ny.toFixed(1)}" stroke="${color}" stroke-width="3" stroke-linecap="round"/>` +
    `<circle cx="${nx.toFixed(1)}" cy="${ny.toFixed(1)}" r="4.5" fill="${color}"/>` +
    `<circle cx="${cx}" cy="${cy}" r="3.5" fill="#f8fafc"/>` +
    `<text x="${cx}" y="156" text-anchor="middle" fill="${color}" font-size="9.5" font-weight="700">${escapeHtml(label)}</text>`;

  const activeBands = (res.bands || []).filter((b) => b.amplitude > 0);
  const opsSet = new Set();
  for (const r of (res.readings || [])) {
    for (const op of (r.ops || [])) opsSet.add(op);
  }
  const frag = document.createDocumentFragment();
  if (activeBands.length === 0) {
    const sp = document.createElement('span');
    sp.className = 'band-pill with';
    sp.textContent = 'with · 0° · balanced';
    frag.append(sp);
  } else {
    for (const b of activeBands) {
      const sp = document.createElement('span');
      const stanceCls = ['with', 'over', 'under', 'away'].includes(b.stance) ? b.stance : 'with';
      sp.className = `band-pill ${stanceCls}`;
      sp.textContent = `${b.name} · ${b.stance} ${b.amplitude}`;
      frag.append(sp);
    }
  }
  for (const op of opsSet) {
    const sp = document.createElement('span');
    sp.className = 'band-pill';
    sp.textContent = `op:${op}`;
    frag.append(sp);
  }
  pillsEl.replaceChildren(frag);
}

/** Side-by-side O0 vs O1 WAT disassembly & optimization pass breakdown (safe DOM, zero innerHTML). */
export function renderWatDiff(containerEl, diff) {
  if (!containerEl) return;
  if (!diff || !diff.ok) {
    const p = document.createElement('p');
    p.className = 'status-line';
    p.textContent = `Diff error: ${diff?.error || 'unknown error'}`;
    containerEl.replaceChildren(p);
    return;
  }
  if (!diff.compiled) {
    const p = document.createElement('p');
    p.className = 'status-line';
    p.textContent = `O0 vs O1 diff skipped: ${diff.declineReason || 'declined to NUMS walker'}`;
    containerEl.replaceChildren(p);
    return;
  }

  const root = document.createDocumentFragment();
  const kpiWrap = document.createElement('div');
  kpiWrap.className = 'kv-grid';
  const st = diff.o1.stats || {};
  renderKvGrid(kpiWrap, [
    ['Size Delta', `${diff.o0.bytes} B → ${diff.o1.bytes} B (${diff.sizeRatio}×)`],
    ['Opcode Delta', `${diff.o0.ops} → ${diff.o1.ops} (${diff.opRatio}×)`],
    ['Range Elided', st.rangeGuardsElided || 0],
    ['Inlines / Specs', `${st.inlinesPerformed || 0} / ${st.specClonesCreated || 0}`],
    ['Peepholes / Fold', `${st.peepholesApplied || 0} / ${st.constantsFolded || 0}`],
    ['Parity', `${diff.parity} (${diff.o1.runValue ?? 'param'})`],
  ]);
  root.append(kpiWrap);

  const grid = document.createElement('div');
  grid.className = 'wat-diff-grid';

  for (const [title, side] of [
    [`O0 Baseline Sound (${diff.o0.bytes} B · ${diff.o0.ops} ops)`, diff.o0],
    [`O1 Optimizing (${diff.o1.bytes} B · ${diff.o1.ops} ops)`, diff.o1],
  ]) {
    const pane = document.createElement('div');
    pane.className = 'wat-diff-pane';
    const h = document.createElement('div');
    h.className = 'wat-diff-head mono';
    h.textContent = title;
    const pre = document.createElement('pre');
    pre.className = 'out wat-diff-code';
    pre.textContent = side.wat || '';
    pane.append(h, pre);
    grid.append(pane);
  }
  root.append(grid);
  containerEl.replaceChildren(root);
}
