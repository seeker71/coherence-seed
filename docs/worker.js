// Dedicated ES Module Web Worker for ck.wasm + Dynamic Runtime WASM JIT
let wasmExports = null;
let lastDynExports = null;
let lastDynBytes = null;
let lastPlDynExports = null;
let lastPlDynBytes = null;
const enc = new TextEncoder();
const dec = new TextDecoder();

function hexToBytes(hex) {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) {
    out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return out;
}

async function ensureWasm() {
  if (wasmExports) return wasmExports;
  const wasmUrl = new URL('./ck.wasm', import.meta.url);
  let instance;
  if (WebAssembly.instantiateStreaming) {
    try {
      ({ instance } = await WebAssembly.instantiateStreaming(fetch(wasmUrl), {}));
    } catch {
      const bytes = await (await fetch(wasmUrl)).arrayBuffer();
      ({ instance } = await WebAssembly.instantiate(bytes, {}));
    }
  } else {
    const bytes = await (await fetch(wasmUrl)).arrayBuffer();
    ({ instance } = await WebAssembly.instantiate(bytes, {}));
  }
  wasmExports = instance.exports;
  return wasmExports;
}

function invokeWasm(fn, bytes, ...extraArgs) {
  const ex = wasmExports;
  const ptr = ex.ck_alloc(bytes.length);
  // Read ex.memory.buffer fresh after any allocation/call in case memory grew
  new Uint8Array(ex.memory.buffer, ptr, bytes.length).set(bytes);
  const outLen = fn(ptr, bytes.length, ...extraArgs);
  ex.ck_free(ptr, bytes.length);
  const outPtr = ex.ck_out_ptr();
  const jsonText = dec.decode(new Uint8Array(ex.memory.buffer, outPtr, outLen));
  return JSON.parse(jsonText);
}

self.addEventListener('message', async (ev) => {
  const { id, op, code, lang, samplePath, rawBytes, inspectOnly, runWalker, exportName, args } = ev.data;
  try {
    const ex = await ensureWasm();
    const t0 = performance.now();
    let result;
    if (op === 'init') {
      self.postMessage({ id, ok: true, ready: true });
      return;
    } else if (op === 'evalWords') {
      result = invokeWasm(ex.ck_eval_words, enc.encode(code));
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
      const tCompile0 = performance.now();
      if (rawBytes) {
        const bytes = rawBytes instanceof Uint8Array ? rawBytes : new Uint8Array(rawBytes);
        result = invokeWasm(ex.ck_compile_wasm_cknodes, bytes, wantWalker);
        result.rawBytes = bytes.length;
      } else if (samplePath) {
        const res = await fetch(new URL(samplePath, import.meta.url));
        if (!res.ok) throw new Error(`Failed to fetch ${samplePath}: HTTP ${res.status}`);
        const bytes = new Uint8Array(await res.arrayBuffer());
        result = invokeWasm(ex.ck_compile_wasm_cknodes, bytes, wantWalker);
        result.rawBytes = bytes.length;
      } else {
        result = invokeWasm(ex.ck_compile_wasm_words, enc.encode(code), wantWalker);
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
          lastDynExports = instance.exports;
          lastDynBytes = dynBytes;
          result.timings.instantiateMs = instantiateMs;

          // Execute exported "run" if it takes 0 parameters
          const runMeta = (result.wasm.exports || []).find((e) => e.name === 'run');
          if (runMeta && runMeta.params === 0 && typeof instance.exports.run === 'function') {
            const tRun0 = performance.now();
            const val = instance.exports.run();
            const runMs = +(performance.now() - tRun0).toFixed(3);
            result.dyn.runValue = String(val);
            result.timings.runMs = runMs;
            if (result.walker && result.walker.kind === 'node') {
              const expected = result.walker.words === 'yes' ? '1' : result.walker.words === 'no' ? '0' : result.walker.words;
              result.dyn.parity = String(val) === expected ? 'MATCH' : `DIFF (walker=${expected}, wasm=${val})`;
            } else {
              result.dyn.parity = 'WASM-ONLY';
            }
          }
        }
      } else {
        lastDynExports = null;
        lastDynBytes = null;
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
          lastPlDynExports = instance.exports;
          lastPlDynBytes = dynBytes;
        }
      } else {
        lastPlDynExports = null;
        lastPlDynBytes = null;
      }
    } else if (op === 'invokePlWasm') {
      if (!lastPlDynExports || typeof lastPlDynExports[exportName] !== 'function') {
        throw new Error(`No compiled package export "${exportName}" is loaded.`);
      }
      const bigArgs = (args || []).map((a) => BigInt(String(a).trim() || '0'));
      const tRun0 = performance.now();
      const val = lastPlDynExports[exportName](...bigArgs);
      const runMs = +(performance.now() - tRun0).toFixed(3);
      result = {
        ok: true,
        exportName,
        args: bigArgs.map((b) => b.toString()),
        value: String(val),
        runMs,
        wasmBytes: lastPlDynBytes ? lastPlDynBytes.length : 0,
      };
    } else if (op === 'raceJit') {
      const srcBytes = enc.encode(code);
      const tWalk0 = performance.now();
      const walkRes = invokeWasm(ex.ck_eval_words, srcBytes);
      const walkMs = +(performance.now() - tWalk0).toFixed(3);

      const tComp0 = performance.now();
      const compRes = invokeWasm(ex.ck_compile_wasm_words, srcBytes, 0);
      const compileMs = +(performance.now() - tComp0).toFixed(3);

      let wasmVal = null;
      let wasmMs = null;
      let wasmBytes = 0;
      let iters = 1;
      if (compRes.ok && compRes.compiled && compRes.wasm?.hex) {
        const dynBytes = hexToBytes(compRes.wasm.hex);
        wasmBytes = dynBytes.length;
        const { instance } = await WebAssembly.instantiate(dynBytes, {});
        lastDynExports = instance.exports;
        lastDynBytes = dynBytes;
        // Run once to get answer + measure; if < 2 ms, run a batch of 500 to measure precise per-call time!
        const t0 = performance.now();
        wasmVal = String(instance.exports.run());
        const singleMs = performance.now() - t0;
        if (singleMs < 2) {
          iters = 500;
          const tb0 = performance.now();
          for (let k = 0; k < iters; k++) instance.exports.run();
          wasmMs = +((performance.now() - tb0) / iters).toFixed(4);
        } else {
          wasmMs = +singleMs.toFixed(3);
        }
      }
      result = {
        ok: true,
        compiled: Boolean(compRes.ok && compRes.compiled),
        declineReason: compRes.declineReason || null,
        walkValue: walkRes.output?.words || '',
        walkSteps: walkRes.fb?.steps || 0,
        walkMs,
        compileMs,
        wasmValue: wasmVal,
        wasmMs,
        wasmBytes,
        iters,
        parity: wasmVal !== null && wasmVal === walkRes.output?.words ? 'MATCH' : 'N/A',
      };
    } else if (op === 'invokeDyn') {
      if (!lastDynExports || typeof lastDynExports[exportName] !== 'function') {
        throw new Error(`No dynamically compiled export "${exportName}" is loaded.`);
      }
      const bigArgs = (args || []).map((a) => BigInt(String(a).trim() || '0'));
      const tRun0 = performance.now();
      const val = lastDynExports[exportName](...bigArgs);
      const runMs = +(performance.now() - tRun0).toFixed(3);
      result = {
        ok: true,
        exportName,
        args: bigArgs.map((b) => b.toString()),
        value: String(val),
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
