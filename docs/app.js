// coherence-seed Interactive WebAssembly Showcase Controller
const worker = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' });
let nextReqId = 1;
const pending = new Map();

function rejectAllPending(reason) {
  for (const [, p] of pending) {
    p.reject(new Error(reason));
  }
  pending.clear();
  const pill = document.getElementById('wasm-status');
  if (pill) {
    pill.textContent = `Worker error: ${reason}`;
    pill.classList.remove('ok');
    pill.classList.add('err');
  }
}

worker.addEventListener('message', (ev) => {
  const { id, ...rest } = ev.data || {};
  const p = pending.get(id);
  if (!p) return;
  pending.delete(id);
  if (rest.ok) p.resolve(rest);
  else p.reject(new Error(rest.error || 'WASM error'));
});
worker.addEventListener('error', (ev) => {
  rejectAllPending(ev.message || 'Web Worker crashed');
});
worker.addEventListener('messageerror', () => {
  rejectAllPending('Worker message deserialization failed');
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

function escapeFormStr(s) {
  return String(s ?? '')
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\r/g, '\\r')
    .replace(/\n/g, '\\n')
    .replace(/\t/g, '\\t');
}

function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
  }[c]));
}

function renderKvGrid(el, pairs) {
  if (!el) return;
  const frag = document.createDocumentFragment();
  for (const [k, v] of pairs) {
    const kv = document.createElement('div');
    kv.className = 'kv';
    const kd = document.createElement('div');
    kd.className = 'k';
    kd.textContent = String(k);
    const vd = document.createElement('div');
    vd.className = 'v mono';
    vd.textContent = String(v);
    kv.append(kd, vd);
    frag.append(kv);
  }
  el.replaceChildren(frag);
}

function renderBars(el, rows) {
  if (!el) return;
  const frag = document.createDocumentFragment();
  for (const [name, val, max, cls, label, monoName = true] of rows) {
    const row = document.createElement('div');
    row.className = 'bar-row';
    const nSpan = document.createElement('span');
    if (monoName) nSpan.className = 'mono';
    nSpan.textContent = String(name);
    const track = document.createElement('div');
    track.className = 'bar-track';
    const fill = document.createElement('div');
    fill.className = cls ? `bar-fill ${cls}` : 'bar-fill';
    const pct = Math.max(2, Math.min(100, Math.round((val / Math.max(max, 1e-9)) * 100)));
    fill.style.width = `${pct}%`;
    track.append(fill);
    const lSpan = document.createElement('span');
    lSpan.className = 'mono';
    lSpan.textContent = String(label);
    row.append(nSpan, track, lSpan);
    frag.append(row);
  }
  el.replaceChildren(frag);
}

function renderSelectOptions(selEl, items) {
  if (!selEl) return;
  const frag = document.createDocumentFragment();
  for (const it of items) {
    const opt = new Option(it.label, it.value);
    if (it.params !== undefined) opt.dataset.params = String(it.params);
    if (it.retType !== undefined) opt.dataset.retType = String(it.retType);
    frag.append(opt);
  }
  selEl.replaceChildren(frag);
}

function safeAsync(fn, errOutId) {
  return async (...args) => {
    try {
      return await fn(...args);
    } catch (err) {
      const msg = `Error: ${err?.message || err}`;
      if (errOutId) {
        const el = document.getElementById(errOutId);
        if (el) el.textContent = msg;
      }
      announce(msg);
      return null;
    }
  };
}

// Per-panel sequence counters to discard stale out-of-order worker responses
const reqSeq = {
  s1Token: 0, s1Sanskrit: 0, s1Ab: 0, s1Router: 0,
  s2: 0, s3: 0, s4: 0, s6: 0, tone: 0, field: 0, jit: 0, jitRace: 0,
};

// ============================================================================
// Accessible Tabs (supports focusgroup + keyboard fallback + #showcase=N hash)
// ============================================================================
const tablist = document.getElementById('showcase-tablist');
const tabs = [...tablist.querySelectorAll('[role="tab"]')];
const panels = tabs.map((t) => document.getElementById(t.dataset.panel));
let wasmBootReady = false;
const initializedTabs = new Set();

function findTabByShowcase(sc) {
  if (!sc) return null;
  return tabs.find((t) => t.dataset.showcase === String(sc)) || null;
}

function getActiveShowcase() {
  const active = tabs.find((t) => t.getAttribute('aria-selected') === 'true');
  return active ? active.dataset.showcase : '1';
}

function ensureTabInitialized(sc) {
  if (!wasmBootReady || !sc || initializedTabs.has(sc)) return Promise.resolve();
  initializedTabs.add(sc);
  switch (sc) {
    case '1':
      return Promise.all([
        safeAsync(runTokenDispatch, 's1-token-out')(),
        safeAsync(runSanskritRecipe, 's1-sanskrit-out')(),
        safeAsync(() => runAbTrial('fast'), 's1-ab-out')(),
        safeAsync(runLocalRouter, 's1-router-out')(),
      ]);
    case '2':
      return safeAsync(runS2Pl, 's2-pl-rt')();
    case '3':
      return safeAsync(async () => {
        const seq = ++reqSeq.s3;
        const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: './samples/recursion.ck' });
        if (seq !== reqSeq.s3) return;
        loadS3Result('ground/recursion.ck', elapsedMs, result);
      }, 's3-result')();
    case '4':
      return safeAsync(runS4, 's4-out')();
    case '5':
      return Promise.all([
        safeAsync(() => updateCircle('reset'), 's5-circle-out')(),
        safeAsync(() => updateRecovery('reset'), 's5-rec-out')(),
      ]);
    case '6':
      return safeAsync(() => inspectIceSample('./samples/add.ck'), 's6-ice-out')();
    case '7':
      return Promise.all([
        safeAsync(runLiveTone, 's7-tone-out')(),
        safeAsync(() => runFieldPush(false), 's7-field-out')(),
      ]);
    case 'jit':
      return safeAsync(async () => {
        if (pendingSharedState?.showcase === 'jit' && pendingSharedState.code) {
          await runJitCompile({ label: 'shared permalink', runWalker: true });
        } else {
          await runJitCompile({ samplePath: './samples/recursion.ck', defaultExport: 'recipe0', defaultArgs: '30', runWalker: true });
          await runJitRace();
        }
      }, 'jit-wat-out')();
    default:
      return Promise.resolve();
  }
}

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
  if (tab.dataset.showcase) {
    ensureTabInitialized(tab.dataset.showcase);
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

function encodeB64Url(str) {
  const bytes = new TextEncoder().encode(str);
  let bin = '';
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function decodeB64Url(b64) {
  try {
    const pad = b64.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((b64.length + 3) % 4);
    const bin = atob(pad);
    const bytes = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
    return new TextDecoder().decode(bytes);
  } catch {
    return null;
  }
}

function bindCmdEnter(elId, fn) {
  const el = document.getElementById(elId);
  if (!el) return;
  el.addEventListener('keydown', (ev) => {
    if (ev.key === 'Enter' && (ev.metaKey || ev.ctrlKey)) {
      if (ev.isComposing || ev.keyCode === 229) return;
      ev.preventDefault();
      fn();
    }
  });
}

async function copyShareLink(hashStr, btnEl) {
  const full = `${location.origin}${location.pathname}#${hashStr}`;
  history.replaceState(null, '', `#${hashStr}`);
  try {
    await navigator.clipboard.writeText(full);
    const orig = btnEl.textContent;
    btnEl.textContent = '✓ Copied Link';
    setTimeout(() => { btnEl.textContent = orig; }, 1600);
  } catch {
    announce(`Updated URL hash: #${hashStr}`);
  }
}

let pendingSharedState = null;

function syncFromHash() {
  const raw = location.hash.replace(/^#/, '');
  const params = new URLSearchParams(raw);
  const sc = params.get('showcase');
  const codeB64 = params.get('code');
  if (codeB64) {
    const decoded = decodeB64Url(codeB64);
    if (decoded !== null) {
      pendingSharedState = { showcase: sc, lang: params.get('lang'), code: decoded };
      if (sc === '2') {
        document.getElementById('s2-pl-src').value = decoded;
        if (params.get('lang')) setS2SrcButtons(params.get('lang'));
        if (wasmBootReady) safeAsync(runS2Pl, 's2-pl-rt')();
      } else if (sc === 'jit') {
        document.getElementById('jit-code').value = decoded;
        if (wasmBootReady) safeAsync(() => runJitCompile({ label: 'shared permalink', runWalker: true }), 'jit-wat-out')();
      }
    }
  }
  if (sc) {
    const target = findTabByShowcase(sc);
    if (target) selectTab(target, false);
  }
}
window.addEventListener('hashchange', syncFromHash);

// ============================================================================
// Showcase 1: Executable Tokens, Sanskrit Word Recipes & Live A/B Swap
// ============================================================================
async function runTokenDispatch() {
  const seq = ++reqSeq.s1Token;
  const rawA = document.getElementById('s1-a').value.trim();
  const rawB = document.getElementById('s1-b').value.trim();
  const a = Number(rawA === '' ? '25' : rawA);
  const b = Number(rawB === '' ? '5' : rawB);
  const outEl = document.getElementById('s1-token-out');
  if (!Number.isSafeInteger(a) || !Number.isSafeInteger(b)) {
    outEl.textContent = 'Operands A and B must be safe integers.';
    return;
  }
  const code = `(call {x y | (x - y)} ${a} ${b})`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (seq !== reqSeq.s1Token) return;
  if (!result.ok) {
    outEl.textContent = `Evaluation error: ${result.error}`;
    return;
  }
  const val = result.output.words;
  let metalNote = 'Custom operand pair — Form recipe result feeds into next input frame.';
  if (a === 25 && b === 5) metalNote = 'Observed 8-lane Llama 3.2 3B Metal next token: 14 (matches greedy llama.cpp)';
  if (a === 25 && b === 3) metalNote = 'Observed 8-lane Llama 3.2 3B Metal next token: 56012 (matches greedy llama.cpp)';
  outEl.textContent =
    `Triggered token:    128006 -> Form recipe ${code}\n` +
    `WASM outcome:       ${result.kind} ${val}  (${elapsedMs} ms, ${result.fb.steps} steps)\n` +
    `Canonical print:    ${result.output.canonical}\n` +
    `Content SHA-256:    ${result.output.sha256}\n` +
    `Metal worker match: ${metalNote}`;
}

async function runSanskritRecipe() {
  const seq = ++reqSeq.s1Sanskrit;
  const rawSp = document.getElementById('s1-speaker').value;
  const rawPl = document.getElementById('s1-place').value;
  const rawDay = document.getElementById('s1-day').value.trim();
  const day = Number(rawDay === '' ? '100' : rawDay);
  const outEl = document.getElementById('s1-sanskrit-out');
  if (!Number.isSafeInteger(day)) {
    outEl.textContent = 'Day must be a safe integer.';
    return;
  }
  const sp = escapeFormStr(rawSp);
  const pl = escapeFormStr(rawPl);
  const code = `(tuple "${sp}" "${pl}" (${day} + 1))`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (seq !== reqSeq.s1Sanskrit) return;
  if (!result.ok) {
    outEl.textContent = `Evaluation error: ${result.error}`;
    return;
  }
  outEl.textContent =
    `Utterance:     अहम् अत्र। श्वः।  (I here. Tomorrow.)\n` +
    `Context node:  (sa.context "${sp}" "Ravi" "${pl}" ${day})\n` +
    `WASM resolved: ${result.output.words}  (${elapsedMs} ms)\n` +
    `Gloss output:  ${rawSp} ${rawPl}। ${day + 1}।\n` +
    `Content ID:    ${result.output.sha256}`;
}

async function runAbTrial(mode) {
  const seq = ++reqSeq.s1Ab;
  const outEl = document.getElementById('s1-ab-out');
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
    if (seq !== reqSeq.s1Ab) return;
    if (!bRes.result.ok || !cRes.result.ok) {
      outEl.textContent = `A/B eval error: ${bRes.result.error || cRes.result.error}`;
      return;
    }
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
  outEl.textContent =
    `Live A/B Trial ${idLabel} — executed in ck.wasm:\n` +
    lines.join('\n') + '\n' +
    `Verdict: ${decision} | total steps: incumbent=${incSteps}, candidate=${candSteps}`;
}

document.getElementById('s1-run-token').addEventListener('click', safeAsync(runTokenDispatch, 's1-token-out'));
document.getElementById('s1-preset-20').addEventListener('click', safeAsync(async () => {
  document.getElementById('s1-a').value = 25;
  document.getElementById('s1-b').value = 5;
  await runTokenDispatch();
}, 's1-token-out'));
document.getElementById('s1-preset-22').addEventListener('click', safeAsync(async () => {
  document.getElementById('s1-a').value = 25;
  document.getElementById('s1-b').value = 3;
  await runTokenDispatch();
}, 's1-token-out'));
document.getElementById('s1-run-sanskrit').addEventListener('click', safeAsync(runSanskritRecipe, 's1-sanskrit-out'));
for (const btn of document.querySelectorAll('[data-ab]')) {
  btn.addEventListener('click', safeAsync(() => runAbTrial(btn.dataset.ab), 's1-ab-out'));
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
  const seq = ++reqSeq.s1Router;
  const prompt = (document.getElementById('s1-router-prompt').value || '').trim();
  const barsEl = document.getElementById('s1-router-bars');
  const outEl = document.getElementById('s1-router-out');
  const m = prompt.match(/^(?:calculate|compute)\s+(.+?)\??$/i);
  if (m) {
    let formCode = null;
    try { formCode = infixMathToForm(m[1]); } catch { formCode = null; }
    if (formCode) {
      const { elapsedMs, result } = await callWasm({ op: 'evalWords', code: formCode });
      if (seq !== reqSeq.s1Router) return;
      if (!result.ok) {
        outEl.textContent = `Form evaluation error: ${result.error}`;
        return;
      }
      renderBars(barsEl, [
        ['Form (native)', 39, 44431, 'ok', '39 ms · 100% (recorded)'],
        ['qwen38-q8', 15150, 44431, '', '15,150 ms · 4/5 (recorded)'],
        ['ds41flash', 22465, 44431, '', '22,465 ms · 4/5 (recorded)'],
        ['qwen38-q4', 22962, 44431, 'warn', '22,962 ms · 4/5 (recorded)'],
        ['llama-q4', 44431, 44431, 'err', '44,431 ms · 1/5 (recorded)'],
      ]);
      outEl.textContent =
        `{"model":"Form","source":"computed","status":"stop","text":${JSON.stringify(result.output.words)},"wasm_ms":${elapsedMs},"native_local_ask_ms":39}\n` +
        `Form expression:  ${formCode}  (evaluated live in ck.wasm)\n` +
        `Content SHA-256:  ${result.output.sha256}\n` +
        `Comparison bars show recorded Apple Silicon Metal exam runs (388× faster than qwen38-q8's 15,150 ms).`;
      return;
    }
  }
  const isCode = /\b(rust|python|function|parse|code|sql|compile|algorithm)\b/i.test(prompt);
  const task = isCode ? 'code' : prompt.length > 140 ? 'summary' : 'knowledge';
  const chosen = prompt.length > 140 ? 'ds41flash' : 'qwen38-q8';
  renderBars(barsEl, [
    ['qwen38-q8', 80, 100, chosen === 'qwen38-q8' ? 'ok' : '', 'chat·learn·lens'],
    ['qwen38-q4', 75, 100, '', 'chat·learn·lens'],
    ['ds41flash', 85, 100, chosen === 'ds41flash' ? 'ok' : '', 'long·messages'],
    ['llama-q4', 40, 100, 'warn', 'chat·learn'],
  ]);
  outEl.textContent =
    `{"task":"${task}","model":"${chosen}","placement":"cold","router":"client-mirror"}\n` +
    `Eligible native Metal models: qwen38-q8 (27B Q8), qwen38-q4 (27B Q4), ds41flash (DeepSeek), llama-q4 (3B).\n` +
    `Run locally via: printf '{"prompt":${JSON.stringify(prompt)},"max_tokens":96}\\n' | make -s local-route`;
}

document.getElementById('s1-router-run').addEventListener('click', safeAsync(runLocalRouter, 's1-router-out'));
for (const btn of document.querySelectorAll('[data-router-preset]')) {
  btn.addEventListener('click', safeAsync(async () => {
    document.getElementById('s1-router-prompt').value = btn.dataset.routerPreset;
    await runLocalRouter();
  }, 's1-router-out'));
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
let currentPlModuleId = 0;
let tourToken = 0;

function cancelTour() {
  tourToken++;
}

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
  const seq = ++reqSeq.s2;
  const src = document.getElementById('s2-pl-src').value;
  const { elapsedMs, result } = await callWasm({ op: 'plToNums', lang: currentS2SrcLang, code: src });
  if (seq !== reqSeq.s2) return;
  lastS2PlResult = result;
  const kpisEl = document.getElementById('s2-pl-kpis');
  const rtEl = document.getElementById('s2-pl-rt');
  const selEl = document.getElementById('s2-wasm-export');
  const execBtn = document.getElementById('s2-wasm-exec');
  const execOut = document.getElementById('s2-wasm-out');

  if (!result.ok) {
    currentPlModuleId = 0;
    kpisEl.replaceChildren();
    rtEl.textContent = `Parse error (${currentS2SrcLang}): ${result.error}`;
    document.getElementById('s2-pl-view').textContent = '';
    selEl.replaceChildren();
    execBtn.disabled = true;
    const dlCkBtn = document.getElementById('s2-pl-download-ck');
    if (dlCkBtn) dlCkBtn.disabled = true;
    return;
  }

  const st = result.structure;
  const exactCount = (result.roundTrip || []).filter((x) => x.exactMatch).length;
  const totalRt = (result.roundTrip || []).length;
  renderKvGrid(kpisEl, [
    ['NUMS Nodes', result.nums.nodes],
    ['CKNODES', `${result.nums.cknodesBytes} B`],
    ['Structure', `${st.interfaces}I · ${st.classes}C · ${st.fields}F · ${st.methods}M · ${st.functions}Fn`],
    ['Docs Kept', st.docs],
    ['Round-Trip', `${exactCount}/${totalRt} EXACT`],
    ['Elapsed', `${elapsedMs} ms`],
  ]);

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
    currentPlModuleId = result.wasm.moduleId || 0;
    renderSelectOptions(
      selEl,
      result.wasm.exports.map((e) => ({
        value: e.wasmName,
        label: `${e.displayName}(${e.params.join(', ')}) -> ${e.retType || 'int'}`,
        params: e.params.length,
        retType: e.retType || 'int',
      }))
    );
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
    currentPlModuleId = 0;
    selEl.replaceChildren();
    execBtn.disabled = true;
    execOut.textContent = 'No pure i64/bool exports compiled.';
  }
  const dlCkBtn = document.getElementById('s2-pl-download-ck');
  if (dlCkBtn) dlCkBtn.disabled = !result.nums?.cknodesHex;
  announce(`Lowered ${result.sourceLang} package to ${result.nums.nodes} NUMS nodes with ${exactCount}/${totalRt} round-trip invariance`);
}

document.getElementById('s2-pl-src').value = S2_DEFAULT_PY;
document.getElementById('s2-pl-src').addEventListener('input', cancelTour);

for (const btn of document.querySelectorAll('[data-s2-preset]')) {
  btn.addEventListener('click', safeAsync(async () => {
    cancelTour();
    const key = btn.dataset.s2Preset;
    for (const b of document.querySelectorAll('[data-s2-preset]')) {
      b.setAttribute('aria-pressed', String(b === btn));
    }
    document.getElementById('s2-pl-src').value = S2_PRESETS[key];
    setS2SrcButtons('python');
    document.getElementById('s2-tour-log').textContent = '';
    await runS2Pl();
  }, 's2-pl-rt'));
}

async function runS2ChainTour() {
  if (!lastS2PlResult || !lastS2PlResult.ok) {
    await runS2Pl();
    if (!lastS2PlResult || !lastS2PlResult.ok) return;
  }
  const myToken = ++tourToken;
  const logEl = document.getElementById('s2-tour-log');
  const chain = ['python', 'csharp', 'java', 'typescript', 'rust', 'go'];
  const baselineSha = lastS2PlResult.nums.sha256;
  let hops = [];
  for (let i = 0; i < chain.length; i++) {
    if (myToken !== tourToken) return;
    const lang = chain[i];
    const nextTgt = chain[(i + 1) % chain.length];
    if (lastS2PlResult.views[lang]) {
      document.getElementById('s2-pl-src').value = lastS2PlResult.views[lang];
    }
    setS2SrcButtons(lang);
    setS2TargetButtons(nextTgt);
    await runS2Pl();
    if (myToken !== tourToken) return;
    const ok = lastS2PlResult.ok && lastS2PlResult.nums.sha256 === baselineSha;
    hops.push(`${lang.toUpperCase()}${ok ? '✓' : '✗'}`);
    logEl.textContent = `6-Hop Chain: ${hops.join(' → ')} | Unbroken NUMS SHA-256: ${baselineSha.slice(0, 20)}…`;
    await new Promise((r) => setTimeout(r, 220));
  }
}
document.getElementById('s2-pl-tour').addEventListener('click', safeAsync(runS2ChainTour, 's2-pl-rt'));

for (const btn of document.querySelectorAll('[data-s2-src]')) {
  btn.addEventListener('click', safeAsync(async () => {
    cancelTour();
    const newLang = btn.dataset.s2Src;
    if (lastS2PlResult && lastS2PlResult.ok && lastS2PlResult.views[newLang]) {
      document.getElementById('s2-pl-src').value = lastS2PlResult.views[newLang];
    }
    setS2SrcButtons(newLang);
    await runS2Pl();
  }, 's2-pl-rt'));
}

for (const btn of document.querySelectorAll('[data-s2-tgt]')) {
  btn.addEventListener('click', () => {
    setS2TargetButtons(btn.dataset.s2Tgt);
    renderS2TargetView();
  });
}

document.getElementById('s2-pl-run').addEventListener('click', safeAsync(() => {
  cancelTour();
  return runS2Pl();
}, 's2-pl-rt'));
bindCmdEnter('s2-pl-src', safeAsync(() => {
  cancelTour();
  return runS2Pl();
}, 's2-pl-rt'));
document.getElementById('s2-pl-download-ck').addEventListener('click', () => {
  const hex = lastS2PlResult?.nums?.cknodesHex;
  if (!hex) return;
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  const blob = new Blob([bytes], { type: 'application/octet-stream' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `${(lastS2PlResult.packageName || 'package').replace(/[^a-zA-Z0-9_-]+/g, '_')}.ck`;
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});
document.getElementById('s2-share-btn').addEventListener('click', (e) => {
  const code = document.getElementById('s2-pl-src').value;
  copyShareLink(`showcase=2&lang=${encodeURIComponent(currentS2SrcLang)}&code=${encodeB64Url(code)}`, e.currentTarget);
});
document.getElementById('s2-pl-bounce').addEventListener('click', safeAsync(async () => {
  cancelTour();
  const plLangs = ['python', 'csharp', 'java', 'typescript', 'rust', 'go'];
  if (!lastS2PlResult || !lastS2PlResult.ok) return;
  const nextSrc = plLangs.includes(currentS2Target) ? currentS2Target : 'rust';
  document.getElementById('s2-pl-src').value = lastS2PlResult.views[nextSrc];
  setS2SrcButtons(nextSrc);
  const nextTgt = plLangs[(plLangs.indexOf(nextSrc) + 1) % plLangs.length];
  setS2TargetButtons(nextTgt);
  await runS2Pl();
}, 's2-pl-rt'));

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
    const { result } = await callWasm({ op: 'invokePlWasm', exportName, args, moduleId: currentPlModuleId });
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
  renderKvGrid(document.getElementById('s3-kpis'), [
    ['Step', f.step],
    ['Mode', f.mode],
    ['Nodes', f.nodes],
    ['Frames', f.frames],
    ['Choices', f.choices],
    ['Trail', f.trail],
  ]);

  renderBars(document.getElementById('s3-bars'), [
    ['nodes', f.nodes, Math.max(s3Peak.nodes, 1), '', f.nodes],
    ['leaf-bytes', f.leafBytes, Math.max(s3Peak.leafBytes, 1), 'ok', f.leafBytes],
    ['children', f.children, Math.max(s3Peak.children, 1), '', f.children],
    ['call frames', f.frames, Math.max(s3Peak.frames, 1), 'warn', f.frames],
    ['choice-points', f.choices, Math.max(s3Peak.choices, 1), 'err', f.choices],
  ]);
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
  btn.addEventListener('click', safeAsync(async () => {
    const seq = ++reqSeq.s3;
    const path = btn.dataset.s3Sample;
    const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
    if (seq !== reqSeq.s3) return;
    loadS3Result(path.replace('./samples/', 'ground/'), elapsedMs, result);
  }, 's3-result'));
}
document.getElementById('s3-run-custom').addEventListener('click', safeAsync(async () => {
  const seq = ++reqSeq.s3;
  const code = document.getElementById('s3-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (seq !== reqSeq.s3) return;
  loadS3Result('custom Form expression', elapsedMs, result);
}, 's3-result'));
bindCmdEnter('s3-code', () => document.getElementById('s3-run-custom').click());
document.getElementById('s3-slider').addEventListener('input', (e) => renderS3Frame(Number(e.target.value)));
document.getElementById('s3-prev').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) - 1));
document.getElementById('s3-next').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) + 1));
document.getElementById('s3-play').addEventListener('click', () => {
  if (s3Timer) { clearInterval(s3Timer); s3Timer = null; return; }
  if (!s3Frames.length) return;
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

async function runS4() {
  const seq = ++reqSeq.s4;
  const code = document.getElementById('s4-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (seq !== reqSeq.s4) return;
  if (!result.ok) {
    document.getElementById('s4-kpis').replaceChildren();
    document.getElementById('s4-out').textContent = `Parse error: ${result.error}`;
    return;
  }
  renderKvGrid(document.getElementById('s4-kpis'), [
    ['Outcome', result.kind],
    ['Steps', result.fb.steps],
    ['Rollbacks', result.fb.rollbacks],
    ['Cuts', result.fb.cuts],
    ['After Fired', result.fb.afterFired],
    ['After Dropped', result.fb.afterDropped],
  ]);
  renderS4FlowSvg(result);
  document.getElementById('s4-out').textContent =
    `Answer (${elapsedMs} ms): ${result.output.words}\n` +
    `Canonical:           ${result.output.canonical}\n` +
    `SHA-256:             ${result.output.sha256}`;
}

for (const btn of document.querySelectorAll('[data-s4]')) {
  btn.addEventListener('click', safeAsync(async () => {
    document.getElementById('s4-code').value = S4_PRESETS[btn.dataset.s4];
    await runS4();
  }, 's4-out'));
}
document.getElementById('s4-run').addEventListener('click', safeAsync(runS4, 's4-out'));
bindCmdEnter('s4-code', safeAsync(runS4, 's4-out'));

// ============================================================================
// Showcase 5: Sovereign Consent State Machine & Rank Adapter Bars
// ============================================================================
const circleState = { shared: false, listening: false, paused: false, log: [] };

async function updateCircle(action) {
  const priv = document.getElementById('s5-private').value;
  const rawEx = document.getElementById('s5-excerpt').value;
  const ex = escapeFormStr(rawEx);
  const { result } = await callWasm({ op: 'evalWords', code: `"${ex}"` });
  if (!result.ok) {
    document.getElementById('s5-circle-out').textContent = `WASM hash error: ${result.error}`;
    return;
  }
  const excerptId = result.output.sha256.slice(0, 24);
  if (action === 'reset') {
    circleState.shared = false;
    circleState.listening = false;
    circleState.paused = false;
    circleState.log = ['Circle established (client-side mirror of satsang/ rules; SHA-256 IDs computed live in ck.wasm).'];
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
      circleState.log.push(`Broker circle-read -> DELIVERED: Alice (first-person account): "${rawEx}"`);
    }
  }
  document.getElementById('s5-circle-out').textContent =
    `Owner grant: ${circleState.shared ? 'ACTIVE' : 'none'} | Listener: ${circleState.paused ? 'PAUSED' : circleState.listening ? 'LISTENING' : 'silent (0 records)'}\n` +
    `Private line custody: Alice local journal only ("${priv.slice(0, 32)}${priv.length > 32 ? '…' : ''}")\n` +
    `Excerpt content ID:   ${result.output.sha256}\n\n` +
    circleState.log.join('\n');
}

document.getElementById('s5-grant').addEventListener('click', safeAsync(() => updateCircle('grant'), 's5-circle-out'));
document.getElementById('s5-listen').addEventListener('click', safeAsync(() => updateCircle('listen'), 's5-circle-out'));
document.getElementById('s5-read').addEventListener('click', safeAsync(() => updateCircle('read'), 's5-circle-out'));
document.getElementById('s5-pause').addEventListener('click', safeAsync(() => updateCircle('pause'), 's5-circle-out'));
document.getElementById('s5-reset').addEventListener('click', safeAsync(() => updateCircle('reset'), 's5-circle-out'));

// Owner Key Recovery simulator (client-side mirror of spec/key-recovery.md + live ck.wasm SHA-256)
const recState = { enrolled: false, cancelled: false, rotated: false, charterId: '', successorId: '', log: [] };

async function updateRecovery(action) {
  if (action === 'reset') {
    recState.enrolled = false;
    recState.cancelled = false;
    recState.rotated = false;
    recState.charterId = '';
    recState.successorId = '';
    recState.log = ['Episode 0 pristine (client-side mirror of recovery/ rules; charter/successor SHA-256 computed in ck.wasm).'];
  } else if (action === 'enroll') {
    const { result } = await callWasm({ op: 'evalWords', code: '(tuple "rekey.charter" "Alice" "satsang-demo" "delegate-pub-1")' });
    if (!result.ok) {
      document.getElementById('s5-rec-out').textContent = `WASM error: ${result.error}`;
      return;
    }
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
      if (!result.ok) {
        document.getElementById('s5-rec-out').textContent = `WASM error: ${result.error}`;
        return;
      }
      recState.rotated = true;
      recState.successorId = result.output.sha256;
      recState.log.push('recovery/apply.ck -> VERIFIED dual signatures (delegate + replacement key). Retired episode 0 archived.');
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

document.getElementById('s5-rec-enroll').addEventListener('click', safeAsync(() => updateRecovery('enroll'), 's5-rec-out'));
document.getElementById('s5-rec-cancel').addEventListener('click', safeAsync(() => updateRecovery('cancel'), 's5-rec-out'));
document.getElementById('s5-rec-apply').addEventListener('click', safeAsync(() => updateRecovery('apply'), 's5-rec-out'));
document.getElementById('s5-rec-reset').addEventListener('click', safeAsync(() => updateRecovery('reset'), 's5-rec-out'));

renderBars(document.getElementById('s5-rank-bars'), [
  ['Frozen parent', 16, 22, '', '16/22', false],
  ['Raw factors', 13, 22, 'err', '13/22', false],
  ['Dynamic scope', 17, 22, 'warn', '17/22', false],
  ['Caller-bound', 22, 22, 'ok', '22/22', false],
]);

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
  const seq = ++reqSeq.s6;
  lastIceLoaded = { label: path.replace('./samples/', 'ground/'), samplePath: path, rawBytes: null };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
  if (seq !== reqSeq.s6) return;
  renderIceResult(lastIceLoaded.label, elapsedMs, result);
}

async function inspectIceFile(file) {
  const seq = ++reqSeq.s6;
  const bytes = new Uint8Array(await file.arrayBuffer());
  lastIceLoaded = { label: file.name, samplePath: null, rawBytes: bytes };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', rawBytes: bytes });
  if (seq !== reqSeq.s6) return;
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
  btn.addEventListener('click', safeAsync(() => inspectIceSample(btn.dataset.s6Sample), 's6-ice-out'));
}
bindCkDropzone('s6-dropzone', 's6-file-input', safeAsync(inspectIceFile, 's6-ice-out'));
document.getElementById('s6-send-jit').addEventListener('click', safeAsync(async () => {
  const jitTab = findTabByShowcase('jit');
  if (jitTab) {
    initializedTabs.add('jit');
    selectTab(jitTab);
  }
  if (lastIceLoaded.rawBytes) {
    await runJitCompile({ label: lastIceLoaded.label, rawBytes: lastIceLoaded.rawBytes, runWalker: true });
  } else {
    await runJitCompile({ samplePath: lastIceLoaded.samplePath, runWalker: true });
  }
}, 'jit-wat-out'));

renderBars(document.getElementById('s6-metal-bars'), [
  ['4 Separate', 86.9, 90, 'warn', '86.9 ms', false],
  ['1 Batched', 18.4, 90, 'ok', '18.4 ms', false],
]);

// ============================================================================
// Showcase 7: Authentic 12-Band Multilingual Wave Tone Engine (tone/rows.ck in ck.wasm)
// ============================================================================
function renderS7Compass(res) {
  const svg = document.getElementById('s7-compass-svg');
  const pillsEl = document.getElementById('s7-band-pills');
  if (!svg || !pillsEl || !res?.ok) return;

  const stanceColors = { with: '#3fb97a', over: '#f47067', under: '#a78bfa', away: '#94a3b8' };
  const color = stanceColors[res.netStance] || '#3fb97a';
  const cx = 90, cy = 90, rOuter = 48;
  // Phase orientation: 0° = North (WITH), 90° = East (OVER), 180° = South (AWAY), 270° = West (UNDER)
  const rad = ((res.netPhaseDeg - 90) * Math.PI) / 180;
  const nx = cx + Math.cos(rad) * 36;
  const ny = cy + Math.sin(rad) * 36;

  // Draw 12-band radial spokes inside the compass ring (clear of OVER/UNDER labels)
  let spokes = '';
  const maxAmp = Math.max(...(res.bands || []).map((b) => b.amplitude), 600);
  for (const b of (res.bands || [])) {
    const a = ((b.index * 30) - 90) * Math.PI / 180;
    const len = b.amplitude > 0 ? 10 + Math.min(34, (b.amplitude / maxAmp) * 34) : 5;
    const x2 = cx + Math.cos(a) * len;
    const y2 = cy + Math.sin(a) * len;
    const bc = b.amplitude > 0 ? (stanceColors[b.stance] || '#58a6ff') : '#1e293b';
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

let toneDebounceTimer = null;
async function runLiveTone() {
  const seq = ++reqSeq.tone;
  const text = document.getElementById('s7-tone-in').value;
  const { elapsedMs, result } = await callWasm({ op: 'toneRead', text });
  if (seq !== reqSeq.tone) return;
  if (!result.ok) {
    document.getElementById('s7-tone-out').textContent = `Tone error: ${result.error}`;
    return;
  }
  renderKvGrid(document.getElementById('s7-tone-kpis'), [
    ['Contraction / 100w', result.per100],
    ['Openness', result.openness],
    ['Flagged Phrases', result.flags],
    ['Words Read', `${result.words} (${elapsedMs}ms)`],
  ]);
  renderS7Compass(result);
  document.getElementById('s7-tone-out').textContent = result.feedback;
}

function setTonePreset(text) {
  clearTimeout(toneDebounceTimer);
  document.getElementById('s7-tone-in').value = text;
  safeAsync(runLiveTone, 's7-tone-out')();
}

document.getElementById('s7-tone-in').addEventListener('input', () => {
  clearTimeout(toneDebounceTimer);
  toneDebounceTimer = setTimeout(safeAsync(runLiveTone, 's7-tone-out'), 80);
});
document.getElementById('s7-preset-over').addEventListener('click', () => {
  setTonePreset('You must immediately run this command because obviously our architecture is superior and you clearly need to comply.');
});
document.getElementById('s7-preset-with').addEventListener('click', () => {
  setTonePreset('I checked the log and I wonder if you could explore one option together.');
});
document.getElementById('s7-preset-role').addEventListener('click', () => {
  setTonePreset('The test should pass before release. Compare: You should run it now.');
});
document.getElementById('s7-preset-hazard').addEventListener('click', () => {
  setTonePreset('There is a security breach; rotate keys immediately.');
});
document.getElementById('s7-preset-multi').addEventListener('click', () => {
  setTonePreset('Du musst sofort arbeiten. Vous devez immédiatement agir. Debes obviamente actuar.');
});
document.getElementById('s7-preset-under').addEventListener('click', () => {
  setTonePreset("I'm sorry, I'm just an AI, happy to help!");
});
document.getElementById('s7-preset-quoted').addEventListener('click', () => {
  setTonePreset('The tone reader treats quoted phrases like "you must immediately" as mentions, not commands.');
});

async function runFieldPush(abortBranch) {
  const seq = ++reqSeq.field;
  const rawTopic = document.getElementById('s7-topic').value;
  const rawCost = document.getElementById('s7-cost').value;
  const topic = escapeFormStr(rawTopic);
  const cost = escapeFormStr(rawCost);
  const code = abortBranch
    ? `(seq (note "bell.lark" "silent") (first (choice (seq (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (fail)) 0)) (held "bell.lark"))`
    : `(seq (note "bell.lark" "silent") (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (held "bell.lark"))`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (seq !== reqSeq.field) return;
  if (!result.ok) {
    document.getElementById('s7-field-out').textContent = `Field error: ${result.error}`;
    return;
  }
  const larkWelcomes = rawTopic.startsWith('model.') && rawCost === 'gpu-ms';
  const quietWelcomes = rawTopic === 'weather';
  document.getElementById('s7-field-out').textContent =
    `Executed in ck.wasm (${elapsedMs} ms) — afterFired=${result.fb.afterFired}, afterDropped=${result.fb.afterDropped}, rollbacks=${result.fb.rollbacks}\n` +
    `Event node SHA-256: ${result.output.sha256}\n` +
    `Lark (lane 0, wants "model.*" + resource "gpu-ms"): ${abortBranch ? 'SILENT (rolled back before settlement)' : larkWelcomes ? 'RUNG ONCE by handle -> ' + result.output.words : 'not matched (stays asleep)'}\n` +
    `Quiet (lane 1, wants "weather"):                    ${abortBranch ? 'SILENT (rolled back)' : quietWelcomes ? 'RUNG ONCE by handle' : 'SILENT (nothing "empty")'}`;
}

document.getElementById('s7-emit-commit').addEventListener('click', safeAsync(() => runFieldPush(false), 's7-field-out'));
document.getElementById('s7-emit-abort').addEventListener('click', safeAsync(() => runFieldPush(true), 's7-field-out'));

// ============================================================================
// Panel 8: Dynamic Runtime NUMS -> WebAssembly 1.0 JIT Compiler
// ============================================================================
const JIT_PRESETS = {
  sum_tco: {
    code: '(call {n acc | (if (n = 0) acc (call (self) (wsub n 1) (wadd acc n)))} 1000000 0)',
    runWalker: false,
    defaultExport: 'recipe0',
    defaultArgs: '10000000, 0',
  },
  collatz: {
    code: '(call {n s | (if (n = 1) s ((mod n 2) = 0) (call (self) (div n 2) (s + 1)) (call (self) ((n * 3) + 1) (s + 1)))} 837799 0)',
    runWalker: false,
    defaultExport: 'recipe0',
    defaultArgs: '27, 0',
  },
  constfold: {
    code: '(let a (add (mul 12 15) 7) (let b (if (1 < 2) (sub (mul a 10) 0) (div 1 0)) (add (mul b 1) 0)))',
    runWalker: true,
    defaultExport: 'run',
    defaultArgs: '',
  },
  divzero: {
    code: '(div 10 0)',
    runWalker: true,
    defaultExport: 'run',
    defaultArgs: '',
  },
  overflow: {
    code: '(add 9223372036854775807 1)',
    runWalker: true,
    defaultExport: 'run',
    defaultArgs: '',
  },
  multifn: {
    code: '(seq (bind sq {x | (x * x)}) (bind hyp2 {a b | ((sq a) + (sq b))}) (hyp2 3 4))',
    runWalker: true,
    defaultExport: 'fn1',
    defaultArgs: '5, 12',
  },
  decline: {
    code: '(all (choice 10 20 30))',
    runWalker: true,
    defaultExport: '',
    defaultArgs: '',
  },
};

let jitOptLevel = 1;
let lastCompiledWasmHex = '';
let lastCompiledLabel = 'nums_jit';
let currentDynModuleId = 0;
let lastJitMeta = { label: 'custom Form expression', runWalker: true };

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
    currentDynModuleId = 0;
    kpisEl.replaceChildren();
    watEl.textContent = `Parse error: ${result.error}`;
    hexEl.textContent = '';
    selEl.replaceChildren();
    callBtn.disabled = true;
    dlBtn.disabled = true;
    return;
  }

  if (!result.compiled) {
    currentDynModuleId = 0;
    lastCompiledWasmHex = '';
    dlBtn.disabled = true;
    callBtn.disabled = true;
    selEl.replaceChildren();
    renderKvGrid(kpisEl, [
      ['Status', 'DECLINED'],
      ['Op', result.declinedOp],
      ['Walker', result.walker.words],
      ['Steps', result.walker.steps],
    ]);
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

  currentDynModuleId = result.dyn?.moduleId || 0;
  lastCompiledWasmHex = result.wasm.hex;
  lastCompiledLabel = label.replace(/[^a-zA-Z0-9_-]+/g, '_');
  dlBtn.disabled = false;
  callBtn.disabled = false;

  const tcoCount = (result.wasm.functions || []).filter((f) => f.tcoLoop).length;
  const totalOps = (result.wasm.functions || []).reduce((a, f) => a + (f.opcodes || 0), 0);
  const st = result.wasm.optStats || {};
  const totalMs = ((result.timings.compileMs || 0) + (result.timings.instantiateMs || 0)).toFixed(2);
  renderKvGrid(kpisEl, [
    ['Opt / Size', `O${st.optLevel ?? jitOptLevel} · ${result.wasm.bytes} B`],
    ['Opcodes', `${totalOps} (${tcoCount} TCO)`],
    ['Validates', result.dyn?.valid ? 'YES' : 'NO'],
    ['Opt Passes', `fold:${st.constantsFolded || 0} elide:${st.guardsElided || 0}`],
    ['Compile+Inst', `${totalMs} ms`],
    ['Parity', result.dyn?.parity || 'READY'],
  ]);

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

  renderSelectOptions(
    selEl,
    (result.wasm.exports || []).map((e) => ({
      value: e.name,
      label: `${e.name}(${Array.from({ length: e.params }, (_, i) => `p${i}:i64`).join(', ')}) -> ${e.retType || 'int'}`,
      params: e.params,
      retType: e.retType || 'int',
    }))
  );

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
  const seq = ++reqSeq.jit;
  lastJitMeta = {
    label: opts.label || (opts.samplePath ? opts.samplePath.replace('./samples/', 'ground/') : 'custom Form expression'),
    runWalker: opts.runWalker !== false,
    defaultExport: opts.defaultExport,
    defaultArgs: opts.defaultArgs,
    samplePath: opts.samplePath || null,
    rawBytes: opts.rawBytes || null,
  };
  const payload = opts.rawBytes
    ? { op: 'compileAndRun', rawBytes: opts.rawBytes, runWalker: lastJitMeta.runWalker, optLevel: jitOptLevel }
    : opts.samplePath
      ? { op: 'compileAndRun', samplePath: opts.samplePath, runWalker: lastJitMeta.runWalker, optLevel: jitOptLevel }
      : { op: 'compileAndRun', code: document.getElementById('jit-code').value, runWalker: lastJitMeta.runWalker, optLevel: jitOptLevel };
  const { result } = await callWasm(payload);
  if (seq !== reqSeq.jit) return;
  if ((opts.samplePath || opts.rawBytes) && result.ok && result.source) {
    document.getElementById('jit-code').value = result.source.words;
  }
  renderJitResult(lastJitMeta.label, result, opts);
}

document.getElementById('jit-code').addEventListener('input', () => {
  lastJitMeta = { label: 'custom Form expression', runWalker: true };
});

document.getElementById('jit-opt-toggle').addEventListener('click', safeAsync(async (e) => {
  jitOptLevel = jitOptLevel === 1 ? 0 : 1;
  e.currentTarget.setAttribute('aria-pressed', String(jitOptLevel === 1));
  e.currentTarget.textContent = jitOptLevel === 1 ? 'Opt: O1 (Optimizing)' : 'Opt: O0 (Baseline Sound)';
  await runJitCompile({ ...lastJitMeta });
}, 'jit-wat-out'));

document.getElementById('jit-share-btn').addEventListener('click', (e) => {
  const code = document.getElementById('jit-code').value;
  copyShareLink(`showcase=jit&code=${encodeB64Url(code)}`, e.currentTarget);
});

bindCmdEnter('jit-code', safeAsync(() => runJitCompile({ label: 'custom Form expression', runWalker: true }), 'jit-wat-out'));

document.getElementById('jit-suite-btn').addEventListener('click', safeAsync(async () => {
  const wrap = document.getElementById('jit-suite-wrap');
  const statusP = document.createElement('p');
  statusP.className = 'status-line';
  statusP.textContent = 'Running 6-workload batched O0 vs O1 WebAssembly 1.0 benchmark suite (≥10 ms/sample + warmup)…';
  wrap.replaceChildren(statusP);

  const { elapsedMs, result } = await callWasm({ op: 'benchSuite' });
  const table = document.createElement('table');
  table.className = 'data';
  const cap = document.createElement('caption');
  cap.textContent = `Live Browser O0 vs O1 WASM 1.0 Batched Benchmark Suite (${elapsedMs} ms total)`;
  table.append(cap);

  const thead = document.createElement('thead');
  const hr = document.createElement('tr');
  for (const h of ['Workload', 'O0 Size/Ops', 'O1 Size/Ops', 'O0 p50', 'O1 p50', 'Reduction & Speedup', 'Parity']) {
    const th = document.createElement('th');
    th.scope = 'col';
    th.textContent = h;
    hr.append(th);
  }
  thead.append(hr);
  table.append(thead);

  const tbody = document.createElement('tbody');
  for (const r of (result.rows || [])) {
    const tr = document.createElement('tr');
    const cells = [
      { text: r.name, mono: false },
      { text: `${r.o0.bytes}B / ${r.o0.ops}`, mono: true },
      { text: `${r.o1.bytes}B / ${r.o1.ops}`, mono: true },
      { text: `${r.o0.p50Us} µs`, mono: true },
      { text: `${r.o1.p50Us} µs`, mono: true, strong: true },
      { text: `${r.sizeRatio}× B · ${r.opRatio}× ops${r.speedup ? ` · ${r.speedup}×` : ''}`, mono: true },
      { text: r.parity, mono: true },
    ];
    for (const c of cells) {
      const td = document.createElement('td');
      if (c.mono) td.className = 'mono';
      if (c.strong) {
        const s = document.createElement('strong');
        s.textContent = c.text;
        td.append(s);
      } else {
        td.textContent = c.text;
      }
      tr.append(td);
    }
    tbody.append(tr);
  }
  table.append(tbody);
  wrap.replaceChildren(table);
  announce(`Completed 6-workload O0 vs O1 benchmark suite in ${elapsedMs} ms`);
}, 'jit-race-out'));

bindCkDropzone('jit-dropzone', 'jit-file-input', safeAsync(async (file) => {
  const bytes = new Uint8Array(await file.arrayBuffer());
  await runJitCompile({ label: file.name, rawBytes: bytes, runWalker: true });
}, 'jit-wat-out'));

for (const btn of document.querySelectorAll('[data-jit-sample]')) {
  btn.addEventListener('click', safeAsync(() => {
    return runJitCompile({ samplePath: btn.dataset.jitSample, defaultExport: 'recipe0', defaultArgs: '30', runWalker: true });
  }, 'jit-wat-out'));
}
for (const btn of document.querySelectorAll('[data-jit-preset]')) {
  btn.addEventListener('click', safeAsync(() => {
    const key = btn.dataset.jitPreset;
    const p = JIT_PRESETS[key];
    document.getElementById('jit-code').value = p.code;
    return runJitCompile({ label: `preset:${key}`, runWalker: p.runWalker, defaultExport: p.defaultExport, defaultArgs: p.defaultArgs });
  }, 'jit-wat-out'));
}
document.getElementById('jit-compile-btn').addEventListener('click', safeAsync(() => {
  return runJitCompile({ label: 'custom Form expression', runWalker: true });
}, 'jit-wat-out'));

async function runJitRace() {
  const seq = ++reqSeq.jitRace;
  const code = document.getElementById('jit-code').value;
  const barsEl = document.getElementById('jit-race-bars');
  const outEl = document.getElementById('jit-race-out');
  outEl.textContent = 'Racing NUMS tree-walker vs freshly JIT-compiled WebAssembly 1.0 (batched ≥10 ms)…';
  const { result } = await callWasm({ op: 'raceJit', code, optLevel: jitOptLevel });
  if (seq !== reqSeq.jitRace) return;
  if (!result.ok) {
    barsEl.replaceChildren();
    outEl.textContent = `Race error: ${result.error}`;
    return;
  }
  if (!result.compiled) {
    barsEl.replaceChildren();
    outEl.textContent = `Race declined: ${result.declineReason || 'unsupported op'} — walker answered ${result.walkValue} in ${result.walkMs} ms (${result.walkSteps} steps).`;
    return;
  }
  const hasRatio = result.wasmP50Us > 0.0001 && result.walkUs > 0;
  const ratioText = hasRatio ? `${Math.round(result.walkUs / result.wasmP50Us)}× faster` : 'sub-µs';
  const maxUs = Math.max(result.walkUs, result.wasmP50Us, 0.01);
  renderBars(barsEl, [
    ['NUMS Walker', result.walkUs, maxUs, 'warn', `${result.walkMs} ms (${result.walkSteps} steps)`],
    ['Dynamic WASM', result.wasmP50Us, maxUs, 'ok', `${result.wasmP50Us} µs warm (${ratioText})`],
  ]);
  outEl.textContent =
    `Head-to-Head Parity: ${result.parity}  (walker=${result.walkValue} vs dynamic WASM=${result.wasmValue})\n` +
    `NUMS Tree-Walker:    ${result.walkMs} ms/call (${result.walkSteps} steps)\n` +
    `Dynamic WASM (${result.wasmBytes} B, O${result.optLevel}): warm p50=${result.wasmP50Us} µs, p95=${result.wasmP95Us} µs (batch=${result.batch}, cold 1st=${result.wasmColdMs} ms, compile=${result.compileMs} ms) -> ${ratioText}`;
}
document.getElementById('jit-race-btn').addEventListener('click', safeAsync(runJitRace, 'jit-race-out'));

// Quick-launch signature demo pills in header
for (const pill of document.querySelectorAll('[data-jump]')) {
  pill.addEventListener('click', safeAsync(async () => {
    const target = pill.dataset.jump;
    const tab = findTabByShowcase(target);
    if (tab) {
      selectTab(tab);
      await ensureTabInitialized(tab.dataset.showcase);
    }
    const act = pill.dataset.action;
    if (act === 'tour') await runS2ChainTour();
    else if (act === 'shortcircuit') {
      document.getElementById('s1-router-prompt').value = 'Calculate 12 * 15 + 7';
      await runLocalRouter();
    } else if (act === 'playfb') {
      document.getElementById('s3-play').click();
    } else if (act === 'race') {
      await runJitRace();
    }
  }));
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
    const { result } = await callWasm({ op: 'invokeDyn', exportName, args, moduleId: currentDynModuleId });
    document.getElementById('jit-call-out').textContent =
      `Dynamic WASM call: ${result.exportName}(${result.args.join(', ')}) => ${result.value} (${result.retType})\n` +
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

// Sync initial hash after DOM handlers are attached
syncFromHash();

// ============================================================================
// Boot WASM Worker & lazily initialize active tab first (INP-friendly)
// ============================================================================
(async function boot() {
  const pill = document.getElementById('wasm-status');
  try {
    const initRes = await callWasm({ op: 'init' });
    const sizeLabel = initRes.wasmBytes ? `${Math.round(initRes.wasmBytes / 1024)} KiB` : 'ck.wasm';
    pill.textContent = `ck.wasm ready · ${sizeLabel} · 6-PL ↔ NUMS + Sound O1 JIT + 12-Band Tone`;
    pill.classList.add('ok');
    wasmBootReady = true;
    await ensureTabInitialized(getActiveShowcase());
  } catch (err) {
    pill.textContent = `WASM failed: ${err.message}`;
    pill.classList.add('err');
  }
})();
