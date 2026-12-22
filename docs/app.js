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

// ============================================================================
// Showcase 2: One Node, 9 Lenses & Transactional Objects
// ============================================================================
const LENS_VIEWS = {
  offered: {
    code: '(first (choice (need (div 7 (need (div 14 2)))) 99))',
    antt: `offered : (left : Form.Val) → (right : Form.Val) → Form.Val
offered left right = (Form.first-or (Form.need (Form.div 7 (Form.need (Form.div left right)))) 99)
offered-meets : (left : Form.Val) → (right : Form.Val) → Form.Int left → Form.Int right → Form.Int (offered left right)
offered-meets left right = ?`,
    rattle: `fn offered(left: form::Int, right: form::Int) -> form::Int
  requires left { specs.int left }
  requires right { specs.int right }
  ensures { specs.int result }
{
  for answer in form::answers(form::offer(form::div(left.clone(), right.clone()))) {
    for answer2 in form::answers(form::offer(form::div(Val::Int(7), answer))) {
      for answer3 in form::answers(form::each(form::need(answer2))) {
        return form::as_::<form::Int>(answer3);
      }
    }
  }
  return Val::Int(99);
}`,
    python: `# The quotient of 7 and the quotient of the arguments, or 99 when either division fails.
def offered(left: int, right: int) -> int:
    for answer in offer(div(left, right)):
        for answer2 in offer(div(7, answer)):
            for answer3 in need(answer2):
                return answer3
    return 99`,
    rust: `pub fn offered(left: form::Int, right: form::Int) -> form::Int {
  for answer in form::answers(form::offer(form::div(left.clone(), right.clone()))) {
    for answer2 in form::answers(form::offer(form::div(Val::Int(7), answer))) {
      for answer3 in form::answers(form::each(form::need(answer2))) {
        return form::as_::<form::Int>(answer3);
      }
    }
  }
  return Val::Int(99);
}`,
    typescript: `/** The quotient of 7 and the quotient of the arguments, or 99 when either division fails. */
export function offered(left: number, right: number): number {
  for (const answer of offer(div(left, right))) {
    for (const answer2 of offer(div(7, answer))) {
      for (const answer3 of need(answer2)) return answer3;
    }
  }
  return 99;
}`,
  },
  plus: {
    code: '(wadd 20 22)',
    antt: `plus : (left : Form.Val) → (right : Form.Val) → Form.Val
plus left right = (Form.Op.plus left right)
plus-meets : (left : Form.Val) → (right : Form.Val) → Form.Int left → Form.Int right → Form.Int (plus left right)
plus-meets left right = ?`,
    rattle: `fn plus(left: form::Int, right: form::Int) -> form::Int
  requires left { specs.int left }
  requires right { specs.int right }
  ensures { specs.int result }
{
  return form::add(left.clone(), right.clone());
}`,
    python: `# The sum of two ints; past the ends it wraps.
def plus(left: int, right: int) -> int:
    return wadd(left, right)`,
    rust: `pub fn plus(left: form::Int, right: form::Int) -> form::Int {
  return form::add(left.clone(), right.clone());
}`,
    typescript: `/** The sum of two ints; past the ends it wraps. */
export function plus(left: number, right: number): number {
  return wadd(left, right);
}`,
  },
  objects: {
    code: '(seq (hold "tile.color" "red") (first (choice (seq (hold "tile.color" "blue") (fail)) (held "tile.color"))))',
    antt: `-- Zero-bootstrap objects/objects.ck: every slot lives in a walker cell,
-- so obj.set inside a failing branch rolls back automatically on fail.`,
    rattle: `// objects/objects.ck (0 bare positional reads)
// ground/two-parents.ck verified: diamond deduplication, e.no-slot view isolation,
// obj.through post-hoc structural interface, and automatic fail rollback.`,
    python: `# Conceptual equivalent of transactional slot rollback:
# In Form, no try/finally or undo log is needed — fail restores every cell.`,
    rust: `// In Form (objects/objects.ck), obj.set writes a walker cell tracked on trail.
// A failing branch restores "tile.color" back to "red" automatically.`,
    typescript: `// Zero-bootstrap objects in Form:
// Shapes are immutable content-addressed nodes; two equal templates are one node.`,
  },
};

let currentS2Op = 'offered';
let currentLens = 'antt';

async function renderLens() {
  if (currentLens === 'wasm') {
    const code = document.getElementById('s2-code').value;
    document.getElementById('s2-lens-out').textContent = 'Compiling NUMS node to dynamic WebAssembly 1.0…';
    const { result } = await callWasm({ op: 'compileAndRun', code, runWalker: true });
    if (!result.ok) {
      document.getElementById('s2-lens-out').textContent = `Parse error: ${result.error}`;
    } else if (!result.compiled) {
      document.getElementById('s2-lens-out').textContent =
        `;; Compiler declined '${result.declinedOp}': ${result.declineReason}\n` +
        `;; Walker fallback answer: ${result.walker.kind} ${result.walker.words}`;
    } else {
      document.getElementById('s2-lens-out').textContent =
        `;; Dynamically compiled ${result.wasm.bytes} B WebAssembly 1.0 (valid=${result.dyn?.valid}, parity=${result.dyn?.parity}, run=${result.dyn?.runValue})\n` +
        result.wasm.wat;
    }
    return;
  }
  document.getElementById('s2-lens-out').textContent = LENS_VIEWS[currentS2Op][currentLens];
}

async function runS2() {
  const code = document.getElementById('s2-code').value;
  const { elapsedMs, result } = await callWasm({ op: 'evalWords', code });
  if (!result.ok) {
    document.getElementById('s2-node-out').textContent = `Parse error: ${result.error}`;
    return;
  }
  document.getElementById('s2-node-out').textContent =
    `Outcome (${elapsedMs} ms):  ${result.kind} ${result.output.words}\n` +
    `Canonical print:      ${result.output.canonical}\n` +
    `Output SHA-256:       ${result.output.sha256}\n` +
    `Input AST SHA-256:    ${result.input.sha256}\n` +
    `Input CKNODES hex:    ${result.input.cknodesHex.slice(0, 112)}${result.input.cknodesHex.length > 112 ? '…' : ''}`;
  if (currentLens === 'wasm') renderLens();
}

for (const btn of document.querySelectorAll('[data-s2-op]')) {
  btn.addEventListener('click', () => {
    currentS2Op = btn.dataset.s2Op;
    document.getElementById('s2-code').value = LENS_VIEWS[currentS2Op].code;
    renderLens();
    runS2();
  });
}
for (const btn of document.querySelectorAll('[data-lens]')) {
  btn.addEventListener('click', () => {
    currentLens = btn.dataset.lens;
    for (const b of document.querySelectorAll('[data-lens]')) {
      b.setAttribute('aria-pressed', String(b === btn));
    }
    renderLens();
  });
}
document.getElementById('s2-run').addEventListener('click', runS2);

// ============================================================================
// Showcase 3: Living Glass Box Framebuffer Scrubber
// ============================================================================
let s3Frames = [];
let s3Peak = { nodes: 200, leafBytes: 1024, children: 256, frames: 32, choices: 8 };
let s3Timer = null;

function renderS3Frame(idx) {
  if (!s3Frames.length) return;
  const i = Math.max(0, Math.min(idx, s3Frames.length - 1));
  const f = s3Frames[i];
  const slider = document.getElementById('s3-slider');
  slider.value = String(i);
  document.getElementById('s3-frame-label').textContent = `${i + 1} / ${s3Frames.length}`;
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
  after: '(seq (note "x" 0) (first (choice (seq (after {v | (note "x" v)} 99) (fail)) (after {v | (note "x" v)} 7))) (held "x"))',
  holdnote: '(seq (hold "h" 1) (note "n" 1) (first (choice (seq (hold "h" 99) (note "n" 99) (fail)) (tuple (held "h") (held "n")))))',
  recover: '(tuple (outcome (div 10 0)) (outcome (1 + "bad")) (recover (1 + "bad") {r | (tuple "caught" r)}))',
};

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

document.getElementById('s5-rank-bars').innerHTML = [
  ['Frozen parent', 16, 22, ''],
  ['Raw factors', 13, 22, 'err'],
  ['Dynamic scope', 17, 22, 'warn'],
  ['Caller-bound', 22, 22, 'ok'],
].map(([name, val, max, cls]) =>
  `<div class="bar-row"><span>${name}</span><div class="bar-track"><div class="bar-fill ${cls}" style="width:${Math.round((val / max) * 100)}%"></div></div><span class="mono">${val}/22</span></div>`
).join('');

// ============================================================================
// Showcase 6: Ice, Water, Gas Inspector & Metal Queue Bars
// ============================================================================
async function inspectIceSample(path) {
  const { elapsedMs, result } = await callWasm({ op: 'evalSample', samplePath: path });
  document.getElementById('s6-ice-out').textContent =
    `=== ICE (Persistent Binary CKNODES v1) ===\n` +
    `File:      ${path.replace('./samples/', 'ground/')} (${result.rawBytes} bytes)\n` +
    `SHA-256:   ${result.input.sha256}\n` +
    `Hex:       ${result.input.cknodesHex.slice(0, 140)}${result.input.cknodesHex.length > 140 ? '…' : ''}\n\n` +
    `=== WATER (Shared Handle Space) ===\n` +
    `Input handle:  #${result.input.handle}  |  Output handle: #${result.output.handle}\n` +
    `Words view:    ${result.input.words.slice(0, 140)}${result.input.words.length > 140 ? '…' : ''}\n\n` +
    `=== GAS (Live WASM Framebuffer) ===\n` +
    `Outcome (${elapsedMs} ms): ${result.kind} ${result.output.words}\n` +
    `Tables:    nodes=${result.fb.nodes}, leaf-bytes=${result.fb.leafBytes}, children=${result.fb.children}, steps=${result.fb.steps}`;
}

for (const btn of document.querySelectorAll('[data-s6-sample]')) {
  btn.addEventListener('click', () => inspectIceSample(btn.dataset.s6Sample));
}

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
  const payload = opts.samplePath
    ? { op: 'compileAndRun', samplePath: opts.samplePath, runWalker: opts.runWalker !== false }
    : { op: 'compileAndRun', code: document.getElementById('jit-code').value, runWalker: opts.runWalker !== false };
  const { result } = await callWasm(payload);
  if (opts.samplePath && result.ok && result.source) {
    document.getElementById('jit-code').value = result.source.words;
  }
  renderJitResult(opts.label || (opts.samplePath ? opts.samplePath.replace('./samples/', 'ground/') : 'custom Form expression'), result, opts);
}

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
    pill.textContent = 'ck.wasm ready · 114 KB · Dynamic WASM JIT';
    pill.classList.add('ok');
    renderLens();
    runLiveTone();
    await Promise.all([
      runTokenDispatch(),
      runSanskritRecipe(),
      runAbTrial('fast'),
      runS2(),
      callWasm({ op: 'evalSample', samplePath: './samples/recursion.ck' }).then(({ elapsedMs, result }) => loadS3Result('ground/recursion.ck', elapsedMs, result)),
      runS4(),
      updateCircle('reset'),
      inspectIceSample('./samples/add.ck'),
      runFieldPush(false),
      runJitCompile({ samplePath: './samples/recursion.ck', defaultExport: 'recipe0', defaultArgs: '30' }),
    ]);
  } catch (err) {
    pill.textContent = `WASM failed: ${err.message}`;
    pill.classList.add('err');
  }
})();
