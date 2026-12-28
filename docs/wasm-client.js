// Web Worker RPC Client, Crash Recovery, Request Sequencing, and Permalink Utilities

export function createWasmClient(workerUrl, onFatalError) {
  let worker = null;
  let nextReqId = 1;
  const pending = new Map();

  function rejectAllAndRespawn(reason) {
    const err = new Error(reason);
    for (const [, p] of pending) {
      if (p.timer) clearTimeout(p.timer);
      p.reject(err);
    }
    pending.clear();
    if (worker) {
      try { worker.terminate(); } catch { /* ignore */ }
      worker = null;
    }
    spawnWorker();
    if (onFatalError) onFatalError(reason);
  }

  function spawnWorker() {
    const w = new Worker(workerUrl, { type: 'module' });
    w.addEventListener('message', (ev) => {
      const { id, ...rest } = ev.data || {};
      const p = pending.get(id);
      if (!p) return;
      pending.delete(id);
      if (p.timer) clearTimeout(p.timer);
      if (rest.ok) p.resolve(rest);
      else p.reject(new Error(rest.error || 'WASM error'));
    });
    w.addEventListener('error', (ev) => {
      rejectAllAndRespawn(ev.message || 'Web Worker crashed (auto-restarted)');
    });
    w.addEventListener('messageerror', () => {
      rejectAllAndRespawn('Worker message deserialization failed (auto-restarted)');
    });
    worker = w;
  }

  spawnWorker();

  function call(payload, { timeoutMs = 15_000 } = {}) {
    return new Promise((resolve, reject) => {
      const id = nextReqId++;
      const timer = timeoutMs > 0
        ? setTimeout(() => {
            if (!pending.has(id)) return;
            rejectAllAndRespawn(`Worker call "${payload?.op || 'unknown'}" timed out after ${timeoutMs} ms (worker restarted)`);
          }, timeoutMs)
        : null;
      pending.set(id, { resolve, reject, timer });
      worker.postMessage({ id, ...payload });
    });
  }

  function resetWorker(reason = 'Worker manually restarted') {
    rejectAllAndRespawn(reason);
  }

  return { call, resetWorker };
}

/** Monotonic per-channel sequence tracker to discard stale out-of-order async responses. */
export function createSequencer() {
  const counters = new Map();
  return {
    next(key) {
      const n = (counters.get(key) || 0) + 1;
      counters.set(key, n);
      return n;
    },
    isCurrent(key, token) {
      return counters.get(key) === token;
    },
  };
}

export function encodeB64Url(str) {
  const bytes = new TextEncoder().encode(str);
  let bin = '';
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function decodeB64Url(b64) {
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

export function downloadHexBlob(hex, filename, mimeType) {
  if (!hex) return;
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) {
    bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  const blob = new Blob([bytes], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

export function formatHexGroups(hex, maxBytes = 4096) {
  const totalBytes = Math.floor((hex || '').length / 2);
  const shownBytes = Math.min(totalBytes, maxBytes);
  const lines = [];
  for (let i = 0; i < shownBytes; i += 16) {
    const off = i.toString(16).padStart(4, '0');
    const row = [];
    const end = Math.min(i + 16, shownBytes);
    for (let j = i; j < end; j++) {
      row.push(hex.slice(j * 2, j * 2 + 2));
    }
    lines.push(`${off}:  ${row.join(' ')}`);
  }
  if (totalBytes > shownBytes) {
    lines.push(`... (${totalBytes - shownBytes} more bytes omitted; use Download to save full binary)`);
  }
  return lines.join('\n');
}
