// coherence-seed Interactive WebAssembly Showcase Orchestrator
import {
  createWasmClient,
  createSequencer,
  encodeB64Url,
  decodeB64Url,
  downloadHexBlob,
  formatHexGroups,
} from './wasm-client.js';
import {
  announce,
  escapeFormStr,
  renderKvGrid,
  renderBars,
  renderSelectOptions,
  safeAsync,
  bindCmdEnter,
  bindCkDropzone,
  copyShareLink,
  createTabController,
} from './dom.js';
import {
  renderS3Sparkline,
  renderS4FlowSvg,
  renderS7Compass,
  renderWatDiff,
} from './viz.js';

let currentWorkerEpoch = '';

function invalidateWorkerState() {
  currentDynModuleId = 0;
  currentPlModuleId = 0;
  lastCompiledWasmHex = '';
  if (typeof cancelTour === 'function') cancelTour();
  const callBtn = document.getElementById('jit-call-btn');
  const dlBtn = document.getElementById('jit-download-btn');
  const s2ExecBtn = document.getElementById('s2-wasm-exec');
  const suiteBtn = document.getElementById('jit-suite-btn');
  if (callBtn) callBtn.disabled = true;
  if (dlBtn) dlBtn.disabled = true;
  if (s2ExecBtn) s2ExecBtn.disabled = true;
  if (suiteBtn) suiteBtn.disabled = false;
  const diffWrap = document.getElementById('jit-diff-wrap');
  const suiteWrap = document.getElementById('jit-suite-wrap');
  if (diffWrap && diffWrap.textContent.includes('Comparing O0 baseline')) diffWrap.replaceChildren();
  if (suiteWrap && suiteWrap.textContent.includes('Running 6-workload')) suiteWrap.replaceChildren();
}

const { call: callWasm, resetWorker } = createWasmClient(
  new URL('./worker.js', import.meta.url),
  (reason) => {
    invalidateWorkerState();
    const pill = document.getElementById('wasm-status');
    if (pill) {
      pill.textContent = `Worker restarted: ${reason}`;
      pill.classList.remove('ok');
      pill.classList.add('err');
    }
  }
);

const seq = createSequencer();
let wasmBootReady = false;
let pendingSharedState = null;
const initializedTabs = new Set();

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
        const tok = seq.next('s3');
        const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: './samples/recursion.ck' });
        if (!seq.isCurrent('s3', tok)) return;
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

const ALLOWED_PL_LANGS = new Set(['python', 'csharp', 'java', 'typescript', 'rust', 'go']);
const MAX_PERMALINK_CODE_CHARS = 16_384;

function parseCsvArgs(raw, expectedCount) {
  const trimmed = String(raw ?? '').trim();
  if (expectedCount === 0) {
    if (trimmed !== '') {
      return { ok: false, error: `Expected 0 arguments, got "${trimmed}".` };
    }
    return { ok: true, args: [] };
  }
  if (trimmed === '') {
    return { ok: false, error: `Expected ${expectedCount} argument(s), got 0.` };
  }
  const parts = trimmed.split(',').map((s) => s.trim());
  if (parts.some((p) => p === '')) {
    return { ok: false, error: 'Empty argument between commas — provide a signed integer for every slot.' };
  }
  if (parts.length !== expectedCount) {
    return { ok: false, error: `Expected ${expectedCount} argument(s), got ${parts.length}.` };
  }
  return { ok: true, args: parts };
}

function stopS3Playback() {
  if (s3Timer) {
    clearInterval(s3Timer);
    s3Timer = null;
  }
  const btn = document.getElementById('s3-play');
  if (btn) btn.textContent = '▶ Play Recording';
}

const tabCtrl = createTabController('showcase-tablist', (sc) => {
  if (sc !== '3') stopS3Playback();
  ensureTabInitialized(sc);
});

function syncFromHash() {
  const raw = location.hash.replace(/^#/, '');
  const params = new URLSearchParams(raw);
  const sc = params.get('showcase');
  const codeB64 = params.get('code');
  let ranShared = false;
  if (codeB64) {
    const decoded = decodeB64Url(codeB64);
    if (decoded !== null && decoded.length <= MAX_PERMALINK_CODE_CHARS) {
      const rawLang = params.get('lang');
      const safeLang = ALLOWED_PL_LANGS.has(rawLang) ? rawLang : null;
      pendingSharedState = { showcase: sc, lang: safeLang, code: decoded };
      if (sc === '2') {
        document.getElementById('s2-pl-src').value = decoded;
        if (safeLang) setS2SrcButtons(safeLang);
        if (wasmBootReady) {
          initializedTabs.add('2');
          safeAsync(runS2Pl, 's2-pl-rt')();
          ranShared = true;
        }
      } else if (sc === 'jit') {
        document.getElementById('jit-code').value = decoded;
        if (wasmBootReady) {
          initializedTabs.add('jit');
          safeAsync(() => runJitCompile({ label: 'shared permalink', runWalker: true }), 'jit-wat-out')();
          ranShared = true;
        }
      }
    }
  }
  if (sc) {
    const target = tabCtrl.findTabByShowcase(sc);
    if (target) {
      if (ranShared) initializedTabs.add(sc);
      tabCtrl.selectTab(target, false);
    }
  }
}
window.addEventListener('hashchange', syncFromHash);

// ============================================================================
// Showcase 1: Executable Tokens, Sanskrit Word Recipes, A/B Swap & Form Router
// ============================================================================
async function runTokenDispatch() {
  const tok = seq.next('s1Token');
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
  if (!seq.isCurrent('s1Token', tok)) return;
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
  const tok = seq.next('s1Sanskrit');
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
  if (!seq.isCurrent('s1Sanskrit', tok)) return;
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
  const tok = seq.next('s1Ab');
  const outEl = document.getElementById('s1-ab-out');
  const samples = [5, 10, 15, 20, 25, 30, 35, 40];
  const lines = [];
  const mismatches = [];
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
    if (!seq.isCurrent('s1Ab', tok)) return;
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

function infixMathToForm(expr) {
  if (!/^[\d\s()+\-*/]+$/.test(expr || '')) return null;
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
  const tok = seq.next('s1Router');
  const prompt = (document.getElementById('s1-router-prompt').value || '').trim();
  const barsEl = document.getElementById('s1-router-bars');
  const outEl = document.getElementById('s1-router-out');
  const m = prompt.match(/^(?:calculate|compute)\s+(.+?)\??$/i);
  if (m) {
    let formCode = null;
    try { formCode = infixMathToForm(m[1]); } catch { formCode = null; }
    if (formCode) {
      const { elapsedMs, result } = await callWasm({ op: 'evalWords', code: formCode });
      if (!seq.isCurrent('s1Router', tok)) return;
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
        `Form expression:  ${formCode}  (evaluated live in ck.wasm, ${result.fb.steps} steps)\n` +
        `Content SHA-256:  ${result.output.sha256}\n` +
        `Comparison bars show recorded Apple Silicon Metal exam runs (388× faster than qwen38-q8's 15,150 ms).`;
      return;
    }
  }
  // Execute the model-selection decision recipe directly inside ck.wasm (real Form recipe!)
  const isCode = /\b(rust|python|function|parse|code|sql|compile|algorithm)\b/i.test(prompt) ? 'yes' : 'no';
  const routerRecipe =
    `(call {isCode len | (if (len > 140) (tuple "summary" "ds41flash" "cold") ` +
    `isCode (tuple "code" "qwen38-q8" "cold") ` +
    `(tuple "knowledge" "qwen38-q8" "cold"))} ${isCode} ${prompt.length})`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code: routerRecipe });
  if (!seq.isCurrent('s1Router', tok)) return;
  if (!result.ok) {
    outEl.textContent = `Router recipe error: ${result.error}`;
    return;
  }
  const chosen = result.output.words.includes('"ds41flash"') ? 'ds41flash' : 'qwen38-q8';
  renderBars(barsEl, [
    ['qwen38-q8', 80, 100, chosen === 'qwen38-q8' ? 'ok' : '', 'chat·learn·lens'],
    ['qwen38-q4', 75, 100, '', 'chat·learn·lens'],
    ['ds41flash', 85, 100, chosen === 'ds41flash' ? 'ok' : '', 'long·messages'],
    ['llama-q4', 40, 100, 'warn', 'chat·learn'],
  ]);
  outEl.textContent =
    `Form Router Recipe (${elapsedMs} ms, ${result.fb.steps} steps in ck.wasm):\n` +
    `Decision node:    ${result.output.words}\n` +
    `Content SHA-256:  ${result.output.sha256}\n` +
    `Run locally via:  printf '{"prompt":${JSON.stringify(prompt)},"max_tokens":96}\\n' | make -s local-route`;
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
  const tok = seq.next('s2');
  const src = document.getElementById('s2-pl-src').value;
  const { elapsedMs, result } = await callWasm({ op: 'plToNums', lang: currentS2SrcLang, code: src });
  if (!seq.isCurrent('s2', tok)) return;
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
    if (result.wasm.workerEpoch) currentWorkerEpoch = result.wasm.workerEpoch;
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
      first.params.length === 2 ? '48, 18' :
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
  const hops = [];
  let allOk = true;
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
    if (!ok) allOk = false;
    hops.push(`${lang.toUpperCase()}${ok ? '✓' : '✗'}`);
    const verdict = allOk
      ? `Unbroken NUMS SHA-256: ${baselineSha.slice(0, 20)}…`
      : `MISMATCH at ${lang.toUpperCase()} (baseline ${baselineSha.slice(0, 12)}…)`;
    logEl.textContent = `6-Hop Chain: ${hops.join(' → ')} | ${verdict}`;
    await new Promise((r) => setTimeout(r, 140));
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

document.getElementById('s2-pl-run').addEventListener('click', safeAsync(() => { cancelTour(); return runS2Pl(); }, 's2-pl-rt'));
bindCmdEnter('s2-pl-src', safeAsync(() => { cancelTour(); return runS2Pl(); }, 's2-pl-rt'));
document.getElementById('s2-pl-download-ck').addEventListener('click', () => {
  const hex = lastS2PlResult?.nums?.cknodesHex;
  const fname = `${(lastS2PlResult?.packageName || 'package').replace(/[^a-zA-Z0-9_-]+/g, '_')}.ck`;
  downloadHexBlob(hex, fname, 'application/octet-stream');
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
  setS2TargetButtons(plLangs[(plLangs.indexOf(nextSrc) + 1) % plLangs.length]);
  await runS2Pl();
}, 's2-pl-rt'));

document.getElementById('s2-wasm-export').addEventListener('change', () => {
  const sel = document.getElementById('s2-wasm-export');
  const pCount = Number(sel.selectedOptions[0]?.dataset.params || 0);
  document.getElementById('s2-wasm-args').value =
    pCount === 4 ? '100, 250, 3, 20' :
    pCount === 2 ? '48, 18' :
    Array.from({ length: pCount }, (_, i) => String((i + 1) * 10)).join(', ');
});

document.getElementById('s2-wasm-exec').addEventListener('click', async () => {
  const sel = document.getElementById('s2-wasm-export');
  const exportName = sel.value;
  const label = sel.selectedOptions[0]?.textContent || exportName;
  const pCount = Number(sel.selectedOptions[0]?.dataset.params || 0);
  const parsed = parseCsvArgs(document.getElementById('s2-wasm-args').value, pCount);
  if (!parsed.ok) {
    document.getElementById('s2-wasm-out').textContent = parsed.error;
    return;
  }
  const args = parsed.args;
  try {
    const { result } = await callWasm({
      op: 'invokePlWasm',
      exportName,
      args,
      moduleId: currentPlModuleId,
      workerEpoch: currentWorkerEpoch,
    });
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
  renderS3Sparkline(document.getElementById('s3-sparkline'), s3Frames, i);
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
  stopS3Playback();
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
  document.getElementById('s3-slider').max = String(Math.max(0, s3Frames.length - 1));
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
    const tok = seq.next('s3');
    const path = btn.dataset.s3Sample;
    const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
    if (!seq.isCurrent('s3', tok)) return;
    loadS3Result(path.replace('./samples/', 'ground/'), elapsedMs, result);
  }, 's3-result'));
}
document.getElementById('s3-run-custom').addEventListener('click', safeAsync(async () => {
  const tok = seq.next('s3');
  const code = document.getElementById('s3-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (!seq.isCurrent('s3', tok)) return;
  loadS3Result('custom Form expression', elapsedMs, result);
}, 's3-result'));
bindCmdEnter('s3-code', () => document.getElementById('s3-run-custom').click());
document.getElementById('s3-slider').addEventListener('input', (e) => renderS3Frame(Number(e.target.value)));
document.getElementById('s3-prev').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) - 1));
document.getElementById('s3-next').addEventListener('click', () => renderS3Frame(Number(document.getElementById('s3-slider').value) + 1));
document.getElementById('s3-play').addEventListener('click', () => {
  if (s3Timer) { stopS3Playback(); return; }
  if (!s3Frames.length) return;
  let i = 0;
  renderS3Frame(0);
  document.getElementById('s3-play').textContent = '⏸ Pause Recording';
  s3Timer = setInterval(() => {
    i++;
    if (i >= s3Frames.length) { stopS3Playback(); return; }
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

async function runS4() {
  const tok = seq.next('s4');
  const code = document.getElementById('s4-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (!seq.isCurrent('s4', tok)) return;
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
  renderS4FlowSvg(document.getElementById('s4-tree-svg'), result);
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
// Showcase 5: Sovereign Consent & Owner Key Recovery (Real RFC 8032 Ed25519 + Form in ck.wasm!)
// ============================================================================
const S5_DEFAULT_EXCERPT = 'I am ready to share one quiet insight.';
const circleState = {
  alice: null,
  bob: null,
  shared: false,
  shareSig: '',
  signedExcerptSha: '',
  listening: false,
  listenSig: '',
  paused: false,
  pauseSig: '',
  pauseMsg: '',
  log: [],
};
let circleQueue = Promise.resolve();

function updateCircle(action) {
  const p = circleQueue.then(() => runCircleAction(action));
  circleQueue = p.catch(() => {});
  return p;
}

async function ensureCircleKeys() {
  if (circleState.alice && circleState.bob) return;
  const [aRes, bRes] = await Promise.all([
    callWasm({ op: 'ed25519Keygen', seedText: 'coherence-seed:circle:alice:v1' }),
    callWasm({ op: 'ed25519Keygen', seedText: 'coherence-seed:circle:bob:v1' }),
  ]);
  if (!aRes.result?.ok || !bRes.result?.ok) throw new Error('Ed25519 keygen failed');
  circleState.alice = aRes.result;
  circleState.bob = bRes.result;
}

async function runCircleAction(action) {
  await ensureCircleKeys();
  const priv = document.getElementById('s5-private').value;
  if (action === 'reset') {
    document.getElementById('s5-excerpt').value = S5_DEFAULT_EXCERPT;
  } else if (action === 'tamper') {
    const exEl = document.getElementById('s5-excerpt');
    if (!exEl.value.includes('[tampered]')) exEl.value = `${exEl.value} [tampered]`;
    circleState.log.push('⚠ Tampered excerpt in transit without Alice re-signing (Ed25519 verification will reject!).');
  }
  const rawEx = document.getElementById('s5-excerpt').value;
  const ex = escapeFormStr(rawEx);
  const { result: exNode } = await callWasm({ op: 'evalWords', code: `"${ex}"` });
  if (!exNode.ok) {
    document.getElementById('s5-circle-out').textContent = `WASM hash error: ${exNode.error}`;
    return;
  }
  const excerptSha = exNode.output.sha256;
  const excerptId = excerptSha.slice(0, 20);
  if (action === 'reset') {
    circleState.shared = false;
    circleState.shareSig = '';
    circleState.signedExcerptSha = '';
    circleState.listening = false;
    circleState.listenSig = '';
    circleState.paused = false;
    circleState.pauseSig = '';
    circleState.pauseMsg = '';
    circleState.log = [
      `Circle established with live RFC 8032 Ed25519 keys in ck.wasm (Alice pk=${circleState.alice.publicKeyHex.slice(0, 16)}…, Bob pk=${circleState.bob.publicKeyHex.slice(0, 16)}…).`,
    ];
  } else if (action === 'grant') {
    const { result: sr } = await callWasm({
      op: 'ed25519Sign',
      seedHex: circleState.alice.seedHex,
      message: `share:${excerptSha}`,
    });
    if (!sr.ok) throw new Error(sr.error || 'Ed25519 sign failed');
    circleState.shared = true;
    circleState.shareSig = sr.signatureHex;
    circleState.signedExcerptSha = excerptSha;
    circleState.log.push(`Alice Ed25519-signed ACTION=share for ${excerptId}… | sig=${sr.signatureHex.slice(0, 24)}…`);
  } else if (action === 'listen') {
    const { result: sr } = await callWasm({
      op: 'ed25519Sign',
      seedHex: circleState.bob.seedHex,
      message: `listen:${excerptSha}`,
    });
    if (!sr.ok) throw new Error(sr.error || 'Ed25519 sign failed');
    circleState.listening = true;
    circleState.paused = false;
    circleState.pauseSig = '';
    circleState.pauseMsg = '';
    circleState.listenSig = sr.signatureHex;
    circleState.log.push(`Bob Ed25519-signed ACTION=listen for ${excerptId}… | sig=${sr.signatureHex.slice(0, 24)}…`);
  } else if (action === 'pause') {
    const pMsg = `pause:${circleState.alice.publicKeyHex}:${circleState.bob.publicKeyHex}`;
    const { result: sr } = await callWasm({
      op: 'ed25519Sign',
      seedHex: circleState.bob.seedHex,
      message: pMsg,
    });
    if (!sr.ok) throw new Error(sr.error || 'Ed25519 sign failed');
    circleState.paused = true;
    circleState.listening = false;
    circleState.pauseSig = sr.signatureHex;
    circleState.pauseMsg = pMsg;
    circleState.log.push(`Bob Ed25519-signed ACTION=pause | sig=${sr.signatureHex.slice(0, 24)}…`);
  } else if (action === 'read') {
    let shareSigOk = false;
    if (circleState.shared && circleState.shareSig) {
      const { result: vr } = await callWasm({
        op: 'ed25519Verify',
        publicKeyHex: circleState.alice.publicKeyHex,
        signatureHex: circleState.shareSig,
        message: `share:${excerptSha}`,
      });
      shareSigOk = Boolean(vr.ok && vr.valid);
    }
    let listenSigOk = false;
    if (circleState.listening && circleState.listenSig) {
      const { result: vr } = await callWasm({
        op: 'ed25519Verify',
        publicKeyHex: circleState.bob.publicKeyHex,
        signatureHex: circleState.listenSig,
        message: `listen:${excerptSha}`,
      });
      listenSigOk = Boolean(vr.ok && vr.valid);
    }
    let pauseSigOk = false;
    if (circleState.paused && circleState.pauseSig) {
      const { result: vr } = await callWasm({
        op: 'ed25519Verify',
        publicKeyHex: circleState.bob.publicKeyHex,
        signatureHex: circleState.pauseSig,
        message: circleState.pauseMsg,
      });
      pauseSigOk = Boolean(vr.ok && vr.valid);
    }
    const brokerRecipe =
      `(call {shared shareOk listening paused excerpt | ` +
      `(if (not shared) (fault "share.ungranted") ` +
      `paused (fault "inbox.paused") ` +
      `(not shareOk) (fault "signature.invalid") ` +
      `(not listening) (fault "inbox.paused") ` +
      `(tuple "delivered" "Alice" excerpt))} ` +
      `${circleState.shared ? 'yes' : 'no'} ${shareSigOk ? 'yes' : 'no'} ` +
      `${(circleState.listening && listenSigOk) ? 'yes' : 'no'} ${pauseSigOk ? 'yes' : 'no'} "${ex}")`;
    const { elapsedMs, result: r } = await callWasm({ op: 'evalWords', code: brokerRecipe });
    if (!r.ok) {
      circleState.log.push(`Broker recipe error: ${r.error}`);
    } else if (r.kind === 'fault') {
      circleState.log.push(
        `ck.wasm Ed25519(share=${shareSigOk}, listen=${listenSigOk}, pause=${pauseSigOk}) + broker-read -> REFUSED: fault ${r.output.words} (${r.fb.steps} steps, ${elapsedMs} ms)`
      );
    } else {
      circleState.log.push(
        `ck.wasm Ed25519(share=true, listen=true) + broker-read -> DELIVERED: ${r.output.words} (SHA-256 ${r.output.sha256.slice(0, 16)}…, ${r.fb.steps} steps)`
      );
    }
  }
  const grantLabel = !circleState.shared
    ? 'none'
    : circleState.signedExcerptSha === excerptSha
      ? 'SIGNED'
      : 'SIGNED (excerpt modified — signature mismatch!)';
  document.getElementById('s5-circle-out').textContent =
    `Alice Ed25519 pk:     ${circleState.alice.publicKeyHex.slice(0, 32)}…\n` +
    `Bob Ed25519 pk:       ${circleState.bob.publicKeyHex.slice(0, 32)}…\n` +
    `Owner grant: ${grantLabel} | Listener: ${circleState.paused ? 'PAUSED' : circleState.listening ? 'LISTENING' : 'silent (0 records)'}\n` +
    `Private line custody: Alice local journal only ("${priv.slice(0, 32)}${priv.length > 32 ? '…' : ''}")\n` +
    `Excerpt content ID:   ${excerptSha}\n\n` +
    circleState.log.join('\n');
}

document.getElementById('s5-grant').addEventListener('click', safeAsync(() => updateCircle('grant'), 's5-circle-out'));
document.getElementById('s5-listen').addEventListener('click', safeAsync(() => updateCircle('listen'), 's5-circle-out'));
document.getElementById('s5-read').addEventListener('click', safeAsync(() => updateCircle('read'), 's5-circle-out'));
document.getElementById('s5-pause').addEventListener('click', safeAsync(() => updateCircle('pause'), 's5-circle-out'));
document.getElementById('s5-tamper').addEventListener('click', safeAsync(() => updateCircle('tamper'), 's5-circle-out'));
document.getElementById('s5-reset').addEventListener('click', safeAsync(() => updateCircle('reset'), 's5-circle-out'));

const recState = {
  owner: null,
  delegate: null,
  replacement: null,
  enrolled: false,
  cancelled: false,
  rotated: false,
  charterId: '',
  charterSig: '',
  cancelSig: '',
  successorId: '',
  log: [],
};
let recQueue = Promise.resolve();

function updateRecovery(action) {
  const p = recQueue.then(() => runRecoveryAction(action));
  recQueue = p.catch(() => {});
  return p;
}

async function ensureRecoveryKeys() {
  if (recState.owner && recState.delegate && recState.replacement) return;
  const [oRes, dRes, rRes] = await Promise.all([
    callWasm({ op: 'ed25519Keygen', seedText: 'coherence-seed:recovery:owner-v0' }),
    callWasm({ op: 'ed25519Keygen', seedText: 'coherence-seed:recovery:delegate-1' }),
    callWasm({ op: 'ed25519Keygen', seedText: 'coherence-seed:recovery:owner-v1' }),
  ]);
  if (!oRes.result?.ok || !dRes.result?.ok || !rRes.result?.ok) throw new Error('Ed25519 keygen failed');
  recState.owner = oRes.result;
  recState.delegate = dRes.result;
  recState.replacement = rRes.result;
}

async function runRecoveryAction(action) {
  await ensureRecoveryKeys();
  if (action === 'reset') {
    recState.enrolled = false;
    recState.cancelled = false;
    recState.rotated = false;
    recState.charterId = '';
    recState.charterSig = '';
    recState.cancelSig = '';
    recState.successorId = '';
    recState.log = [
      `Episode 0 pristine (Owner pk=${recState.owner.publicKeyHex.slice(0, 14)}…, Delegate pk=${recState.delegate.publicKeyHex.slice(0, 14)}…).`,
    ];
  } else if (action === 'enroll') {
    const charterMsg = `rekey.charter:${recState.owner.publicKeyHex}:${recState.delegate.publicKeyHex}`;
    const [{ result: nodeRes }, { result: sigRes }] = await Promise.all([
      callWasm({ op: 'evalWords', code: `(tuple "rekey.charter" "${recState.owner.publicKeyHex}" "${recState.delegate.publicKeyHex}")` }),
      callWasm({ op: 'ed25519Sign', seedHex: recState.owner.seedHex, message: charterMsg }),
    ]);
    if (!nodeRes.ok || !sigRes.ok) {
      document.getElementById('s5-rec-out').textContent = `WASM error: ${nodeRes.error || sigRes.error}`;
      return;
    }
    recState.enrolled = true;
    recState.cancelled = false;
    recState.cancelSig = '';
    recState.charterId = nodeRes.output.sha256;
    recState.charterSig = sigRes.signatureHex;
    recState.log.push(`recovery/enroll -> Owner Ed25519-signed charter ${recState.charterId.slice(0, 16)}… | sig=${sigRes.signatureHex.slice(0, 20)}…`);
  } else if (action === 'cancel') {
    const cancelRecipe =
      `(call {enrolled rotated | (if (not enrolled) (fault "rekey.no-charter") ` +
      `rotated (fault "rekey.already-rotated") (tuple "rekey.cancel" "withdrawn"))} ` +
      `${recState.enrolled ? 'yes' : 'no'} ${recState.rotated ? 'yes' : 'no'})`;
    const { result } = await callWasm({ op: 'evalWords', code: cancelRecipe });
    if (!result.ok) {
      recState.log.push(`WASM error: ${result.error}`);
    } else if (result.kind === 'fault') {
      recState.log.push(`ck.wasm recovery/cancel -> REFUSED: fault ${result.output.words} (${result.fb.steps} steps)`);
    } else {
      const { result: cSig } = await callWasm({
        op: 'ed25519Sign',
        seedHex: recState.owner.seedHex,
        message: `rekey.cancel:${recState.charterId}`,
      });
      if (!cSig.ok) throw new Error(cSig.error || 'Ed25519 sign failed');
      recState.cancelled = true;
      recState.cancelSig = cSig.signatureHex;
      recState.log.push(`ck.wasm recovery/cancel -> Owner Ed25519-signed withdrawal (sig=${cSig.signatureHex.slice(0, 20)}…). Future transfers blocked.`);
    }
  } else if (action === 'apply') {
    let sigsValid = false;
    let cancelVerified = false;
    if (recState.enrolled && recState.charterSig) {
      const charterMsg = `rekey.charter:${recState.owner.publicKeyHex}:${recState.delegate.publicKeyHex}`;
      const transferMsg = `rekey.transfer:${recState.charterId}:${recState.replacement.publicKeyHex}`;
      const { result: dSig } = await callWasm({
        op: 'ed25519Sign',
        seedHex: recState.delegate.seedHex,
        message: transferMsg,
      });
      if (!dSig.ok) throw new Error(dSig.error || 'Ed25519 delegate sign failed');
      const [{ result: v1 }, { result: v2 }] = await Promise.all([
        callWasm({ op: 'ed25519Verify', publicKeyHex: recState.owner.publicKeyHex, signatureHex: recState.charterSig, message: charterMsg }),
        callWasm({ op: 'ed25519Verify', publicKeyHex: recState.delegate.publicKeyHex, signatureHex: dSig.signatureHex, message: transferMsg }),
      ]);
      sigsValid = Boolean(v1.ok && v1.valid && v2.ok && v2.valid);
    }
    if (recState.cancelled && recState.cancelSig) {
      const { result: vc } = await callWasm({
        op: 'ed25519Verify',
        publicKeyHex: recState.owner.publicKeyHex,
        signatureHex: recState.cancelSig,
        message: `rekey.cancel:${recState.charterId}`,
      });
      cancelVerified = Boolean(vc.ok && vc.valid);
    }
    const applyRecipe =
      `(call {enrolled sigsValid cancelled rotated | ` +
      `(if (not enrolled) (fault "rekey.no-charter") ` +
      `(not sigsValid) (fault "signature.invalid") ` +
      `cancelled (fault "rekey.cancelled") ` +
      `rotated (tuple "idempotent" "episode-1-fresh" "${recState.replacement.publicKeyHex}") ` +
      `(tuple "peer.roster" "episode-1-fresh" "${recState.replacement.publicKeyHex}" "Bob-listener"))} ` +
      `${recState.enrolled ? 'yes' : 'no'} ${sigsValid ? 'yes' : 'no'} ${cancelVerified ? 'yes' : 'no'} ${recState.rotated ? 'yes' : 'no'})`;
    const { elapsedMs, result } = await callWasm({ op: 'evalWords', code: applyRecipe });
    if (!result.ok) {
      recState.log.push(`WASM error: ${result.error}`);
    } else if (result.kind === 'fault') {
      recState.log.push(`ck.wasm recovery/apply -> REFUSED: fault ${result.output.words} (${result.fb.steps} steps, ${elapsedMs} ms)`);
    } else if (recState.rotated) {
      recState.log.push(`ck.wasm recovery/apply -> Idempotent: ${result.output.words}`);
    } else {
      recState.rotated = true;
      recState.successorId = result.output.sha256;
      recState.log.push(`ck.wasm Ed25519(charter=true, delegate=true) + recovery/apply -> ROTATED: ${result.output.words} (${result.fb.steps} steps, ${elapsedMs} ms)`);
      recState.log.push(`Successor Roster SHA-256: ${recState.successorId}`);
    }
  }
  const status = recState.rotated ? 'ROTATED (Episode 1 active, old key refused)' : recState.cancelled ? 'CANCELLED (transfer blocked)' : recState.enrolled ? 'CHARTER ENROLLED' : 'NO CHARTER';
  document.getElementById('s5-rec-out').textContent =
    `Recovery State:    ${status}\n` +
    `Replacement pk:    ${recState.replacement.publicKeyHex.slice(0, 32)}…\n` +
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
// Showcase 6: Ice, Water, Gas Inspector & Metal Queue Bars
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
  const tok = seq.next('s6');
  lastIceLoaded = { label: path.replace('./samples/', 'ground/'), samplePath: path, rawBytes: null };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
  if (!seq.isCurrent('s6', tok)) return;
  renderIceResult(lastIceLoaded.label, elapsedMs, result);
}

async function inspectIceFile(file) {
  if (file instanceof Error) {
    document.getElementById('s6-ice-out').textContent = `Upload rejected: ${file.message}`;
    return;
  }
  const tok = seq.next('s6');
  const bytes = new Uint8Array(await file.arrayBuffer());
  lastIceLoaded = { label: file.name, samplePath: null, rawBytes: bytes };
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', rawBytes: bytes });
  if (!seq.isCurrent('s6', tok)) return;
  renderIceResult(file.name, elapsedMs, result);
}

for (const btn of document.querySelectorAll('[data-s6-sample]')) {
  btn.addEventListener('click', safeAsync(() => inspectIceSample(btn.dataset.s6Sample), 's6-ice-out'));
}
bindCkDropzone('s6-dropzone', 's6-file-input', safeAsync(inspectIceFile, 's6-ice-out'));
document.getElementById('s6-send-jit').addEventListener('click', safeAsync(async () => {
  const jitTab = tabCtrl.findTabByShowcase('jit');
  if (jitTab) {
    initializedTabs.add('jit');
    tabCtrl.selectTab(jitTab);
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
// Showcase 7: Authentic 12-Band Multilingual Wave Tone Engine + Field Push
// ============================================================================
let toneDebounceTimer = null;

async function runLiveTone() {
  const tok = seq.next('tone');
  const text = document.getElementById('s7-tone-in').value;
  const { elapsedMs, result } = await callWasm({ op: 'toneRead', text });
  if (!seq.isCurrent('tone', tok)) return;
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
  renderS7Compass(document.getElementById('s7-compass-svg'), document.getElementById('s7-band-pills'), result);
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
  const tok = seq.next('field');
  const rawTopic = document.getElementById('s7-topic').value;
  const rawCost = document.getElementById('s7-cost').value;
  const topic = escapeFormStr(rawTopic);
  const cost = escapeFormStr(rawCost);
  const code = abortBranch
    ? `(seq (note "bell.lark" "silent") (first (choice (seq (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (fail)) 0)) (held "bell.lark"))`
    : `(seq (note "bell.lark" "silent") (after {e | (note "bell.lark" e)} (tuple "qwen" "${topic}" "${cost}")) (held "bell.lark"))`;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (!seq.isCurrent('field', tok)) return;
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
// Panel 8: Dynamic Runtime NUMS -> WebAssembly 1.0 JIT Compiler + O0/O1 Diff
// ============================================================================
const JIT_PRESETS = {
  sum_tco: {
    code: '(call {n acc | (if (n = 0) acc (call (self) (n - 1) (acc + n)))} 1000000 0)',
    runWalker: false,
    defaultExport: 'recipe0',
    defaultArgs: '1000000, 0',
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
  if (result.dyn?.workerEpoch) currentWorkerEpoch = result.dyn.workerEpoch;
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
    ['Opt Passes', `rng:${st.rangeGuardsElided || 0} inl:${st.inlinesPerformed || 0} peep:${st.peepholesApplied || 0}`],
    ['Compile+Inst', `${totalMs} ms`],
    ['Parity', result.dyn?.parity || 'READY'],
  ]);

  watEl.textContent = result.wasm.wat;

  const secSummary = (result.wasm.sections || []).map((s) => `${s.name}(id=${s.id}): ${s.bytes}B`).join(' | ');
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
    const pCount = Number(selEl.selectedOptions[0]?.dataset.params || 0);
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
  const tok = seq.next('jit');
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
  if (!seq.isCurrent('jit', tok)) return;
  if ((opts.samplePath || opts.rawBytes) && result.ok && result.source) {
    document.getElementById('jit-code').value = result.source.words;
  }
  renderJitResult(lastJitMeta.label, result, opts);
}

async function runJitDiff() {
  const tok = seq.next('jitDiff');
  const code = document.getElementById('jit-code').value;
  const wrap = document.getElementById('jit-diff-wrap');
  const p = document.createElement('p');
  p.className = 'status-line';
  p.textContent = 'Comparing O0 baseline vs O1 optimizing WebAssembly 1.0 WAT…';
  wrap.replaceChildren(p);
  const { result } = await callWasm({ op: 'diffO0O1', code });
  if (!seq.isCurrent('jitDiff', tok)) return;
  renderWatDiff(wrap, result);
  announce(`Compared O0 vs O1 WAT (${result.compiled ? `${result.opRatio}× opcode reduction` : 'declined'})`);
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
document.getElementById('jit-diff-btn').addEventListener('click', safeAsync(runJitDiff, 'jit-race-out'));
document.getElementById('jit-share-btn').addEventListener('click', (e) => {
  copyShareLink(`showcase=jit&code=${encodeB64Url(document.getElementById('jit-code').value)}`, e.currentTarget);
});
document.getElementById('jit-reset-worker').addEventListener('click', safeAsync(async () => {
  const pill = document.getElementById('wasm-status');
  invalidateWorkerState();
  resetWorker('manually restarted');
  const initRes = await callWasm({ op: 'init' });
  if (initRes.workerEpoch) currentWorkerEpoch = initRes.workerEpoch;
  const sizeLabel = initRes.wasmBytes ? `${Math.round(initRes.wasmBytes / 1024)} KiB` : 'ck.wasm';
  pill.textContent = `ck.wasm ready · ${sizeLabel} · 6-PL ↔ NUMS + Sound O1 JIT + Ed25519 + Tone`;
  pill.classList.remove('err');
  pill.classList.add('ok');
  document.getElementById('jit-race-out').textContent = 'Web Worker terminated and cleanly respawned — ready for next compilation.';
  announce('Web Worker terminated and respawned cleanly');
}, 'jit-race-out'));
bindCmdEnter('jit-code', safeAsync(() => runJitCompile({ label: 'custom Form expression', runWalker: true }), 'jit-wat-out'));

document.getElementById('jit-suite-btn').addEventListener('click', safeAsync(async (e) => {
  const btn = e.currentTarget;
  const tok = seq.next('jitSuite');
  const wrap = document.getElementById('jit-suite-wrap');
  const statusP = document.createElement('p');
  statusP.className = 'status-line';
  statusP.textContent = 'Running 6-workload batched O0 vs O1 WebAssembly 1.0 benchmark suite (≥10 ms/sample + warmup)…';
  wrap.replaceChildren(statusP);
  btn.disabled = true;
  try {
    const { elapsedMs, result } = await callWasm({ op: 'benchSuite' }, { timeoutMs: 45_000 });
    if (!seq.isCurrent('jitSuite', tok)) return;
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
      for (const c of [
        { text: r.name, mono: false },
        { text: `${r.o0.bytes}B / ${r.o0.ops}`, mono: true },
        { text: `${r.o1.bytes}B / ${r.o1.ops}`, mono: true },
        { text: `${r.o0.p50Us} µs`, mono: true },
        { text: `${r.o1.p50Us} µs`, mono: true, strong: true },
        { text: `${r.sizeRatio}× B · ${r.opRatio}× ops${r.speedup ? ` · ${r.speedup}×` : ''}`, mono: true },
        { text: r.parity, mono: true },
      ]) {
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
  } finally {
    btn.disabled = false;
  }
}, 'jit-race-out'));

bindCkDropzone('jit-dropzone', 'jit-file-input', safeAsync(async (file) => {
  if (file instanceof Error) {
    document.getElementById('jit-wat-out').textContent = `Upload rejected: ${file.message}`;
    return;
  }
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
  const tok = seq.next('jitRace');
  const code = document.getElementById('jit-code').value;
  const barsEl = document.getElementById('jit-race-bars');
  const outEl = document.getElementById('jit-race-out');
  outEl.textContent = 'Racing NUMS tree-walker vs freshly JIT-compiled WebAssembly 1.0 (batched ≥10 ms)…';
  const { result } = await callWasm({ op: 'raceJit', code, optLevel: jitOptLevel });
  if (!seq.isCurrent('jitRace', tok)) return;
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
  if (result.wasmP50Us === null) {
    barsEl.replaceChildren();
    outEl.textContent = `Race skipped (${result.parity}): compiled ${result.wasmBytes} B WASM module has no 0-arg run() entry.`;
    return;
  }
  const hasRatio = result.wasmP50Us > 0.0001 && result.walkUs > 0;
  const ratioText = hasRatio ? `${Math.round(result.walkUs / result.wasmP50Us)}× faster` : 'sub-µs';
  const maxUs = Math.max(result.walkUs, result.wasmP50Us, 0.01);
  renderBars(barsEl, [
    ['NUMS Walker (full)', result.walkUs, maxUs, 'warn', `${result.walkMs} ms (${result.walkSteps} steps)`],
    ['Dynamic WASM (warm)', result.wasmP50Us, maxUs, 'ok', `${result.wasmP50Us} µs (${ratioText})`],
  ]);
  outEl.textContent =
    `Head-to-Head Parity: ${result.parity}  (walker=${result.walkValue} vs dynamic WASM=${result.wasmValue})\n` +
    `NUMS Tree-Walker:    ${result.walkMs} ms/call (includes parse + walk + JSON, ${result.walkSteps} steps)\n` +
    `Dynamic WASM (${result.wasmBytes} B, O${result.optLevel}): warm p50=${result.wasmP50Us} µs, p95=${result.wasmP95Us} µs (batch=${result.batch}, cold 1st=${result.wasmColdMs} ms, compile=${result.compileMs} ms) -> ${ratioText}`;
}
document.getElementById('jit-race-btn').addEventListener('click', safeAsync(runJitRace, 'jit-race-out'));

for (const pill of document.querySelectorAll('[data-jump]')) {
  pill.addEventListener('click', safeAsync(async () => {
    const tab = tabCtrl.findTabByShowcase(pill.dataset.jump);
    const wasInit = tab ? initializedTabs.has(tab.dataset.showcase) : true;
    if (tab) {
      tabCtrl.selectTab(tab);
      await ensureTabInitialized(tab.dataset.showcase);
    }
    const act = pill.dataset.action;
    if (act === 'tour') await runS2ChainTour();
    else if (act === 'shortcircuit') {
      document.getElementById('s1-router-prompt').value = 'Calculate 12 * 15 + 7';
      await runLocalRouter();
    } else if (act === 'playfb') {
      document.getElementById('s3-play').click();
    } else if (act === 'race' && wasInit) {
      await runJitRace();
    }
  }));
}

document.getElementById('jit-export-sel').addEventListener('change', () => {
  const selEl = document.getElementById('jit-export-sel');
  const pCount = Number(selEl.selectedOptions[0]?.dataset.params || 0);
  document.getElementById('jit-args-in').value =
    pCount === 0 ? '' : pCount === 1 ? '30' : Array.from({ length: pCount }, (_, i) => String((i + 1) * 10)).join(', ');
});

document.getElementById('jit-call-btn').addEventListener('click', async () => {
  const selEl = document.getElementById('jit-export-sel');
  const exportName = selEl.value;
  const pCount = Number(selEl.selectedOptions[0]?.dataset.params || 0);
  const parsed = parseCsvArgs(document.getElementById('jit-args-in').value, pCount);
  if (!parsed.ok) {
    document.getElementById('jit-call-out').textContent = `Export "${exportName}": ${parsed.error}`;
    return;
  }
  const args = parsed.args;
  try {
    const { result } = await callWasm({
      op: 'invokeDyn',
      exportName,
      args,
      moduleId: currentDynModuleId,
      workerEpoch: currentWorkerEpoch,
    });
    document.getElementById('jit-call-out').textContent =
      `Dynamic WASM call: ${result.exportName}(${result.args.join(', ')}) => ${result.value} (${result.retType})\n` +
      `Execution time:    ${result.runMs} ms (native browser WASM JIT on ${result.wasmBytes} B dynamically generated module)`;
  } catch (err) {
    document.getElementById('jit-call-out').textContent = `Invocation error: ${err.message}`;
  }
});

document.getElementById('jit-download-btn').addEventListener('click', () => {
  downloadHexBlob(lastCompiledWasmHex, `${lastCompiledLabel}.wasm`, 'application/wasm');
});

syncFromHash();

(async function boot() {
  const pill = document.getElementById('wasm-status');
  try {
    const initRes = await callWasm({ op: 'init' });
    if (initRes.workerEpoch) currentWorkerEpoch = initRes.workerEpoch;
    const sizeLabel = initRes.wasmBytes ? `${Math.round(initRes.wasmBytes / 1024)} KiB` : 'ck.wasm';
    pill.textContent = `ck.wasm ready · ${sizeLabel} · 6-PL ↔ NUMS + Sound O1 JIT + Ed25519 + Tone`;
    pill.classList.add('ok');
    wasmBootReady = true;
    await ensureTabInitialized(tabCtrl.getActiveShowcase());
  } catch (err) {
    pill.textContent = `WASM failed: ${err.message}`;
    pill.classList.add('err');
  }
})();
