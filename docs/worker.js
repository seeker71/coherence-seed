// Dedicated ES Module Web Worker for ck.wasm + Sound Optimizing Dynamic WASM 1.0 JIT + 12-Band Tone
let wasmExports = null;
let wasmByteLength = null;

const WORKER_EPOCH = `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;

let dynModuleId = 0;
let lastDynExports = null;
let lastDynBytes = null;
let lastDynRetType = 'int';
let lastDynExportRetTypes = new Map();

let plModuleId = 0;
let lastPlDynExports = null;
let lastPlDynBytes = null;
let lastPlExportRetTypes = new Map();

const enc = new TextEncoder();
const dec = new TextDecoder();

const I64_MIN = -9223372036854775808n;
const I64_MAX = 9223372036854775807n;

function hexToBytes(hex) {
  if (typeof hex !== 'string' || hex.length % 2 !== 0 || !/^[0-9a-fA-F]*$/.test(hex)) {
    throw new Error('Invalid hexadecimal string (must have even length and only [0-9a-fA-F]).');
  }
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) {
    out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return out;
}

function parseI64Arg(raw, idx) {
  const s = String(raw ?? '').trim();
  if (!/^[+-]?\d+$/.test(s)) {
    throw new Error(`Argument #${idx + 1} ("${s}") is not a valid signed integer.`);
  }
  const v = BigInt(s);
  if (v < I64_MIN || v > I64_MAX) {
    throw new RangeError(`Argument #${idx + 1} (${s}) is outside signed 64-bit range [-2^63, 2^63 - 1].`);
  }
  return v;
}

function formatDynOutcome(val, status, retType) {
  if (status === 1) return { kind: 'nothing', text: 'nothing "zero"' };
  if (status === 2) return { kind: 'nothing', text: 'nothing "range"' };
  if (status === 3) return { kind: 'nothing', text: 'nothing "nothing-in"' };
  if (retType === 'bool') return { kind: 'node', text: val === 0n ? 'no' : 'yes' };
  return { kind: 'node', text: String(val) };
}

function measureBatchedUs(fn, { minWarmupMs = 15, minSampleMs = 10, sampleCount = 7 } = {}) {
  let sink = 0n;
  const w0 = performance.now();
  let wCalls = 0;
  while (wCalls < 5 || (performance.now() - w0 < minWarmupMs && wCalls < 5000)) {
    const v = fn();
    if (typeof v === 'bigint') sink ^= v;
    else if (typeof v === 'number') sink ^= BigInt(Math.trunc(v));
    wCalls++;
  }

  let batch = 1;
  while (batch < 2_000_000) {
    const t0 = performance.now();
    for (let k = 0; k < batch; k++) {
      const v = fn();
      if (typeof v === 'bigint') sink ^= v;
      else if (typeof v === 'number') sink ^= BigInt(Math.trunc(v));
    }
    const dt = performance.now() - t0;
    if (dt >= minSampleMs) break;
    const scale = dt > 0.05 ? Math.ceil((minSampleMs / dt) * 1.25) : 10;
    batch = Math.min(2_000_000, Math.max(batch * 2, batch * scale));
  }

  const samples = [];
  for (let s = 0; s < sampleCount; s++) {
    const t0 = performance.now();
    for (let k = 0; k < batch; k++) {
      const v = fn();
      if (typeof v === 'bigint') sink ^= v;
      else if (typeof v === 'number') sink ^= BigInt(Math.trunc(v));
    }
    const dt = performance.now() - t0;
    samples.push((dt * 1000) / batch);
  }
  samples.sort((a, b) => a - b);
  return {
    p50Us: +samples[Math.floor(samples.length * 0.5)].toFixed(4),
    p95Us: +samples[Math.floor(samples.length * 0.95)].toFixed(4),
    batch,
    sink: Number(sink & 0xffffn),
  };
}

async function ensureWasm() {
  if (wasmExports) return wasmExports;
  const wasmUrl = new URL('./ck.wasm', import.meta.url);
  let instance;
  const resp = await fetch(wasmUrl);
  if (!resp.ok) throw new Error(`Failed to fetch ck.wasm: HTTP ${resp.status}`);
  const cl = Number(resp.headers?.get?.('content-length') || 0);
  if (cl > 0) wasmByteLength = cl;

  if (WebAssembly.instantiateStreaming) {
    try {
      const cloned = resp.clone ? resp.clone() : null;
      ({ instance } = await WebAssembly.instantiateStreaming(resp, {}));
      if (!wasmByteLength && cloned) {
        try {
          wasmByteLength = (await cloned.arrayBuffer()).byteLength;
        } catch { /* optional */ }
      }
    } catch {
      const bytes = await (await fetch(wasmUrl)).arrayBuffer();
      wasmByteLength = bytes.byteLength;
      ({ instance } = await WebAssembly.instantiate(bytes, {}));
    }
  } else {
    const bytes = await resp.arrayBuffer();
    wasmByteLength = bytes.byteLength;
    ({ instance } = await WebAssembly.instantiate(bytes, {}));
  }
  wasmExports = instance.exports;
  return wasmExports;
}

function invokeWasm(fn, bytes, ...extraArgs) {
  const ex = wasmExports;
  const ptr = ex.ck_alloc(bytes.length);
  new Uint8Array(ex.memory.buffer, ptr, bytes.length).set(bytes);
  const outLen = fn(ptr, bytes.length, ...extraArgs);
  ex.ck_free(ptr, bytes.length);
  const outPtr = ex.ck_out_ptr();
  const jsonText = dec.decode(new Uint8Array(ex.memory.buffer, outPtr, outLen));
  return JSON.parse(jsonText);
}

const SUITE_WORKLOADS = [
  { name: 'fib(22)', code: '(call {n | (if (n < 2) n ((call (self) (n - 1)) + (call (self) (n - 2))))} 22)' },
  { name: 'sum_tco(500k) checked', code: '(call {n acc | (if (n = 0) acc (call (self) (n - 1) (acc + n)))} 500000 0)' },
  { name: 'sum_tco(500k) wrapping', code: '(call {n acc | (if (n = 0) acc (call (self) (wsub n 1) (wadd acc n)))} 500000 0)' },
  { name: 'collatz(837799) 3-br TCO', code: '(call {n s | (if (n = 1) s ((mod n 2) = 0) (call (self) (div n 2) (s + 1)) (call (self) ((n * 3) + 1) (s + 1)))} 837799 0)' },
  { name: 'const_fold + dead branch', code: '(let a (add (mul 12 15) 7) (let b (if (1 < 2) (sub (mul a 10) 0) (div 1 0)) (add (mul b 1) 0)))' },
  { name: 'prng_mix(100k)', code: '(call {n x | (if (n = 0) x (call (self) (wsub n 1) (bxor (wadd (wmul x 6364136223846793005) 1442695040888963407) (shr x 17))))} 100000 123456789)' },
];

self.addEventListener('message', async (ev) => {
  const {
    id, op, code, text, lang, samplePath, rawBytes,
    inspectOnly, runWalker, optLevel, exportName, args, moduleId, workerEpoch,
    seedText, seedHex, publicKeyHex, signatureHex, message,
  } = ev.data || {};
  try {
    const ex = await ensureWasm();
    const t0 = performance.now();
    let result;
    if (op === 'init') {
      self.postMessage({ id, ok: true, ready: true, wasmBytes: wasmByteLength, workerEpoch: WORKER_EPOCH });
      return;
    } else if (op === 'evalWords') {
      result = invokeWasm(ex.ck_eval_words, enc.encode(code || ''));
    } else if (op === 'toneRead') {
      result = invokeWasm(ex.ck_tone_read, enc.encode(text || ''));
    } else if (op === 'evalSample') {
      let bytes;
      if (rawBytes) {
        bytes = rawBytes instanceof Uint8Array ? rawBytes : new Uint8Array(rawBytes);
      } else {
        const res = await fetch(new URL(samplePath, import.meta.url));
        if (!res.ok) throw new Error(`Failed to fetch ${samplePath}: HTTP ${res.status}`);
        bytes = new Uint8Array(await res.arrayBuffer());
      }
      const fn = inspectOnly ? ex.ck_inspect_cknodes : ex.ck_eval_cknodes;
      result = invokeWasm(fn, bytes);
      result.rawBytes = bytes.length;
    } else if (op === 'compileAndRun') {
      const wantWalker = runWalker === false ? 0 : 1;
      const opt = optLevel === 0 ? 0 : 1;
      const tCompile0 = performance.now();
      if (rawBytes) {
        const bytes = rawBytes instanceof Uint8Array ? rawBytes : new Uint8Array(rawBytes);
        result = invokeWasm(ex.ck_compile_wasm_cknodes_opts, bytes, wantWalker, opt);
        result.rawBytes = bytes.length;
      } else if (samplePath) {
        const res = await fetch(new URL(samplePath, import.meta.url));
        if (!res.ok) throw new Error(`Failed to fetch ${samplePath}: HTTP ${res.status}`);
        const bytes = new Uint8Array(await res.arrayBuffer());
        result = invokeWasm(ex.ck_compile_wasm_cknodes_opts, bytes, wantWalker, opt);
        result.rawBytes = bytes.length;
      } else {
        result = invokeWasm(ex.ck_compile_wasm_words_opts, enc.encode(code || ''), wantWalker, opt);
      }
      const compileMs = +(performance.now() - tCompile0).toFixed(2);
      result.timings = { compileMs };

      if (result.ok && result.compiled && result.wasm && result.wasm.hex) {
        const dynBytes = hexToBytes(result.wasm.hex);
        const valid = WebAssembly.validate(dynBytes);
        result.dyn = { valid };
        if (valid) {
          const tInst0 = performance.now();
          const { instance } = await WebAssembly.instantiate(dynBytes, {});
          const instantiateMs = +(performance.now() - tInst0).toFixed(2);
          dynModuleId++;
          lastDynExports = instance.exports;
          lastDynBytes = dynBytes;
          lastDynRetType = result.wasm.returnType || 'int';
          lastDynExportRetTypes = new Map();
          for (const exp of (result.wasm.exports || [])) {
            lastDynExportRetTypes.set(exp.name, exp.retType || (exp.name === 'run' ? lastDynRetType : 'int'));
          }
          result.dyn.moduleId = dynModuleId;
          result.dyn.workerEpoch = WORKER_EPOCH;
          result.timings.instantiateMs = instantiateMs;

          const runMeta = (result.wasm.exports || []).find((e) => e.name === 'run');
          if (runMeta && runMeta.params === 0 && typeof instance.exports.run === 'function') {
            const tRun0 = performance.now();
            const val = instance.exports.run();
            const runMs = +(performance.now() - tRun0).toFixed(3);
            const st = instance.exports.__ck_status ? instance.exports.__ck_status.value : 0;
            const out = formatDynOutcome(val, st, lastDynRetType);
            result.dyn.runKind = out.kind;
            result.dyn.runValue = out.text;
            result.timings.runMs = runMs;
            if (result.walker && result.walker.kind !== 'skipped') {
              const wExp = result.walker.kind === 'node'
                ? result.walker.words
                : `${result.walker.kind} ${result.walker.words}`;
              result.dyn.parity = out.text === wExp ? 'MATCH' : `DIFF (walker=${wExp}, wasm=${out.text})`;
            } else {
              result.dyn.parity = 'WASM-ONLY';
            }
          }
        } else {
          dynModuleId++;
          lastDynExports = null;
          lastDynBytes = null;
          lastDynExportRetTypes = new Map();
        }
      } else {
        dynModuleId++;
        lastDynExports = null;
        lastDynBytes = null;
        lastDynExportRetTypes = new Map();
      }
    } else if (op === 'plToNums') {
      const lb = enc.encode(lang || 'python');
      const sb = enc.encode(code || '');
      const lp = ex.ck_alloc(lb.length);
      const sp = ex.ck_alloc(sb.length);
      new Uint8Array(ex.memory.buffer, lp, lb.length).set(lb);
      new Uint8Array(ex.memory.buffer, sp, sb.length).set(sb);
      const outLen = ex.ck_pl_to_nums(lp, lb.length, sp, sb.length);
      ex.ck_free(lp, lb.length);
      ex.ck_free(sp, sb.length);
      const outPtr = ex.ck_out_ptr();
      result = JSON.parse(dec.decode(new Uint8Array(ex.memory.buffer, outPtr, outLen)));
      if (result.ok && result.wasm && result.wasm.compiled && result.wasm.hex) {
        const dynBytes = hexToBytes(result.wasm.hex);
        const valid = WebAssembly.validate(dynBytes);
        result.wasm.valid = valid;
        if (valid) {
          const { instance } = await WebAssembly.instantiate(dynBytes, {});
          plModuleId++;
          lastPlDynExports = instance.exports;
          lastPlDynBytes = dynBytes;
          lastPlExportRetTypes = new Map();
          for (const exp of (result.wasm.exports || [])) {
            lastPlExportRetTypes.set(exp.wasmName, exp.retType || 'int');
          }
          result.wasm.moduleId = plModuleId;
          result.wasm.workerEpoch = WORKER_EPOCH;
        } else {
          plModuleId++;
          lastPlDynExports = null;
          lastPlDynBytes = null;
          lastPlExportRetTypes = new Map();
        }
      } else {
        plModuleId++;
        lastPlDynExports = null;
        lastPlDynBytes = null;
        lastPlExportRetTypes = new Map();
      }
    } else if (op === 'invokePlWasm') {
      if (workerEpoch !== undefined && workerEpoch !== WORKER_EPOCH) {
        throw new Error('Worker was restarted since package compilation; please re-compile.');
      }
      if (moduleId !== undefined && moduleId !== plModuleId) {
        throw new Error('Compiled package changed since selection; please re-run or re-select export.');
      }
      if (!lastPlDynExports || typeof lastPlDynExports[exportName] !== 'function') {
        throw new Error(`No compiled package export "${exportName}" is loaded.`);
      }
      const bigArgs = (args || []).map((a, idx) => parseI64Arg(a, idx));
      if (typeof lastPlDynExports.__ck_reset === 'function') lastPlDynExports.__ck_reset();
      const tRun0 = performance.now();
      const val = lastPlDynExports[exportName](...bigArgs);
      const runMs = +(performance.now() - tRun0).toFixed(3);
      const st = lastPlDynExports.__ck_status ? lastPlDynExports.__ck_status.value : 0;
      const retType = lastPlExportRetTypes.get(exportName) || 'int';
      const out = formatDynOutcome(val, st, retType);
      result = {
        ok: true,
        moduleId: plModuleId,
        exportName,
        retType,
        args: bigArgs.map((b) => b.toString()),
        value: out.text,
        runMs,
        wasmBytes: lastPlDynBytes ? lastPlDynBytes.length : 0,
      };
    } else if (op === 'raceJit') {
      const opt = optLevel === 0 ? 0 : 1;
      const srcBytes = enc.encode(code || '');
      const tWalk0 = performance.now();
      const walkRes = invokeWasm(ex.ck_eval_words, srcBytes);
      const walkColdMs = performance.now() - tWalk0;
      if (!walkRes.ok) {
        result = { ok: false, error: walkRes.error || 'Parse error' };
      } else {
        let walkUs = walkColdMs * 1000;
        if (walkColdMs < 10) {
          const wb = measureBatchedUs(() => {
            const r = invokeWasm(ex.ck_eval_words, srcBytes);
            return r.fb ? r.fb.steps : 1;
          }, { minWarmupMs: 5, minSampleMs: 10, sampleCount: 5 });
          walkUs = wb.p50Us;
        }
        const walkMs = +(walkUs / 1000).toFixed(4);
        const walkText = walkRes.kind === 'node'
          ? (walkRes.output?.words || '')
          : `${walkRes.kind} ${walkRes.output?.words || ''}`;

        const tComp0 = performance.now();
        const compRes = invokeWasm(ex.ck_compile_wasm_words_opts, srcBytes, 0, opt);
        const compileMs = +(performance.now() - tComp0).toFixed(2);

        let wasmVal = null;
        let wasmColdMs = null;
        let wasmP50Us = null;
        let wasmP95Us = null;
        let wasmMs = null;
        let wasmBytes = 0;
        let batch = 1;
        let raceParity = 'DIFF';
        if (compRes.ok && compRes.compiled && compRes.wasm?.hex) {
          const dynBytes = hexToBytes(compRes.wasm.hex);
          wasmBytes = dynBytes.length;
          const runMeta = (compRes.wasm.exports || []).find((e) => e.name === 'run');
          if (!WebAssembly.validate(dynBytes)) {
            raceParity = 'INVALID-WASM';
          } else if (!runMeta || runMeta.params !== 0) {
            raceParity = 'PARAMETERIZED';
          } else {
            const { instance } = await WebAssembly.instantiate(dynBytes, {});
            if (typeof instance.exports.run === 'function') {
              const retType = compRes.wasm.returnType || 'int';
              const tc0 = performance.now();
              const rawV = instance.exports.run();
              wasmColdMs = +(performance.now() - tc0).toFixed(3);
              const st = instance.exports.__ck_status ? instance.exports.__ck_status.value : 0;
              wasmVal = formatDynOutcome(rawV, st, retType).text;
              const m = measureBatchedUs(() => instance.exports.run(), { minWarmupMs: 15, minSampleMs: 10, sampleCount: 7 });
              wasmP50Us = m.p50Us;
              wasmP95Us = m.p95Us;
              wasmMs = +(m.p50Us / 1000).toFixed(5);
              batch = m.batch;
              raceParity = wasmVal === walkText ? 'MATCH' : 'DIFF';
            }
          }
        }
        result = {
          ok: true,
          optLevel: opt,
          compiled: Boolean(compRes.ok && compRes.compiled),
          declineReason: compRes.declineReason || null,
          walkValue: walkText,
          walkSteps: walkRes.fb?.steps || 0,
          walkMs,
          walkUs: +walkUs.toFixed(2),
          compileMs,
          wasmValue: wasmVal,
          wasmColdMs,
          wasmP50Us,
          wasmP95Us,
          wasmMs,
          wasmBytes,
          batch,
          parity: raceParity,
        };
      }
    } else if (op === 'benchSuite') {
      const rows = [];
      for (const w of SUITE_WORKLOADS) {
        const sb = enc.encode(w.code);
        const row = { name: w.name };
        for (const opt of [0, 1]) {
          const c = invokeWasm(ex.ck_compile_wasm_words_opts, sb, 0, opt);
          if (!c.ok || !c.compiled || !c.wasm?.hex) {
            throw new Error(`Benchmark workload "${w.name}" failed to compile at O${opt}: ${c.declineReason || c.error}`);
          }
          const bytes = hexToBytes(c.wasm.hex);
          if (!WebAssembly.validate(bytes)) {
            throw new Error(`Benchmark workload "${w.name}" emitted invalid WASM at O${opt}`);
          }
          const { instance } = await WebAssembly.instantiate(bytes, {});
          const firstVal = instance.exports.run();
          const st = instance.exports.__ck_status ? instance.exports.__ck_status.value : 0;
          const ans = formatDynOutcome(firstVal, st, c.wasm.returnType || 'int').text;
          const m = measureBatchedUs(() => instance.exports.run(), { minWarmupMs: 15, minSampleMs: 10, sampleCount: 7 });
          const ops = c.wasm.functions.reduce((a, f) => a + f.opcodes, 0);
          row[`o${opt}`] = {
            bytes: bytes.length,
            ops,
            p50Us: +m.p50Us.toFixed(2),
            p95Us: +m.p95Us.toFixed(2),
            batch: m.batch,
            ans,
            stats: c.wasm.optStats,
          };
        }
        row.parity = row.o0.ans === row.o1.ans ? 'MATCH' : 'DIFF';
        row.sizeRatio = +(row.o0.bytes / Math.max(row.o1.bytes, 1)).toFixed(2);
        row.opRatio = +(row.o0.ops / Math.max(row.o1.ops, 1)).toFixed(2);
        row.speedup = row.o1.p50Us > 0 ? +(row.o0.p50Us / row.o1.p50Us).toFixed(2) : null;
        rows.push(row);
      }
      result = { ok: true, rows };
    } else if (op === 'diffO0O1') {
      const srcBytes = enc.encode(code || '');
      const c0 = invokeWasm(ex.ck_compile_wasm_words_opts, srcBytes, 0, 0);
      const c1 = invokeWasm(ex.ck_compile_wasm_words_opts, srcBytes, 0, 1);
      if (!c0.ok || !c1.ok) {
        result = { ok: false, error: c0.error || c1.error || 'Parse error' };
      } else if (!c0.compiled || !c1.compiled) {
        result = { ok: true, compiled: false, declineReason: c1.declineReason || c0.declineReason };
      } else {
        const b0 = hexToBytes(c0.wasm.hex);
        const b1 = hexToBytes(c1.wasm.hex);
        let run0 = null;
        let run1 = null;
        const validBoth = WebAssembly.validate(b0) && WebAssembly.validate(b1);
        if (validBoth) {
          const { instance: i0 } = await WebAssembly.instantiate(b0, {});
          const { instance: i1 } = await WebAssembly.instantiate(b1, {});
          const r0Meta = (c0.wasm.exports || []).find((e) => e.name === 'run');
          if (r0Meta && r0Meta.params === 0 && typeof i0.exports.run === 'function') {
            const v0 = i0.exports.run();
            const s0 = i0.exports.__ck_status ? i0.exports.__ck_status.value : 0;
            run0 = formatDynOutcome(v0, s0, c0.wasm.returnType || 'int').text;
            const v1 = i1.exports.run();
            const s1 = i1.exports.__ck_status ? i1.exports.__ck_status.value : 0;
            run1 = formatDynOutcome(v1, s1, c1.wasm.returnType || 'int').text;
          }
        }
        const ops0 = c0.wasm.functions.reduce((a, f) => a + f.opcodes, 0);
        const ops1 = c1.wasm.functions.reduce((a, f) => a + f.opcodes, 0);
        const diffParity = !validBoth
          ? 'INVALID-WASM'
          : (run0 === null && run1 === null)
            ? 'VALIDATED (parameterized)'
            : run0 === run1
              ? 'MATCH'
              : `DIFF (O0=${run0}, O1=${run1})`;
        result = {
          ok: true,
          compiled: true,
          o0: { bytes: b0.length, ops: ops0, wat: c0.wasm.wat, stats: c0.wasm.optStats, runValue: run0 },
          o1: { bytes: b1.length, ops: ops1, wat: c1.wasm.wat, stats: c1.wasm.optStats, runValue: run1 },
          sizeRatio: +(b0.length / Math.max(b1.length, 1)).toFixed(2),
          opRatio: +(ops0 / Math.max(ops1, 1)).toFixed(2),
          parity: diffParity,
        };
      }
    } else if (op === 'ed25519Keygen') {
      result = invokeWasm(ex.ck_ed25519_keygen, enc.encode(seedText || ''));
    } else if (op === 'ed25519Sign') {
      const sb = hexToBytes(seedHex || '');
      const mb = enc.encode(message || '');
      const sp = ex.ck_alloc(sb.length);
      const mp = ex.ck_alloc(mb.length);
      new Uint8Array(ex.memory.buffer, sp, sb.length).set(sb);
      new Uint8Array(ex.memory.buffer, mp, mb.length).set(mb);
      const outLen = ex.ck_ed25519_sign(sp, sb.length, mp, mb.length);
      ex.ck_free(sp, sb.length);
      ex.ck_free(mp, mb.length);
      result = JSON.parse(dec.decode(new Uint8Array(ex.memory.buffer, ex.ck_out_ptr(), outLen)));
    } else if (op === 'ed25519Verify') {
      const pb = hexToBytes(publicKeyHex || '');
      const sgb = hexToBytes(signatureHex || '');
      const mb = enc.encode(message || '');
      const pp = ex.ck_alloc(pb.length);
      const sgp = ex.ck_alloc(sgb.length);
      const mp = ex.ck_alloc(mb.length);
      new Uint8Array(ex.memory.buffer, pp, pb.length).set(pb);
      new Uint8Array(ex.memory.buffer, sgp, sgb.length).set(sgb);
      new Uint8Array(ex.memory.buffer, mp, mb.length).set(mb);
      const outLen = ex.ck_ed25519_verify(pp, pb.length, sgp, sgb.length, mp, mb.length);
      ex.ck_free(pp, pb.length);
      ex.ck_free(sgp, sgb.length);
      ex.ck_free(mp, mb.length);
      result = JSON.parse(dec.decode(new Uint8Array(ex.memory.buffer, ex.ck_out_ptr(), outLen)));
    } else if (op === 'invokeDyn') {
      if (workerEpoch !== undefined && workerEpoch !== WORKER_EPOCH) {
        throw new Error('Worker was restarted since compilation; please re-compile.');
      }
      if (moduleId !== undefined && moduleId !== dynModuleId) {
        throw new Error('Compiled dynamic WASM module changed since selection; please re-select export.');
      }
      if (!lastDynExports || typeof lastDynExports[exportName] !== 'function') {
        throw new Error(`No dynamically compiled export "${exportName}" is loaded.`);
      }
      const bigArgs = (args || []).map((a, idx) => parseI64Arg(a, idx));
      if (typeof lastDynExports.__ck_reset === 'function') lastDynExports.__ck_reset();
      const tRun0 = performance.now();
      const val = lastDynExports[exportName](...bigArgs);
      const runMs = +(performance.now() - tRun0).toFixed(3);
      const st = lastDynExports.__ck_status ? lastDynExports.__ck_status.value : 0;
      const retType = lastDynExportRetTypes.get(exportName) || (exportName === 'run' ? lastDynRetType : 'int');
      const out = formatDynOutcome(val, st, retType);
      result = {
        ok: true,
        moduleId: dynModuleId,
        exportName,
        retType,
        args: bigArgs.map((b) => b.toString()),
        value: out.text,
        runMs,
        wasmBytes: lastDynBytes ? lastDynBytes.length : 0,
      };
    } else {
      throw new Error(`Unknown worker op: ${op}`);
    }
    const elapsedMs = +(performance.now() - t0).toFixed(2);
    self.postMessage({ id, ok: true, elapsedMs, result });
  } catch (err) {
    self.postMessage({ id, ok: false, error: String(err?.message || err) });
  }
});
