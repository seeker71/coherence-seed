// Safe DOM Construction, Input Escaping, Accessibility, and Event Utilities

export function announce(msg) {
  const el = document.getElementById('live-announcer');
  if (el) el.textContent = msg;
}

export function escapeFormStr(s) {
  return String(s ?? '')
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\r/g, '\\r')
    .replace(/\n/g, '\\n')
    .replace(/\t/g, '\\t');
}

export function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
  }[c]));
}

export function renderKvGrid(el, pairs) {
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

export function renderBars(el, rows) {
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

export function renderSelectOptions(selEl, items) {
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

export function safeAsync(fn, errOutId) {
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

export function bindCmdEnter(elId, fn) {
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

const MAX_CK_UPLOAD_BYTES = 2 * 1024 * 1024;

export function bindCkDropzone(zoneId, inputId, onFile) {
  const zone = document.getElementById(zoneId);
  const input = document.getElementById(inputId);
  if (!zone || !input) return;
  const handleFile = (f) => {
    if (!f) return;
    if (f.size > MAX_CK_UPLOAD_BYTES) {
      announce(`File "${f.name}" exceeds 2 MiB browser limit (${f.size} bytes).`);
      onFile(Object.assign(new Error(`File "${f.name}" exceeds 2 MiB browser limit.`), { isSizeLimit: true }));
      return;
    }
    onFile(f);
  };
  input.addEventListener('change', () => {
    if (input.files && input.files[0]) handleFile(input.files[0]);
    input.value = '';
  });
  zone.addEventListener('dragover', (e) => { e.preventDefault(); zone.classList.add('over'); });
  zone.addEventListener('dragleave', () => zone.classList.remove('over'));
  zone.addEventListener('drop', (e) => {
    e.preventDefault();
    zone.classList.remove('over');
    const f = e.dataTransfer?.files?.[0];
    if (f) handleFile(f);
  });
}

export async function copyShareLink(hashStr, btnEl) {
  const full = `${location.origin}${location.pathname}#${hashStr}`;
  history.replaceState(null, '', `#${hashStr}`);
  try {
    await navigator.clipboard.writeText(full);
    if (!btnEl.dataset.origLabel) btnEl.dataset.origLabel = btnEl.textContent;
    if (btnEl._copyTimer) clearTimeout(btnEl._copyTimer);
    btnEl.textContent = '✓ Copied Link';
    btnEl._copyTimer = setTimeout(() => {
      btnEl.textContent = btnEl.dataset.origLabel;
      btnEl._copyTimer = null;
    }, 1600);
  } catch {
    announce(`Updated URL hash: #${hashStr}`);
  }
}

export function createTabController(tablistId, onSelectShowcase) {
  const tablist = document.getElementById(tablistId);
  const tabs = [...tablist.querySelectorAll('[role="tab"]')];
  const panels = tabs.map((t) => document.getElementById(t.dataset.panel));

  function findTabByShowcase(sc) {
    if (!sc) return null;
    return tabs.find((t) => t.dataset.showcase === String(sc)) || null;
  }

  function getActiveShowcase() {
    const active = tabs.find((t) => t.getAttribute('aria-selected') === 'true');
    return active ? active.dataset.showcase : '1';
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
    if (tab.dataset.showcase && onSelectShowcase) {
      onSelectShowcase(tab.dataset.showcase);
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

  return { tabs, panels, findTabByShowcase, getActiveShowcase, selectTab };
}
