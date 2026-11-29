(() => {
  const deck = document.getElementById('deck');
  const backdrop = document.getElementById('deck-backdrop');
  const toggle = document.getElementById('deck-toggle');
  const close = document.getElementById('deck-close');
  if (!deck) return;

  const open = () => {
    deck.classList.add('open');
    backdrop?.classList.add('open');
    deck.setAttribute('aria-hidden', 'false');
    document.querySelectorAll('[aria-controls="deck"]').forEach(b => b.setAttribute('aria-expanded', 'true'));
    window.dispatchEvent(new Event('wd-deck-open'));
    close?.focus();
    load();
  };
  const shut = () => {
    deck.classList.remove('open');
    backdrop?.classList.remove('open');
    deck.setAttribute('aria-hidden', 'true');
    document.querySelectorAll('[aria-controls="deck"]').forEach(b => b.setAttribute('aria-expanded', 'false'));
    window.dispatchEvent(new Event('wd-deck-close'));
    (toggle || document.querySelector('[data-deck-open]'))?.focus();
  };

  [toggle, ...document.querySelectorAll('[data-deck-open]')].filter(Boolean).forEach(btn => {
    btn.addEventListener('click', () => deck.classList.contains('open') ? shut() : open());
  });
  close?.addEventListener('click', shut);
  backdrop?.addEventListener('click', shut);
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && deck.classList.contains('open')) shut(); });

  const orbit = document.getElementById('orbit');
  const core = document.getElementById('orbit-core');
  const dial = document.getElementById('capacity-dial');
  const dialText = document.getElementById('capacity-text');
  const dialMeta = document.getElementById('capacity-meta');
  const timeline = document.getElementById('signal-timeline');
  const opsSummary = document.getElementById('ops-summary');
  const opsServices = document.getElementById('ops-services');
  const opsCapacity = document.getElementById('ops-capacity');
  const opsSignal = document.getElementById('ops-signal');
  const HISTORY_KEY = 'wd-signal-history';

  const stateClass = v => v === 'active' || v === 'ok' ? 'ok'
    : (v === 'failed' || v === 'error' ? 'bad'
      : (v === 'inactive' || v === 'activating' ? 'warn' : 'unknown'));

  function renderOrbit(status) {
    const entries = Object.entries(status || {});
    if (orbit) {
      orbit.querySelectorAll('.orbit-node,.orbit-more').forEach(n => n.remove());
      entries.slice(0, 9).forEach(([, val], i) => {
        const a = (i / Math.min(entries.length, 9)) * Math.PI * 2 - Math.PI / 2;
        const n = document.createElement('span');
        n.className = 'orbit-node ' + stateClass(val);
        n.style.left = (50 + Math.cos(a) * 39) + '%';
        n.style.top = (50 + Math.sin(a) * 39) + '%';
        n.title = `${i}: ${val}`;
        orbit.appendChild(n);
      });
      if (entries.length > 9) {
        const more = document.createElement('span');
        more.className = 'orbit-more';
        more.textContent = '+' + (entries.length - 9);
        orbit.appendChild(more);
      }
    }
    const ok = entries.filter(([, v]) => stateClass(v) === 'ok').length;
    if (core) {
      core.textContent = ok + '/' + entries.length;
      core.classList.toggle('ok', ok === entries.length);
    }
    if (opsServices) opsServices.textContent = ok + '/' + entries.length + ' active';
    if (opsSummary) opsSummary.textContent = `${ok} of ${entries.length} services active. Root disk and boot signal below.`;
    if (opsSignal) {
      const degraded = entries.filter(([, v]) => stateClass(v) !== 'ok').length;
      opsSignal.textContent = degraded ? degraded + ' degraded' : 'healthy';
      opsSignal.className = degraded ? 'warn' : 'ok';
    }
  }

  function renderCapacity(d) {
    const total = Number(d.disk_total || 0);
    const used = Number(d.disk_used || 0);
    const pct = total ? Math.round((used / total) * 100) : 0;
    if (dial) {
      dial.style.setProperty('--p', pct);
      if (dialText) dialText.textContent = pct + '%';
    }
    const gib = total ? Math.round(total/1048576) : 0;
    if (dialMeta) dialMeta.textContent = `${pct}% used · ${gib} GiB total`;
    if (opsCapacity) opsCapacity.textContent = `${pct}% of ${gib} GiB`;
  }

  function pushHistory(status) {
    const notOk = Object.entries(status || {}).filter(([, v]) => stateClass(v) !== 'ok')
      .map(([k, v]) => `${k}=${v}`);
    let hist = [];
    try { hist = JSON.parse(localStorage.getItem(HISTORY_KEY) || '[]'); } catch (_) {}
    const sig = notOk.join('|');
    if (sig !== hist[0]?.sig) {
      hist.unshift({ sig, ts: Date.now(), text: notOk.length ? 'Attention: ' + notOk.join(', ') : 'All tracked services clear' });
      hist = hist.slice(0, 8);
      localStorage.setItem(HISTORY_KEY, JSON.stringify(hist));
    }
    if (!timeline) return;
    timeline.replaceChildren();
    if (!hist.length) {
      const li = document.createElement('li');
      li.textContent = 'Watching for status changes. Open this panel after a fault to see when it changed.';
      timeline.appendChild(li);
      return;
    }
    hist.forEach(h => {
      const li = document.createElement('li');
      li.className = h.sig ? 'warn' : 'ok';
      const div = document.createElement('div');
      div.textContent = h.text;
      const time = document.createElement('time');
      time.textContent = new Date(h.ts).toLocaleString();
      div.appendChild(time);
      li.appendChild(div);
      timeline.appendChild(li);
    });
  }

  async function load() {
    try {
      const [s, d] = await Promise.all([
        fetch('/status.json', { cache: 'no-store' }).then(r => r.json()),
        fetch('/diag.json', { cache: 'no-store' }).then(r => r.json()).catch(() => ({})),
      ]);
      renderOrbit(s);
      renderCapacity(d);
      pushHistory(s);
    } catch (_) {
      if (core) core.textContent = '—';
      if (opsSummary) opsSummary.textContent = 'Status unavailable; the dashboard will retry.';
      if (timeline) timeline.textContent = 'Status unavailable.';
    }
  }
  load();
  setInterval(() => { if (deck.classList.contains('open')) load(); }, 15000);
})();
