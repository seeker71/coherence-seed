// coherence-seed Interactive WebAssembly Showcase Controller
const worker = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' });
let nextReqId = 1;
const pending = new Map();

worker.addEventListener('message', (ev) => {
  const { id, ...rest } = ev.data;
  const p = pending.get(id);
  if (!p) return;
  pending.delete(id);
  if (rest.ok) p.resolve(rest);
  else p.reject(new Error(rest.error || 'WASM error'));
});

function callWasm(payload) {
  return new Promise((resolve, reject) => {
    const id = nextReqId++;
    pending.set(id, { resolve, reject });
    worker.postMessage({ id, ...payload });
  });
}

function announce(msg) {
  const el = document.getElementById('live-announcer');
  if (el) el.textContent = msg;
}

// ============================================================================
// Accessible Tabs (supports focusgroup + keyboard fallback + #showcase=N hash)
// ============================================================================
const tablist = document.getElementById('showcase-tablist');
const tabs = [...tablist.querySelectorAll('[role="tab"]')];
const panels = tabs.map((t) => document.getElementById(t.dataset.panel));

function selectTab(tab, updateHash = true) {
  for (let i = 0; i < tabs.length; i++) {
    const active = tabs[i] === tab;
    tabs[i].setAttribute('aria-selected', String(active));
    tabs[i].toggleAttribute('focusgroupstart', active);
    tabs[i].tabIndex = active ? 0 : -1;
    if (active) {
      panels[i].removeAttribute('hidden');
      panels[i].tabIndex = 0;
    } else {
      panels[i].hidden = 'until-found';
      panels[i].removeAttribute('tabindex');
    }
  }
  tab.scrollIntoView({ block: 'nearest', inline: 'nearest' });
  if (updateHash && tab.dataset.showcase) {
    history.replaceState(null, '', `#showcase=${tab.dataset.showcase}`);
  }
}

for (const tab of tabs) {
  tab.addEventListener('click', () => selectTab(tab));
  tab.addEventListener('keydown', (e) => {
    const idx = tabs.indexOf(tab);
    let next = -1;
    if (e.key === 'ArrowRight') next = (idx + 1) % tabs.length;
    else if (e.key === 'ArrowLeft') next = (idx - 1 + tabs.length) % tabs.length;
    else if (e.key === 'Home') next = 0;
    else if (e.key === 'End') next = tabs.length - 1;
    if (next >= 0) {
      e.preventDefault();
      tabs[next].focus();
      selectTab(tabs[next]);
    }
  });
}

panels.forEach((panel, idx) => {
  panel.addEventListener('beforematch', () => selectTab(tabs[idx]));
});

function syncFromHash() {
  const m = location.hash.match(/showcase=([1-7]|jit)/);
  if (m) {
    const target = m[1] === 'jit' ? tabs[7] : tabs[Number(m[1]) - 1];
    if (target) selectTab(target, false);
  }
}
window.addEventListener('hashchange', syncFromHash);
syncFromHash();

// ============================================================================
// Showcase 1: Executable Tokens, Sanskrit Word Recipes & Live A/B Swap
// ============================================================================
async function runTokenDispatch() {
  const a = parseInt(document.getElementById('s1-a').value || '25', 10);
  const b = parseInt(document.getElementById('s1-b').value || '5', 10);
  const code = `(call {x y | (x - y)} ${a} ${b})`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  const val = result.output.words;
  let metalNote = 'Custom operand pair — Form recipe result feeds into next input frame.';
  if (a === 25 && b === 5) metalNote = 'Observed 8-lane Llama 3.2 3B Metal next token: 14 (matches greedy llama.cpp)';
  if (a === 25 && b === 3) metalNote = 'Observed 8-lane Llama 3.2 3B Metal next token: 56012 (matches greedy llama.cpp)';
  document.getElementById('s1-token-out').textContent =
    `Triggered token:    128006 -> Form recipe ${code}\n` +
    `WASM outcome:       ${result.kind} ${val}  (${elapsedMs} ms, ${result.fb.steps} steps)\n` +
    `Canonical print:    ${result.output.canonical}\n` +
    `Content SHA-256:    ${result.output.sha256}\n` +
    `Metal worker match: ${metalNote}`;
}

async function runSanskritRecipe() {
  const sp = document.getElementById('s1-speaker').value.replace(/"/g, '\\"');
  const pl = document.getElementById('s1-place').value.replace(/"/g, '\\"');
  const day = parseInt(document.getElementById('s1-day').value || '100', 10);
  const code = `(tuple "${sp}" "${pl}" (${day} + 1))`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  document.getElementById('s1-sanskrit-out').textContent =
    `Utterance:     अहम् अत्र। श्वः।  (I here. Tomorrow.)\n` +
    `Context node:  (sa.context "${sp}" "Ravi" "${pl}" ${day})\n` +
    `WASM resolved: ${result.output.words}  (${elapsedMs} ms)\n` +
    `Gloss output:  ${sp} ${pl}। ${day + 1}।\n` +
    `Content ID:    ${result.output.sha256}`;
}

async function runAbTrial(mode) {
  const samples = [5, 10, 15, 20, 25, 30, 35, 40];
  let lines = [];
  let mismatches = [];
  let incSteps = 0;
  let candSteps = 0;
  for (let i = 0; i < samples.length; i++) {
    const x = samples[i];
    const baseCode = `(call {n | (let a (n + n) (a + 0))} ${x})`;
    const candCode =
      mode === 'fast' ? `(call {n | (n * 2)} ${x})` :
      mode === 'slow' ? `(call {n | (let a (n + 0) (let b (a + 0) (let c (b + 0) (c + n))))} ${x})` :
      `(call {n | (if (n = 25) 999 (n * 2))} ${x})`;
    const [bRes, cRes] = await Promise.all([
      callWasm({ op: 'evalWords', code: baseCode }),
      callWasm({ op: 'evalWords', code: candCode }),
    ]);
    incSteps += bRes.result.fb.steps;
    candSteps += cRes.result.fb.steps;
    const same = bRes.result.output.sha256 === cRes.result.output.sha256;
    lines.push(`  sample ${i + 1} (x=${x}): base=${bRes.result.output.words} (${bRes.result.fb.steps} st) vs cand=${cRes.result.output.words} (${cRes.result.fb.steps} st) -> ${same ? 'MATCH' : 'MISMATCH!'}`);
    if (!same) {
      mismatches.push(x);
      break;
    }
  }
  const decision = mismatches.length > 0 ? 'dropped (first mismatch)' : candSteps < incSteps ? 'kept (faster + 0 mismatches)' : 'dropped (slower than incumbent)';
  const idLabel = mode === 'fast' ? '#1200' : mode === 'slow' ? '#1201' : '#1202';
  document.getElementById('s1-ab-out').textContent =
    `Live A/B Trial ${idLabel} — executed in ck.wasm:\n` +
    lines.join('\n') + '\n' +
    `Verdict: ${decision} | total steps: incumbent=${incSteps}, candidate=${candSteps}`;
}

document.getElementById('s1-run-token').addEventListener('click', runTokenDispatch);
document.getElementById('s1-preset-20').addEventListener('click', () => {
  document.getElementById('s1-a').value = 25;
  document.getElementById('s1-b').value = 5;
  runTokenDispatch();
});
document.getElementById('s1-preset-22').addEventListener('click', () => {
  document.getElementById('s1-a').value = 25;
  document.getElementById('s1-b').value = 3;
  runTokenDispatch();
});
document.getElementById('s1-run-sanskrit').addEventListener('click', runSanskritRecipe);
for (const btn of document.querySelectorAll('[data-ab]')) {
  btn.addEventListener('click', () => runAbTrial(btn.dataset.ab));
}

// Live Form Arithmetic Short-Circuit & 4-Model Local Router (model/calculate.ck + model/router.ck)
function infixMathToForm(expr) {
  const toks = expr.match(/\d+|[()+\-*/]/g);
  if (!toks) return null;
  let pos = 0;
  function pAdd() {
    let left = pMul();
    while (pos < toks.length && (toks[pos] === '+' || toks[pos] === '-')) {
      const op = toks[pos++];
      const right = pMul();
      left = `(${op === '+' ? 'add' : 'sub'} ${left} ${right})`;
    }
    return left;
  }
  function pMul() {
    let left = pAtom();
    while (pos < toks.length && (toks[pos] === '*' || toks[pos] === '/')) {
      const op = toks[pos++];
      const right = pAtom();
      left = `(${op === '*' ? 'mul' : 'div'} ${left} ${right})`;
    }
    return left;
  }
  function pAtom() {
    if (toks[pos] === '(') {
      pos++;
      const inner = pAdd();
      if (toks[pos] !== ')') throw new Error('unclosed (');
      pos++;
      return inner;
    }
    if (/^\d+$/.test(toks[pos] || '')) return toks[pos++];
    throw new Error('unsupported token');
  }
  const res = pAdd();
  if (pos !== toks.length) return null;
  return res;
}

async function runLocalRouter() {
  const prompt = (document.getElementById('s1-router-prompt').value || '').trim();
  const barsEl = document.getElementById('s1-router-bars');
  const outEl = document.getElementById('s1-router-out');
  const m = prompt.match(/^(?:calculate|compute)\s+(.+?)\??$/i);
  if (m) {
    let formCode = null;
    try { formCode = infixMathToForm(m[1]); } catch { formCode = null; }
    if (formCode) {
      const { elapsedMs, result } = await callWasm({ op: 'evalWords', code: formCode });
      barsEl.innerHTML = [
        ['Form (native)', 39, 44431, 'ok', '39 ms · 100%'],
        ['qwen38-q8', 15150, 44431, '', '15,150 ms · 4/5'],
        ['ds41flash', 22465, 44431, '', '22,465 ms · 4/5'],
        ['qwen38-q4', 22962, 44431, 'warn', '22,962 ms · 4/5'],
        ['llama-q4', 44431, 44431, 'err', '44,431 ms · 1/5'],
      ].map(([name, val, max, cls, lbl]) => {
        const pct = Math.max(2, Math.round((val / max) * 100));
        return `<div class="bar-row"><span class="mono">${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${pct}%"></div></div><span class="mono">${lbl}</span></div>`;
      }).join('');
      outEl.textContent =
        `{"model":"Form","source":"computed","status":"stop","text":"${result.output.words}","wasm_ms":${elapsedMs},"native_local_ask_ms":39}\n` +
        `Form expression:  ${formCode}\n` +
        `Content SHA-256:  ${result.output.sha256}\n` +
        `Zero neural weights loaded — 388× faster than qwen38-q8 (15,150 ms) with exact integer certainty.`;
      return;
    }
  }
  const isCode = /\b(rust|python|function|parse|code|sql|compile|algorithm)\b/i.test(prompt);
  const task = isCode ? 'code' : prompt.length > 140 ? 'summary' : 'knowledge';
  const chosen = prompt.length > 140 ? 'ds41flash' : 'qwen38-q8';
  barsEl.innerHTML = [
    ['qwen38-q8', 80, 100, chosen === 'qwen38-q8' ? 'ok' : '', 'chat·learn·lens'],
    ['qwen38-q4', 75, 100, '', 'chat·learn·lens'],
    ['ds41flash', 85, 100, chosen === 'ds41flash' ? 'ok' : '', 'long·messages'],
    ['llama-q4', 40, 100, 'warn', 'chat·learn'],
  ].map(([name, val, max, cls, lbl]) =>
    `<div class="bar-row"><span class="mono">${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${val}%"></div></div><span class="mono">${lbl}</span></div>`
  ).join('');
  outEl.textContent =
    `{"task":"${task}","model":"${chosen}","placement":"cold","router":"Form"}\n` +
    `Eligible native Metal models: qwen38-q8 (27B Q8), qwen38-q4 (27B Q4), ds41flash (DeepSeek), llama-q4 (3B).\n` +
    `Run locally via: printf '{"prompt":"${prompt.replace(/"/g, '\\"')}","max_tokens":96}\\n' | make -s local-route`;
}

document.getElementById('s1-router-run').addEventListener('click', runLocalRouter);
for (const btn of document.querySelectorAll('[data-router-preset]')) {
  btn.addEventListener('click', () => {
    document.getElementById('s1-router-prompt').value = btn.dataset.routerPreset;
    runLocalRouter();
  });
}

// ============================================================================
// Showcase 2: Any PL <-> Lossless NUMS Component Package <-> Any Target + WASM
// ============================================================================
const S2_DEFAULT_PY = `# package: billing
"""Deterministic billing rules preserved across languages."""
from typing import Protocol

class PricingRule(Protocol):
    """Contract for computing a discounted total."""
    def net_total(self, quantity: int, discount_pct: int) -> int:
        """Return net price after discount."""
        ...

class TieredPlan(PricingRule):
    """Tiered unit pricing with floor cap."""
    unit_price: int
    min_charge: int

    def net_total(self, quantity: int, discount_pct: int) -> int:
        """Compute discounted total bounded below by min_charge."""
        gross: int = self.unit_price * quantity
        saved: int = (gross * discount_pct) // 100
        net: int = gross - saved
        if net < self.min_charge:
            return self.min_charge
        else:
            return net

def compound_bonus(steps: int, acc: int) -> int:
    """Tail-recursive bonus accumulator lowered to a WASM TCO loop."""
    if steps == 0:
        return acc
    else:
        return compound_bonus(steps - 1, acc + steps)`;

const S2_PRESETS = {
  billing: S2_DEFAULT_PY,
  limiter: `# package: limiter
"""Deterministic token bucket guard preserved across all 6 languages."""
from typing import Protocol

class RateGuard(Protocol):
    """Contract for evaluating token allowance."""
    def allow_cost(self, available: int, cost: int) -> int:
        """Return remaining tokens or negative deficit."""
        ...

class TokenBucket(RateGuard):
    """Fixed-capacity rate bucket with minimum reserve."""
    capacity: int
    reserve: int

    def allow_cost(self, available: int, cost: int) -> int:
        """Compute post-request balance respecting reserve floor."""
        remaining: int = available - cost
        if remaining < self.reserve:
            return remaining - self.reserve
        else:
            if remaining > self.capacity:
                return self.capacity
            else:
                return remaining

def backoff_ms(attempt: int, acc: int) -> int:
    """Tail-recursive linear backoff accumulator lowered to WASM TCO loop."""
    if attempt == 0:
        return acc
    else:
        return backoff_ms(attempt - 1, acc + (attempt * 25))`,
  geometry: `# package: geometry
"""Integer 2D grid metrics and Euclid GCD preserved across languages."""
from typing import Protocol

class Metric2D(Protocol):
    """Contract for integer grid distance."""
    def manhattan_to(self, target_x: int, target_y: int) -> int:
        """Return L1 distance to target coordinates."""
        ...

class GridPoint(Metric2D):
    """Immutable 2D lattice point."""
    pos_x: int
    pos_y: int

    def manhattan_to(self, target_x: int, target_y: int) -> int:
        """Compute exact integer L1 distance."""
        dx: int = self.pos_x - target_x
        dy: int = self.pos_y - target_y
        if dx < 0:
            if dy < 0:
                return (0 - dx) + (0 - dy)
            else:
                return (0 - dx) + dy
        else:
            if dy < 0:
                return dx + (0 - dy)
            else:
                return dx + dy

def euclid_gcd(a: int, b: int) -> int:
    """Tail-recursive greatest common divisor compiled to WASM TCO loop."""
    if b == 0:
        return a
    else:
        return euclid_gcd(b, a % b)`,
};

let currentS2SrcLang = 'python';
let currentS2Target = 'csharp';
let lastS2PlResult = null;
let tourRunning = false;

function setS2SrcButtons(lang) {
  currentS2SrcLang = lang;
  for (const b of document.querySelectorAll('[data-s2-src]')) {
    b.setAttribute('aria-pressed', String(b.dataset.s2Src === lang));
  }
}

function setS2TargetButtons(tgt) {
  currentS2Target = tgt;
  for (const b of document.querySelectorAll('[data-s2-tgt]')) {
    b.setAttribute('aria-pressed', String(b.dataset.s2Tgt === tgt));
  }
}

function renderS2TargetView() {
  const out = document.getElementById('s2-pl-view');
  if (!lastS2PlResult || !lastS2PlResult.ok) return;
  if (currentS2Target === 'wasm') {
    const w = lastS2PlResult.wasm;
    if (w && w.compiled) {
      out.textContent =
        `;; Dynamically compiled ${w.bytes} B WebAssembly 1.0 directly from ${lastS2PlResult.sourceLang.toUpperCase()} -> NUMS\n` +
        `;; Validates: ${w.valid} | WASM SHA-256: ${w.sha256}\n\n` +
        w.wat;
    } else {
      out.textContent = `;; WASM compilation declined: ${w?.reason || 'non-scalar expressions'}`;
    }
    return;
  }
  out.textContent = lastS2PlResult.views[currentS2Target] || '';
}

async function runS2Pl() {
  const src = document.getElementById('s2-pl-src').value;
  const { elapsedMs, result } = await callWasm({ op: 'plToNums', lang: currentS2SrcLang, code: src });
  lastS2PlResult = result;
  const kpisEl = document.getElementById('s2-pl-kpis');
  const rtEl = document.getElementById('s2-pl-rt');
  const selEl = document.getElementById('s2-wasm-export');
  const execBtn = document.getElementById('s2-wasm-exec');
  const execOut = document.getElementById('s2-wasm-out');

  if (!result.ok) {
    kpisEl.innerHTML = '';
    rtEl.textContent = `Parse error (${currentS2SrcLang}): ${result.error}`;
    document.getElementById('s2-pl-view').textContent = '';
    execBtn.disabled = true;
    return;
  }

  const st = result.structure;
  const exactCount = (result.roundTrip || []).filter((x) => x.exactMatch).length;
  const totalRt = (result.roundTrip || []).length;
  kpisEl.innerHTML = [
    ['NUMS Nodes', result.nums.nodes],
    ['CKNODES', `${result.nums.cknodesBytes} B`],
    ['Structure', `${st.interfaces}I · ${st.classes}C · ${st.fields}F · ${st.methods}M · ${st.functions}Fn`],
    ['Docs Kept', st.docs],
    ['Round-Trip', `${exactCount}/${totalRt} EXACT`],
    ['Elapsed', `${elapsedMs} ms`],
  ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');

  const rtLines = (result.roundTrip || []).map((x) =>
    `  ${x.lang.padEnd(11)} -> ${(x.sha256 || '').slice(0, 32)}… [${x.exactMatch ? 'EXACT MATCH' : `DIFF: ${x.error || 'mismatch'}`}]`
  );
  rtEl.textContent =
    `Source PL:     ${result.sourceLang}  (package "${result.packageName}")\n` +
    `NUMS SHA-256:  ${result.nums.sha256}\n` +
    `6-Language Round-Trip Invariance (parse → NUMS → render all 6 → re-parse all 6):\n` +
    rtLines.join('\n');

  renderS2TargetView();

  if (result.wasm && result.wasm.compiled && result.wasm.exports.length > 0) {
    selEl.innerHTML = result.wasm.exports
      .map((e) => `<option value="${e.wasmName}" data-params="${e.params.length}">${e.displayName}(${e.params.join(', ')})</option>`)
      .join('');
    execBtn.disabled = false;
    const first = result.wasm.exports[0];
    document.getElementById('s2-wasm-args').value =
      first.params.length === 4 ? '100, 250, 3, 20' :
      first.params.length === 2 ? '1000000, 0' :
      first.params.map((_, idx) => String((idx + 1) * 10)).join(', ');
    execOut.textContent =
      `Compiled ${result.wasm.exports.length} export(s) to ${result.wasm.bytes} B live WebAssembly 1.0 directly from ${result.sourceLang} -> NUMS.\n` +
      `Click "Execute in Live Dynamic WASM" to run natively in the browser.`;
  } else {
    selEl.innerHTML = '';
    execBtn.disabled = true;
    execOut.textContent = 'No pure i64/bool exports compiled.';
  }
  announce(`Lowered ${result.sourceLang} package to ${result.nums.nodes} NUMS nodes with ${exactCount}/${totalRt} round-trip invariance`);
}

document.getElementById('s2-pl-src').value = S2_DEFAULT_PY;

for (const btn of document.querySelectorAll('[data-s2-preset]')) {
  btn.addEventListener('click', () => {
    const key = btn.dataset.s2Preset;
    for (const b of document.querySelectorAll('[data-s2-preset]')) {
      b.setAttribute('aria-pressed', String(b === btn));
    }
    document.getElementById('s2-pl-src').value = S2_PRESETS[key];
    setS2SrcButtons('python');
    document.getElementById('s2-tour-log').textContent = '';
    runS2Pl();
  });
}

async function runS2ChainTour() {
  if (tourRunning || !lastS2PlResult || !lastS2PlResult.ok) return;
  tourRunning = true;
  const logEl = document.getElementById('s2-tour-log');
  const chain = ['python', 'csharp', 'java', 'typescript', 'rust', 'go'];
  const baselineSha = lastS2PlResult.nums.sha256;
  let hops = [];
  for (let i = 0; i < chain.length; i++) {
    const lang = chain[i];
    const nextTgt = chain[(i + 1) % chain.length];
    if (lastS2PlResult.views[lang]) {
      document.getElementById('s2-pl-src').value = lastS2PlResult.views[lang];
    }
    setS2SrcButtons(lang);
    setS2TargetButtons(nextTgt);
    await runS2Pl();
    const ok = lastS2PlResult.ok && lastS2PlResult.nums.sha256 === baselineSha;
    hops.push(`${lang.toUpperCase()}${ok ? '✓' : '✗'}`);
    logEl.textContent = `6-Hop Chain: ${hops.join(' → ')} | Unbroken NUMS SHA-256: ${baselineSha.slice(0, 20)}…`;
    await new Promise((r) => setTimeout(r, 220));
  }
  tourRunning = false;
}
document.getElementById('s2-pl-tour').addEventListener('click', runS2ChainTour);

for (const btn of document.querySelectorAll('[data-s2-src]')) {
  btn.addEventListener('click', () => {
    const newLang = btn.dataset.s2Src;
    if (lastS2PlResult && lastS2PlResult.ok && lastS2PlResult.views[newLang]) {
      document.getElementById('s2-pl-src').value = lastS2PlResult.views[newLang];
    }
    setS2SrcButtons(newLang);
    runS2Pl();
  });
}

for (const btn of document.querySelectorAll('[data-s2-tgt]')) {
  btn.addEventListener('click', () => {
    setS2TargetButtons(btn.dataset.s2Tgt);
    renderS2TargetView();
  });
}

document.getElementById('s2-pl-run').addEventListener('click', runS2Pl);
document.getElementById('s2-pl-bounce').addEventListener('click', () => {
  const plLangs = ['python', 'csharp', 'java', 'typescript', 'rust', 'go'];
  if (!lastS2PlResult || !lastS2PlResult.ok) return;
  const nextSrc = plLangs.includes(currentS2Target) ? currentS2Target : 'rust';
  document.getElementById('s2-pl-src').value = lastS2PlResult.views[nextSrc];
  setS2SrcButtons(nextSrc);
  const nextTgt = plLangs[(plLangs.indexOf(nextSrc) + 1) % plLangs.length];
  setS2TargetButtons(nextTgt);
  runS2Pl();
});

document.getElementById('s2-wasm-export').addEventListener('change', () => {
  const sel = document.getElementById('s2-wasm-export');
  const pCount = Number(sel.selectedOptions[0]?.dataset.params || 0);
  document.getElementById('s2-wasm-args').value =
    pCount === 4 ? '100, 250, 3, 20' :
    pCount === 2 ? '1000000, 0' :
    Array.from({ length: pCount }, (_, i) => String((i + 1) * 10)).join(', ');
});

document.getElementById('s2-wasm-exec').addEventListener('click', async () => {
  const sel = document.getElementById('s2-wasm-export');
  const exportName = sel.value;
  const label = sel.selectedOptions[0]?.textContent || exportName;
  const pCount = Number(sel.selectedOptions[0]?.dataset.params || 0);
  const args = document.getElementById('s2-wasm-args').value.split(',').map((s) => s.trim()).filter(Boolean);
  if (args.length !== pCount) {
    document.getElementById('s2-wasm-out').textContent = `Expected ${pCount} argument(s), got ${args.length}.`;
    return;
  }
  try {
    const { result } = await callWasm({ op: 'invokePlWasm', exportName, args });
    document.getElementById('s2-wasm-out').textContent =
      `Source PL (${currentS2SrcLang}) -> NUMS -> Dynamic WASM (${result.wasmBytes} B):\n` +
      `${label} with (${result.args.join(', ')}) => ${result.value}  (${result.runMs} ms)`;
  } catch (err) {
    document.getElementById('s2-wasm-out').textContent = `Execution error: ${err.message}`;
  }
});

// ============================================================================
// Showcase 3: Living Glass Box Framebuffer Scrubber
// ============================================================================
let s3Frames = [];
let s3Peak = { nodes: 200, leafBytes: 1024, children: 256, frames: 32, choices: 8 };
let s3Timer = null;

function renderS3Sparkline(activeIdx) {
  const svg = document.getElementById('s3-sparkline');
  if (!svg || s3Frames.length < 2) return;
  const W = 460, H = 92, pad = 6;
  const n = s3Frames.length;
  const maxNodes = Math.max(...s3Frames.map((f) => f.nodes), 1);
  const maxFrames = Math.max(...s3Frames.map((f) => f.frames), 1);
  const maxChoices = Math.max(...s3Frames.map((f) => f.choices), 1);
  const xAt = (i) => pad + (i / (n - 1)) * (W - pad * 2);
  const yAt = (v, max) => H - pad - (v / max) * (H - pad * 2);
  const poly = (fn, max) => s3Frames.map((f, i) => `${xAt(i).toFixed(1)},${yAt(fn(f), max).toFixed(1)}`).join(' ');
  const cx = xAt(activeIdx).toFixed(1);
  svg.innerHTML =
    `<line x1="${pad}" y1="${H - pad}" x2="${W - pad}" y2="${H - pad}" stroke="#334155" stroke-width="1"/>` +
    `<polyline fill="none" stroke="#38bdf8" stroke-width="1.8" points="${poly((f) => f.nodes, maxNodes)}"/>` +
    `<polyline fill="none" stroke="#f59e0b" stroke-width="1.8" points="${poly((f) => f.frames, maxFrames)}"/>` +
    `<polyline fill="none" stroke="#ef4444" stroke-width="1.5" points="${poly((f) => f.choices, maxChoices)}"/>` +
    `<line x1="${cx}" y1="${pad}" x2="${cx}" y2="${H - pad}" stroke="#ffffff" stroke-width="1.5" stroke-dasharray="3,2"/>` +
    `<circle cx="${cx}" cy="${yAt(s3Frames[activeIdx].frames, maxFrames).toFixed(1)}" r="3.5" fill="#f59e0b"/>`;
}

document.getElementById('s3-sparkline').addEventListener('click', (e) => {
  if (s3Frames.length < 2) return;
  const rect = e.currentTarget.getBoundingClientRect();
  const frac = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
  renderS3Frame(Math.round(frac * (s3Frames.length - 1)));
});

function renderS3Frame(idx) {
  if (!s3Frames.length) return;
  const i = Math.max(0, Math.min(idx, s3Frames.length - 1));
  const f = s3Frames[i];
  const slider = document.getElementById('s3-slider');
  slider.value = String(i);
  document.getElementById('s3-frame-label').textContent = `${i + 1} / ${s3Frames.length}`;
  renderS3Sparkline(i);
  document.getElementById('s3-kpis').innerHTML = [
    ['Step', f.step],
    ['Mode', f.mode],
    ['Nodes', f.nodes],
    ['Frames', f.frames],
    ['Choices', f.choices],
    ['Trail', f.trail],
  ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');

  const bars = [
    ['nodes', f.nodes, Math.max(s3Peak.nodes, 1), ''],
    ['leaf-bytes', f.leafBytes, Math.max(s3Peak.leafBytes, 1), 'ok'],
    ['children', f.children, Math.max(s3Peak.children, 1), ''],
    ['call frames', f.frames, Math.max(s3Peak.frames, 1), 'warn'],
    ['choice-points', f.choices, Math.max(s3Peak.choices, 1), 'err'],
  ];
  document.getElementById('s3-bars').innerHTML = bars.map(([name, val, max, cls]) => {
    const pct = Math.min(100, Math.round((val / max) * 100));
    return `<div class="bar-row"><span class="mono">${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${pct}%"></div></div><span class="mono">${val}</span></div>`;
  }).join('');
  document.getElementById('s3-expr').textContent =
    `at:   ${f.expr}\n` +
    `note: ${f.note || '(stepping)'} | cells=${f.cells} | bindings=${f.bindings} | after-queue=${f.afterQ}`;
}

function loadS3Result(label, elapsedMs, result) {
  if (s3Timer) { clearInterval(s3Timer); s3Timer = null; }
  if (!result.ok) {
    document.getElementById('s3-result').textContent = `Error: ${result.error}`;
    return;
  }
  s3Frames = result.frames || [];
  s3Peak = {
    nodes: Math.max(...s3Frames.map((f) => f.nodes), 1),
    leafBytes: Math.max(...s3Frames.map((f) => f.leafBytes), 1),
    children: Math.max(...s3Frames.map((f) => f.children), 1),
    frames: Math.max(...s3Frames.map((f) => f.frames), 1),
    choices: Math.max(...s3Frames.map((f) => f.choices), 1),
  };
  const slider = document.getElementById('s3-slider');
  slider.max = String(Math.max(0, s3Frames.length - 1));
  document.getElementById('s3-result').textContent =
    `Source:    ${label}\n` +
    `Outcome:   ${result.kind} ${result.output.words}  (${elapsedMs} ms in Web Worker)\n` +
    `Canonical: ${result.output.canonical}\n` +
    `SHA-256:   ${result.output.sha256}\n` +
    `Stats:     steps=${result.fb.steps}, peakNodes=${result.fb.peakNodes}, peakFrames=${result.fb.peakFrames}, rollbacks=${result.fb.rollbacks}, cuts=${result.fb.cuts}`;
  renderS3Frame(s3Frames.length - 1);
  announce(`Recorded ${s3Frames.length} framebuffer frames for ${label}`);
}

for (const btn of document.querySelectorAll('[data-s3-sample]')) {
  btn.addEventListener('click', async () => {
    const path = btn.dataset.s3Sample;
    const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
    loadS3Result(path.replace('./samples/', 'ground/'), elapsedMs, result);
  });
}
document.getElementById('s3-run-custom').addEventListener('click', async () => {
  const code = document.getElementById('s3-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  loadS3Result('custom Form expression', elapsedMs, result);
});
document.getElementById('s3-slider').addEventListener('input', (e) => renderS3Frame(Number(e.target.value)));
document.getElementById('s3-prev').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) - 1));
document.getElementById('s3-next').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) + 1));
document.getElementById('s3-play').addEventListener('click', () => {
  if (s3Timer) { clearInterval(s3Timer); s3Timer = null; return; }
  let i = 0;
  renderS3Frame(0);
  s3Timer = setInterval(() => {
    i++;
    if (i >= s3Frames.length) { clearInterval(s3Timer); s3Timer = null; return; }
    renderS3Frame(i);
  }, 55);
});

// ============================================================================
// Showcase 4: Axiom-Native Control Sandbox
// ============================================================================
const S4_PRESETS = {
  cartesian: '(all (let x (choice 10 20) (let y (choice 1 2) (x + y))))',
  cut: '(all (choice (cut 1) 2 3))',
  after: '(seq (note "x" 0) (first (choice (seq (after {v | (note "x" v)} 99) (fail)) (after {v | (note "x" v)} 7))) (held "x"))',
  holdnote: '(seq (hold "h" 1) (note "n" 1) (first (choice (seq (hold "h" 99) (note "n" 99) (fail)) (tuple (held "h") (held "n")))))',
  recover: '(tuple (outcome (div 10 0)) (outcome (1 + "bad")) (recover (1 + "bad") {r | (tuple "caught" r)}))',
};

function renderS4FlowSvg(result) {
  const svg = document.getElementById('s4-tree-svg');
  if (!svg || !result || !result.ok) return;
  const fb = result.fb || {};
  const rb = fb.rollbacks || 0;
  const cuts = fb.cuts || 0;
  const af = fb.afterFired || 0;
  const ad = fb.afterDropped || 0;
  const ans = String(result.output?.words || '').replace(/[<>&]/g, (c) => ({ '<': '&lt;', '>': '&gt;', '&': '&amp;' }[c])).slice(0, 26);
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
    `<text x="52" y="77" text-anchor="middle" fill="#94a3b8" font-size="9">steps=${fb.steps || 0}</text>` +
    `<path d="M94,58 C120,30 142,24 166,24" fill="none" stroke="${branchTopStroke}" stroke-width="1.8" stroke-dasharray="${rb > 0 || cuts > 0 ? '4,3' : ''}" marker-end="url(#s4arr)"/>` +
    `<rect x="168" y="8" width="136" height="32" rx="7" fill="#171923" stroke="${branchTopStroke}" stroke-width="1.4"/>` +
    `<text x="236" y="28" text-anchor="middle" fill="${branchTopStroke}" font-size="9.5" font-weight="600">${branchTopLabel}</text>` +
    `<path d="M94,74 C122,96 142,102 166,102" fill="none" stroke="#3fb97a" stroke-width="1.8" marker-end="url(#s4arr)"/>` +
    `<rect x="168" y="86" width="136" height="32" rx="7" fill="#11241c" stroke="#3fb97a" stroke-width="1.5"/>` +
    `<text x="236" y="106" text-anchor="middle" fill="#86efac" font-size="9.5" font-weight="600">Settled (${settleLabel})</text>` +
    `<path d="M304,102 C322,102 326,66 342,66" fill="none" stroke="${outcomeColor}" stroke-width="1.8" marker-end="url(#s4arr)"/>` +
    `<rect x="344" y="42" width="108" height="48" rx="8" fill="#0f172a" stroke="${outcomeColor}" stroke-width="1.8"/>` +
    `<text x="398" y="60" text-anchor="middle" fill="${outcomeColor}" font-size="10" font-weight="700">${result.kind.toUpperCase()}</text>` +
    `<text x="398" y="76" text-anchor="middle" fill="#f8fafc" font-size="9.5" font-family="ui-monospace,monospace">${ans}</text>`;
}

async function runS4() {
  const code = document.getElementById('s4-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (!result.ok) {
    document.getElementById('s4-out').textContent = `Parse error: ${result.error}`;
    return;
  }
  document.getElementById('s4-kpis').innerHTML = [
    ['Outcome', result.kind],
    ['Steps', result.fb.steps],
    ['Rollbacks', result.fb.rollbacks],
    ['Cuts', result.fb.cuts],
    ['After Fired', result.fb.afterFired],
    ['After Dropped', result.fb.afterDropped],
  ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');
  renderS4FlowSvg(result);
  document.getElementById('s4-out').textContent =
    `Answer (${elapsedMs} ms): ${result.output.words}\n` +
    `Canonical:           ${result.output.canonical}\n` +
    `SHA-256:             ${result.output.sha256}`;
}

for (const btn of document.querySelectorAll('[data-s4]')) {
  btn.addEventListener('click', () => {
    document.getElementById('s4-code').value = S4_PRESETS[btn.dataset.s4];
    runS4();
  });
}
document.getElementById('s4-run').addEventListener('click', runS4);

// ============================================================================
// Showcase 5: Sovereign Consent State Machine & Rank Adapter Bars
// ============================================================================
const circleState = { shared: false, listening: false, paused: false, log: [] };

async function updateCircle(action) {
  const priv = document.getElementById('s5-private').value;
  const ex = document.getElementById('s5-excerpt').value.replace(/"/g, '\\"');
  const { result } = await callWasm({ op: 'evalWords', code: `"${ex}"` });
  const excerptId = result.output.sha256.slice(0, 24);
  if (action === 'reset') {
    circleState.shared = false;
    circleState.listening = false;
    circleState.paused = false;
    circleState.log = ['Circle established (Alice + Bob Ed25519 peer.roster). Private journal stays local.'];
  } else if (action === 'grant') {
    circleState.shared = true;
    circleState.log.push(`Alice signed ACTION=share for excerpt SHA-256 ${excerptId}… (private line never included).`);
  } else if (action === 'listen') {
    circleState.listening = true;
    circleState.paused = false;
    circleState.log.push(`Bob signed ACTION=listen on opaque invitation for ${excerptId}….`);
  } else if (action === 'pause') {
    circleState.paused = true;
    circleState.listening = false;
    circleState.log.push('Bob signed ACTION=pause on new listener head.');
  } else if (action === 'read') {
    if (!circleState.shared) {
      circleState.log.push('Broker circle-read -> REFUSED: fault share.ungranted (no owner grant).');
    } else if (circleState.paused || !circleState.listening) {
      circleState.log.push('Broker circle-read -> REFUSED: fault inbox.paused (#1801439850948198464).');
    } else {
      circleState.log.push(`Broker circle-read -> DELIVERED: Alice (first-person account): "${document.getElementById('s5-excerpt').value}"`);
    }
  }
  document.getElementById('s5-circle-out').textContent =
    `Owner grant: ${circleState.shared ? 'ACTIVE' : 'none'} | Listener: ${circleState.paused ? 'PAUSED' : circleState.listening ? 'LISTENING' : 'silent (0 records)'}\n` +
    `Private line custody: Alice local journal only ("${priv.slice(0, 32)}${priv.length > 32 ? '…' : ''}")\n` +
    `Excerpt content ID:   ${result.output.sha256}\n\n` +
    circleState.log.join('\n');
}

document.getElementById('s5-grant').addEventListener('click', () => updateCircle('grant'));
document.getElementById('s5-listen').addEventListener('click', () => updateCircle('listen'));
document.getElementById('s5-read').addEventListener('click', () => updateCircle('read'));
document.getElementById('s5-pause').addEventListener('click', () => updateCircle('pause'));
document.getElementById('s5-reset').addEventListener('click', () => updateCircle('reset'));

// Owner Key Recovery simulator (spec/key-recovery.md)
const recState = { enrolled: false, cancelled: false, rotated: false, charterId: '', successorId: '', log: [] };

async function updateRecovery(action) {
  if (action === 'reset') {
    recState.enrolled = false;
    recState.cancelled = false;
    recState.rotated = false;
    recState.charterId = '';
    recState.successorId = '';
    recState.log = ['Episode 0 pristine: owner, listener, and independent delegate hold 3 distinct Ed25519 keys.'];
  } else if (action === 'enroll') {
    const { result } = await callWasm({ op: 'evalWords', code: '(tuple "rekey.charter" "Alice" "satsang-demo" "delegate-pub-1")' });
    recState.enrolled = true;
    recState.cancelled = false;
    recState.charterId = result.output.sha256;
    recState.log.push(`recovery/enroll.ck -> Charter enrolled by owner signature. Charter ID: ${recState.charterId.slice(0, 20)}…`);
  } else if (action === 'cancel') {
    if (!recState.enrolled) {
      recState.log.push('recovery/cancel.ck -> No active charter to withdraw.');
    } else if (recState.rotated) {
      recState.log.push('recovery/cancel.ck -> Transfer already durable; cannot cancel retired episode.');
    } else {
      recState.cancelled = true;
      recState.log.push(`recovery/cancel.ck -> Owner signed cancellation notice for ${recState.charterId.slice(0, 20)}…. Future transfers blocked.`);
    }
  } else if (action === 'apply') {
    if (!recState.enrolled) {
      recState.log.push('recovery/apply.ck -> REFUSED: fault rekey.no-charter (supplying a charter during recovery fails).');
    } else if (recState.cancelled) {
      recState.log.push('recovery/apply.ck -> REFUSED: fault rekey.cancelled (withdrawn charter cannot transfer ownership).');
    } else if (recState.rotated) {
      recState.log.push(`recovery/apply.ck -> Idempotent: successor roster ${recState.successorId.slice(0, 20)}… already active.`);
    } else {
      const { result } = await callWasm({ op: 'evalWords', code: '(tuple "peer.roster" "episode-1-fresh" "Alice-new-key" "Bob-listener")' });
      recState.rotated = true;
      recState.successorId = result.output.sha256;
      recState.log.push(`recovery/apply.ck -> VERIFIED dual signatures (delegate + replacement key). Retired episode 0 archived.`);
      recState.log.push(`Successor Roster ID: ${recState.successorId}`);
    }
  }
  const status = recState.rotated ? 'ROTATED (Episode 1 active, old key refused)' : recState.cancelled ? 'CANCELLED (transfer blocked)' : recState.enrolled ? 'CHARTER ENROLLED' : 'NO CHARTER';
  document.getElementById('s5-rec-out').textContent =
    `Recovery State: ${status}\n` +
    (recState.charterId ? `Charter SHA-256:   ${recState.charterId}\n` : '') +
    (recState.successorId ? `Successor SHA-256: ${recState.successorId}\n` : '') +
    `\n` + recState.log.join('\n');
}

document.getElementById('s5-rec-enroll').addEventListener('click', () => updateRecovery('enroll'));
document.getElementById('s5-rec-cancel').addEventListener('click', () => updateRecovery('cancel'));
document.getElementById('s5-rec-apply').addEventListener('click', () => updateRecovery('apply'));
document.getElementById('s5-rec-reset').addEventListener('click', () => updateRecovery('reset'));

document.getElementById('s5-rank-bars').innerHTML = [
  ['Frozen parent', 16, 22, ''],
  ['Raw factors', 13, 22, 'err'],
  ['Dynamic scope', 17, 22, 'warn'],
  ['Caller-bound', 22, 22, 'ok'],
].map(([name, val, max, cls]) =>
  `<div class="bar-row"><span>${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${Math.round((val / max) * 100)}%"></div></div><span class="mono">${val}/22</span></div>`
).join('');

// ============================================================================
// Showcase 6: Ice, Water, Gas Inspector, .ck Dropzone & Metal Queue Bars
// ============================================================================
let lastIceLoaded = { label: './samples/add.ck', samplePath: './samples/add.ck', rawBytes: null };

function renderIceResult(label, elapsedMs, result) {
  if (!result.ok) {
    document.getElementById('s6-ice-out').textContent = `Decode error for ${label}: ${result.error}`;
    return;
  }
  document.getElementById('s6-ice-out').textContent =
    `=== ICE (Persistent Binary CKNODES v1) ===\n` +
    `File:      ${label} (${result.rawBytes} bytes)\n` +
    `SHA-256:   ${result.input.sha256}\n` +
    `Hex:       ${result.input.cknodesHex.slice(0, 140)}${result.input.cknodesHex.length > 140 ? '…' : ''}\n\n` +
    `=== WATER (Shared Handle Space) ===\n` +
    `Input handle:  #${result.input.handle}  |  Output handle: #${result.output.handle}\n` +
    `Words view:    ${result.input.words.slice(0, 140)}${result.input.words.length > 140 ? '…' : ''}\n\n` +
    `=== GAS (Live WASM Framebuffer) ===\n` +
    `Outcome (${elapsedMs} ms): ${result.kind} ${result.output.words}\n` +
    `Tables:    nodes=${result.fb.nodes}, leaf-bytes=${result.fb.leafBytes}, children=${result.fb.children}, steps=${result.fb.steps}`;
}

async function inspectIceSample(path) {
  lastIceLoaded = { label: path.replace('./samples/', 'ground/'), samplePath: path, rawBytes: null };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
  renderIceResult(lastIceLoaded.label, elapsedMs, result);
}

async function inspectIceFile(file) {
  const bytes = new Uint8Array(await file.arrayBuffer());
  lastIceLoaded = { label: file.name, samplePath: null, rawBytes: bytes };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', rawBytes: bytes });
  renderIceResult(file.name, elapsedMs, result);
}

function bindCkDropzone(zoneId, inputId, onFile) {
  const zone = document.getElementById(zoneId);
  const input = document.getElementById(inputId);
  if (!zone || !input) return;
  input.addEventListener('change', () => {
    if (input.files && input.files[0]) onFile(input.files[0]);
    input.value = '';
  });
  zone.addEventListener('dragover', (e) => { e.preventDefault(); zone.classList.add('over'); });
  zone.addEventListener('dragleave', () => zone.classList.remove('over'));
  zone.addEventListener('drop', (e) => {
    e.preventDefault();
    zone.classList.remove('over');
    const f = e.dataTransfer?.files?.[0];
    if (f) onFile(f);
  });
}

for (const btn of document.querySelectorAll('[data-s6-sample]')) {
  btn.addEventListener('click', () => inspectIceSample(btn.dataset.s6Sample));
}
bindCkDropzone('s6-dropzone', 's6-file-input', inspectIceFile);
document.getElementById('s6-send-jit').addEventListener('click', () => {
  selectTab(tabs[7]);
  if (lastIceLoaded.rawBytes) {
    runJitCompile({ label: lastIceLoaded.label, rawBytes: lastIceLoaded.rawBytes, runWalker: true });
  } else {
    runJitCompile({ samplePath: lastIceLoaded.samplePath, runWalker: true });
  }
});

document.getElementById('s6-metal-bars').innerHTML = [
  ['4 Separate', 86.9, 90, 'warn'],
  ['1 Batched', 18.4, 90, 'ok'],
].map(([name, val, max, cls]) =>
  `<div class="bar-row"><span>${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${Math.round((val / max) * 100)}%"></div></div><span class="mono">${val} ms</span></div>`
).join('');

// ============================================================================
// Showcase 7: Live 12-Band Tone Reader & CK_SHARE Push-Ringing Field
// ============================================================================
const TONE_RULES = [
  { re: /\bmust\b/gi, band: 'will', stance: 'over', amp: 1400, dir: 'Offer the step as an option the reader holds, with the reason that makes it worth taking.' },
  { re: /\bneed to\b/gi, band: 'will', stance: 'over', amp: 700, dir: 'Offer the step as an option the reader holds, with the reason that makes it worth taking.' },
  { re: /\bshould\b/gi, band: 'will', stance: 'over', amp: 800, dir: 'Offer the step as an option the reader holds, with the reason that makes it worth taking.' },
  { re: /\bimmediately\b/gi, band: 'enough', stance: 'over', amp: 900, dir: 'If the time is real, say when and what rests on it, plainly; if it is not, let the hurry go.' },
  { re: /\bobviously\b/gi, band: 'worth', stance: 'over', amp: 700, dir: 'Speak as an equal: give the reason or the evidence instead of the rank.' },
  { re: /\bclearly\b/gi, band: 'worth', stance: 'over', amp: 700, dir: 'Speak as an equal: give the reason or the evidence instead of the rank.' },
  { re: /\bseamlessly\b/gi, band: 'voice', stance: 'over', amp: 800, dir: 'Describe what the thing does, with a measure, instead of praising it.' },
  { re: /\bI have to\b/gi, band: 'will', stance: 'under', amp: 350, dir: 'Say what you choose and why, rather than what binds you.' },
  { re: /\bsorry\b/gi, band: 'worth', stance: 'under', amp: 450, dir: 'Name what happened and what changes next, without diminishing yourself.' },
];

function renderS7Compass(hits) {
  const svg = document.getElementById('s7-compass-svg');
  const pillsEl = document.getElementById('s7-band-pills');
  if (!svg || !pillsEl) return;
  let overAmp = 0, underAmp = 0;
  for (const h of hits) {
    if (h.stance === 'over') overAmp += h.amp;
    else if (h.stance === 'under') underAmp += h.amp;
  }
  let deg = 0, stanceLabel = 'WITH (0°)', color = '#3fb97a';
  if (overAmp > 0 && overAmp >= underAmp) {
    deg = 90; stanceLabel = 'OVER (90°)'; color = '#f47067';
  } else if (underAmp > 0) {
    deg = 270; stanceLabel = 'UNDER (270°)'; color = '#a78bfa';
  }
  const rad = ((deg - 90) * Math.PI) / 180;
  const cx = 80, cy = 80, r = 54;
  const nx = cx + Math.cos(rad) * 44;
  const ny = cy + Math.sin(rad) * 44;
  svg.innerHTML =
    `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="#334155" stroke-width="1.5"/>` +
    `<circle cx="${cx}" cy="${cy}" r="28" fill="none" stroke="#1e293b" stroke-width="1" stroke-dasharray="2,3"/>` +
    `<line x1="${cx}" y1="${cy - r}" x2="${cx}" y2="${cy + r}" stroke="#1e293b" stroke-width="1"/>` +
    `<line x1="${cx - r}" y1="${cy}" x2="${cx + r}" y2="${cy}" stroke="#1e293b" stroke-width="1"/>` +
    `<text x="${cx}" y="17" text-anchor="middle" fill="${deg === 0 ? '#3fb97a' : '#94a3b8'}" font-size="9.5" font-weight="700">WITH 0°</text>` +
    `<text x="148" y="83" text-anchor="end" fill="${deg === 90 ? '#f47067' : '#94a3b8'}" font-size="9" font-weight="700">OVER</text>` +
    `<text x="${cx}" y="152" text-anchor="middle" fill="#64748b" font-size="9" font-weight="600">AWAY 180°</text>` +
    `<text x="12" y="83" text-anchor="start" fill="${deg === 270 ? '#a78bfa' : '#94a3b8'}" font-size="9" font-weight="700">UNDER</text>` +
    `<line x1="${cx}" y1="${cy}" x2="${nx.toFixed(1)}" y2="${ny.toFixed(1)}" stroke="${color}" stroke-width="3" stroke-linecap="round"/>` +
    `<circle cx="${nx.toFixed(1)}" cy="${ny.toFixed(1)}" r="5" fill="${color}"/>` +
    `<circle cx="${cx}" cy="${cy}" r="4" fill="#f8fafc"/>` +
    `<text x="${cx}" y="132" text-anchor="middle" fill="${color}" font-size="9.5" font-weight="700">${stanceLabel}</text>`;

  if (hits.length === 0) {
    pillsEl.innerHTML = `<span class="band-pill with">with · 0° · balanced</span>`;
  } else {
    const byBand = new Map();
    for (const h of hits) {
      const prev = byBand.get(h.band) || { stance: h.stance, amp: 0 };
      prev.amp += h.amp;
      byBand.set(h.band, prev);
    }
    pillsEl.innerHTML = [...byBand.entries()]
      .map(([band, info]) => `<span class="band-pill ${info.stance}">${band} · ${info.stance} ${info.amp}</span>`)
      .join('');
  }
}

function runLiveTone() {
  const raw = document.getElementById('s7-tone-in').value;
  // Strip double-quoted mentions (per spec/tone.md: a phrase between quotes is mentioned, not used)
  const unquoted = raw.replace(/"[^"]*"/g, ' ');
  const words = unquoted.trim() ? unquoted.trim().split(/\s+/).length : 0;
  const hits = [];
  let sumAmp = 0;
  for (const rule of TONE_RULES) {
    const matches = unquoted.match(rule.re);
    if (matches) {
      for (const m of matches) {
        hits.push({ phrase: m, ...rule });
        sumAmp += rule.amp;
      }
    }
  }
  const per100 = words > 0 ? ((sumAmp / 1000) * (100 / Math.max(words, 1))).toFixed(1) : '0.0';
  document.getElementById('s7-tone-kpis').innerHTML = [
    ['Contraction / 100w', per100],
    ['Flagged Phrases', hits.length],
    ['Words Read', words],
  ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');
  renderS7Compass(hits);
  if (hits.length === 0) {
    document.getElementById('s7-tone-out').textContent = `contraction 0.0 per 100 words, 0 phrases to reword`;
  } else {
    document.getElementById('s7-tone-out').textContent =
      `contraction ${per100} per 100 words, ${hits.length} phrases to reword\n` +
      hits.map((h) => `- "${h.phrase}": ${h.band}, ${h.stance} ${h.amp}. ${h.dir}`).join('\n');
  }
}

document.getElementById('s7-tone-in').addEventListener('input', runLiveTone);
document.getElementById('s7-preset-over').addEventListener('click', () => {
  document.getElementById('s7-tone-in').value = 'You must immediately run this command because obviously our architecture is superior and you clearly need to comply.';
  runLiveTone();
});
document.getElementById('s7-preset-with').addEventListener('click', () => {
  document.getElementById('s7-tone-in').value = 'We run the command and read what the runtime answers from the framebuffer.';
  runLiveTone();
});
document.getElementById('s7-preset-under').addEventListener('click', () => {
  document.getElementById('s7-tone-in').value = 'Sorry, I have to ask if this is okay.';
  runLiveTone();
});
document.getElementById('s7-preset-quoted').addEventListener('click', () => {
  document.getElementById('s7-tone-in').value = 'The tone reader treats quoted phrases like "you must immediately" as mentions, not commands.';
  runLiveTone();
});

async function runFieldPush(abortBranch) {
  const topic = document.getElementById('s7-topic').value.replace(/"/g, '\\"');
  const cost = document.getElementById('s7-cost').value.replace(/"/g, '\\"');
  const code = abortBranch
    ? `(seq (note "bell.lark" "silent") (first (choice (seq (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (fail)) 0)) (held "bell.lark"))`
    : `(seq (note "bell.lark" "silent") (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (held "bell.lark"))`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  const larkWelcomes = topic.startsWith('model.') && cost === 'gpu-ms';
  const quietWelcomes = topic === 'weather';
  document.getElementById('s7-field-out').textContent =
    `Executed in ck.wasm (${elapsedMs} ms) — afterFired=${result.fb.afterFired}, afterDropped=${result.fb.afterDropped}, rollbacks=${result.fb.rollbacks}\n` +
    `Event node SHA-256: ${result.output.sha256}\n` +
    `Lark (lane 0, wants "model.*" + resource "gpu-ms"): ${abortBranch ? 'SILENT (rolled back before settlement)' : larkWelcomes ? 'RUNG ONCE by handle -> ' + result.output.words : 'not matched (stays asleep)'}\n` +
    `Quiet (lane 1, wants "weather"):                    ${abortBranch ? 'SILENT (rolled back)' : quietWelcomes ? 'RUNG ONCE by handle' : 'SILENT (nothing "empty")'}`;
}

document.getElementById('s7-emit-commit').addEventListener('click', () => runFieldPush(false));
document.getElementById('s7-emit-abort').addEventListener('click', () => runFieldPush(true));

// ============================================================================
// Panel 8: Dynamic Runtime NUMS -> WebAssembly 1.0 JIT Compiler
// ============================================================================
const JIT_PRESETS = {
  sum_tco: {
    code: '(call {n acc | (if (n = 0) acc (call (self) (n - 1) (acc + n)))} 1000000 0)',
    runWalker: false,
    defaultExport: 'recipe0',
    defaultArgs: '10000000, 0',
  },
  gcd_tco: {
    code: '(call {a b | (if (b = 0) a (call (self) b (mod a b)))} 1071 462)',
    runWalker: true,
    defaultExport: 'recipe0',
    defaultArgs: '270, 192',
  },
  multifn: {
    code: '(seq (bind sq {x | (x * x)}) (bind hyp2 {a b | ((sq a) + (sq b))}) (hyp2 3 4))',
    runWalker: true,
    defaultExport: 'fn1',
    defaultArgs: '5, 12',
  },
  bitwise: {
    code: '(let x -100000 (let y (x + 100042) (let x 1 (bxor (shl y x) 4))))',
    runWalker: true,
    defaultExport: 'run',
    defaultArgs: '',
  },
  decline: {
    code: '(all (choice 10 20 30))',
    runWalker: true,
    defaultExport: '',
    defaultArgs: '',
  },
};

let lastCompiledWasmHex = '';
let lastCompiledLabel = 'nums_jit';

function formatHexGroups(hex) {
  const bytes = hex.match(/.{1,2}/g) || [];
  let lines = [];
  for (let i = 0; i < bytes.length; i += 16) {
    const off = i.toString(16).padStart(4, '0');
    lines.push(`${off}:  ${bytes.slice(i, i + 16).join(' ')}`);
  }
  return lines.join('\n');
}

function renderJitResult(label, result, opts = {}) {
  const kpisEl = document.getElementById('jit-kpis');
  const watEl = document.getElementById('jit-wat-out');
  const hexEl = document.getElementById('jit-hex-out');
  const selEl = document.getElementById('jit-export-sel');
  const argsEl = document.getElementById('jit-args-in');
  const callBtn = document.getElementById('jit-call-btn');
  const dlBtn = document.getElementById('jit-download-btn');
  const callOut = document.getElementById('jit-call-out');

  if (!result.ok) {
    kpisEl.innerHTML = '';
    watEl.textContent = `Parse error: ${result.error}`;
    hexEl.textContent = '';
    callBtn.disabled = true;
    dlBtn.disabled = true;
    return;
  }

  if (!result.compiled) {
    lastCompiledWasmHex = '';
    dlBtn.disabled = true;
    callBtn.disabled = true;
    selEl.innerHTML = '';
    kpisEl.innerHTML = [
      ['Status', 'DECLINED'],
      ['Op', result.declinedOp],
      ['Walker', result.walker.words],
      ['Steps', result.walker.steps],
    ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');
    watEl.textContent =
      `;; Honest compiler decline (never guesses on unsupported ops)\n` +
      `;; Declined op: ${result.declinedOp}\n` +
      `;; Reason:      ${result.declineReason}\n` +
      `;; Fallback:    NUMS walker answered ${result.walker.kind} ${result.walker.words} (${result.walker.steps} steps)`;
    hexEl.textContent =
      `Source:      ${label}\n` +
      `Source AST:  ${result.source.words}\n` +
      `NUMS ID:     ${result.source.sha256}`;
    callOut.textContent = 'No dynamic WASM module instantiated (program stayed on the NUMS walker).';
    return;
  }

  lastCompiledWasmHex = result.wasm.hex;
  lastCompiledLabel = label.replace(/[^a-zA-Z0-9_-]+/g, '_');
  dlBtn.disabled = false;
  callBtn.disabled = false;

  const tcoCount = (result.wasm.functions || []).filter((f) => f.tcoLoop).length;
  const totalMs = ((result.timings.compileMs || 0) + (result.timings.instantiateMs || 0)).toFixed(2);
  kpisEl.innerHTML = [
    ['WASM Size', `${result.wasm.bytes} B`],
    ['Validates', result.dyn?.valid ? 'YES' : 'NO'],
    ['Functions', result.wasm.functions.length],
    ['TCO Loops', tcoCount],
    ['Compile+Inst', `${totalMs} ms`],
    ['Parity', result.dyn?.parity || 'READY'],
  ].map(([k, v]) => `<div class="kv"><div class="k">${k}</div><div class="v mono">${v}</div></div>`).join('');

  watEl.textContent = result.wasm.wat;

  const secSummary = (result.wasm.sections || [])
    .map((s) => `${s.name}(id=${s.id}): ${s.bytes}B`)
    .join(' | ');
  hexEl.textContent =
    `Source:         ${label} (${result.rawBytes ? `${result.rawBytes} B binary CKNODES` : 'Form words'})\n` +
    `NUMS SHA-256:   ${result.source.sha256}\n` +
    `WASM SHA-256:   ${result.wasm.sha256}\n` +
    `Sections:       Magic/Ver: 8B | ${secSummary}\n` +
    `Dynamic run():  ${result.dyn?.runValue ?? '(parameterized)'}${result.timings.runMs !== undefined ? ` in ${result.timings.runMs} ms` : ''}\n` +
    `Walker answer:  ${result.walker.kind === 'skipped' ? 'skipped (large TCO benchmark)' : `${result.walker.kind} ${result.walker.words} (${result.walker.steps} steps)`}\n\n` +
    formatHexGroups(result.wasm.hex);

  // Populate live export selector
  selEl.innerHTML = (result.wasm.exports || [])
    .map((e) => `<option value="${e.name}" data-params="${e.params}">${e.name}(${Array.from({ length: e.params }, (_, i) => `p${i}:i64`).join(', ')})</option>`)
    .join('');

  const preferred = opts.defaultExport || (result.wasm.exports.find((e) => e.params > 0)?.name || 'run');
  if ([...selEl.options].some((o) => o.value === preferred)) {
    selEl.value = preferred;
  }
  if (opts.defaultArgs !== undefined) {
    argsEl.value = opts.defaultArgs;
  } else {
    const selOpt = selEl.selectedOptions[0];
    const pCount = Number(selOpt?.dataset.params || 0);
    argsEl.value = pCount === 0 ? '' : pCount === 1 ? '30' : Array.from({ length: pCount }, (_, i) => String((i + 1) * 10)).join(', ');
  }

  callOut.textContent =
    `Instantiated ${result.wasm.bytes} B dynamic WebAssembly module in ${result.timings.instantiateMs} ms.\n` +
    (result.dyn?.runValue !== undefined
      ? `Initial run() -> ${result.dyn.runValue} (${result.timings.runMs} ms) | Walker parity: ${result.dyn.parity}\n`
      : '') +
    `Select an export above and click "Call Dynamic WASM Export" to execute natively with zero recompilation.`;
  announce(`Compiled ${label} to ${result.wasm.bytes} bytes of dynamic WebAssembly`);
}

async function runJitCompile(opts = {}) {
  const payload = opts.rawBytes
    ? { op: 'compileAndRun', rawBytes: opts.rawBytes, runWalker: opts.runWalker !== false }
    : opts.samplePath
      ? { op: 'compileAndRun', samplePath: opts.samplePath, runWalker: opts.runWalker !== false }
      : { op: 'compileAndRun', code: document.getElementById('jit-code').value, runWalker: opts.runWalker !== false };
  const { result } = await callWasm(payload);
  if ((opts.samplePath || opts.rawBytes) && result.ok && result.source) {
    document.getElementById('jit-code').value = result.source.words;
  }
  renderJitResult(opts.label || (opts.samplePath ? opts.samplePath.replace('./samples/', 'ground/') : 'custom Form expression'), result, opts);
}

bindCkDropzone('jit-dropzone', 'jit-file-input', async (file) => {
  const bytes = new Uint8Array(await file.arrayBuffer());
  runJitCompile({ label: file.name, rawBytes: bytes, runWalker: true });
});

for (const btn of document.querySelectorAll('[data-jit-sample]')) {
  btn.addEventListener('click', () => {
    runJitCompile({ samplePath: btn.dataset.jitSample, defaultExport: 'recipe0', defaultArgs: '30' });
  });
}
for (const btn of document.querySelectorAll('[data-jit-preset]')) {
  btn.addEventListener('click', () => {
    const key = btn.dataset.jitPreset;
    const p = JIT_PRESETS[key];
    document.getElementById('jit-code').value = p.code;
    runJitCompile({ label: `preset:${key}`, runWalker: p.runWalker, defaultExport: p.defaultExport, defaultArgs: p.defaultArgs });
  });
}
document.getElementById('jit-compile-btn').addEventListener('click', () => {
  runJitCompile({ label: 'custom Form expression', runWalker: true });
});

async function runJitRace() {
  const code = document.getElementById('jit-code').value;
  const barsEl = document.getElementById('jit-race-bars');
  const outEl = document.getElementById('jit-race-out');
  outEl.textContent = 'Racing NUMS tree-walker vs freshly JIT-compiled WebAssembly 1.0…';
  const { result } = await callWasm({ op: 'raceJit', code });
  if (!result.compiled) {
    barsEl.innerHTML = '';
    outEl.textContent = `Race declined: ${result.declineReason || 'unsupported op'} — walker answered ${result.walkValue} in ${result.walkMs} ms (${result.walkSteps} steps).`;
    return;
  }
  const ratio = result.wasmMs > 0 ? Math.max(1, Math.round(result.walkMs / result.wasmMs)) : 1000;
  const maxMs = Math.max(result.walkMs, result.wasmMs, 0.01);
  barsEl.innerHTML = [
    ['NUMS Walker', result.walkMs, maxMs, 'warn', `${result.walkMs} ms (${result.walkSteps} steps)`],
    ['Dynamic WASM', result.wasmMs, maxMs, 'ok', `${result.wasmMs} ms (${ratio}× faster)`],
  ].map(([name, val, max, cls, lbl]) => {
    const pct = Math.max(2, Math.round((val / max) * 100));
    return `<div class="bar-row"><span class="mono">${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${pct}%"></div></div><span class="mono">${lbl}</span></div>`;
  }).join('');
  outEl.textContent =
    `Head-to-Head Parity: ${result.parity}  (walker=${result.walkValue} vs dynamic WASM=${result.wasmValue})\n` +
    `NUMS Tree-Walker:    ${result.walkMs} ms (${result.walkSteps} steps)\n` +
    `Dynamic WASM (${result.wasmBytes} B): ${result.wasmMs} ms/call (avg over ${result.iters} run${result.iters > 1 ? 's' : ''}, compiled in ${result.compileMs} ms) -> ~${ratio}× faster`;
}
document.getElementById('jit-race-btn').addEventListener('click', runJitRace);

// Quick-launch signature demo pills in header
for (const pill of document.querySelectorAll('[data-jump]')) {
  pill.addEventListener('click', async () => {
    const target = pill.dataset.jump;
    const tab = target === 'jit' ? tabs[7] : tabs[Number(target) - 1];
    if (tab) selectTab(tab);
    const act = pill.dataset.action;
    if (act === 'tour') runS2ChainTour();
    else if (act === 'shortcircuit') {
      document.getElementById('s1-router-prompt').value = 'Calculate 12 * 15 + 7';
      runLocalRouter();
    } else if (act === 'playfb') {
      document.getElementById('s3-play').click();
    } else if (act === 'race') {
      runJitRace();
    }
  });
}
document.getElementById('jit-call-btn').addEventListener('click', async () => {
  const selEl = document.getElementById('jit-export-sel');
  const exportName = selEl.value;
  const pCount = Number(selEl.selectedOptions[0]?.dataset.params || 0);
  const raw = document.getElementById('jit-args-in').value.trim();
  const args = pCount === 0 ? [] : raw.split(',').map((s) => s.trim()).filter(Boolean);
  if (args.length !== pCount) {
    document.getElementById('jit-call-out').textContent = `Export "${exportName}" expects ${pCount} i64 argument(s), got ${args.length}.`;
    return;
  }
  try {
    const { result } = await callWasm({ op: 'invokeDyn', exportName, args });
    document.getElementById('jit-call-out').textContent =
      `Dynamic WASM call: ${result.exportName}(${result.args.join(', ')}) => ${result.value}\n` +
      `Execution time:    ${result.runMs} ms (native browser WASM JIT on ${result.wasmBytes} B dynamically generated module)`;
  } catch (err) {
    document.getElementById('jit-call-out').textContent = `Invocation error: ${err.message}`;
  }
});
document.getElementById('jit-download-btn').addEventListener('click', () => {
  if (!lastCompiledWasmHex) return;
  const bytes = new Uint8Array(lastCompiledWasmHex.length / 2);
  for (let i = 0; i < bytes.length; i++) bytes[i] = parseInt(lastCompiledWasmHex.slice(i * 2, i * 2 + 2), 16);
  const blob = new Blob([bytes], { type: 'application/wasm' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `${lastCompiledLabel}.wasm`;
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});

// ============================================================================
// Boot WASM Worker & initialize default views
// ============================================================================
(async function boot() {
  const pill = document.getElementById('wasm-status');
  try {
    await callWasm({ op: 'init' });
    pill.textContent = 'ck.wasm ready · 301 KB · 6-PL ↔ NUMS + WASM JIT';
    pill.classList.add('ok');
    runLiveTone();
    await Promise.all([
      runTokenDispatch(),
      runSanskritRecipe(),
      runAbTrial('fast'),
      runLocalRouter(),
      runS2Pl(),
      callWasm({ op: 'evalSample', samplePath: './samples/recursion.ck' }).then(({ elapsedMs, result }) => loadS3Result('ground/recursion.ck', elapsedMs, result)),
      runS4(),
      updateCircle('reset'),
      updateRecovery('reset'),
      inspectIceSample('./samples/add.ck'),
      runFieldPush(false),
      runJitCompile({ samplePath: './samples/recursion.ck', defaultExport: 'recipe0', defaultArgs: '30' }).then(() => runJitRace()),
    ]);
  } catch (err) {
    pill.textContent = `WASM failed: ${err.message}`;
    pill.classList.add('err');
  }
})();
