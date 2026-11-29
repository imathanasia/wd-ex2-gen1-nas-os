(() => {
  const deck = document.getElementById('deck');
  const backdrop = document.getElementById('deck-backdrop');
  const toggle = document.getElementById('deck-toggle');
  const close = document.getElementById('deck-close');
  if (!deck || !toggle) return;

  const open = () => {
    deck.classList.add('open');
    backdrop?.classList.add('open');
    deck.setAttribute('aria-hidden', 'false');
    toggle.setAttribute('aria-expanded', 'true');
    close?.focus();
    load();
  };
  const shut = () => {
    deck.classList.remove('open');
    backdrop?.classList.remove('open');
    deck.setAttribute('aria-hidden', 'true');
    toggle.setAttribute('aria-expanded', 'false');
    toggle.focus();
  };
  toggle.addEventListener('click', () => deck.classList.contains('open') ? shut() : open());
  close?.addEventListener('click', shut);
  backdrop?.addEventListener('click', shut);
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && deck.classList.contains('open')) shut(); });

  const orbit = document.getElementById('orbit');
  const core = document.getElementById('orbit-core');
  const dial = document.getElementById('capacity-dial');
  const dialText = document.getElementById('capacity-text');
  const dialMeta = document.getElementById('capacity-meta');
  const timeline = document.getElementById('signal-timeline');
  const HISTORY_KEY = 'wd-signal-history';

  const stateClass = v => v === 'active' || v === 'ok' ? 'ok'
    : (v === 'failed' || v === 'error' || v === 'inactive' ? 'bad' : 'unknown');

  function renderOrbit(status) {
    if (!orbit) return;
    const entries = Object.entries(status || {}).slice(0, 9);
    orbit.querySelectorAll('.orbit-node').forEach(n => n.remove());
    entries.forEach(([, val], i) => {
      const a = (i / entries.length) * Math.PI * 2 - Math.PI / 2;
      const n = document.createElement('span');
      n.className = 'orbit-node ' + stateClass(val);
      n.style.left = (50 + Math.cos(a) * 39) + '%';
      n.style.top = (50 + Math.sin(a) * 39) + '%';
      n.title = `${i}: ${val}`;
      orbit.appendChild(n);
    });
    if (core) {
      const ok = entries.filter(([, v]) => v === 'active').length;
      core.textContent = ok + '/' + entries.length;
      core.classList.toggle('ok', ok === entries.length);
    }
  }

  function renderCapacity(d) {
    if (!dial) return;
    const total = Number(d.disk_total || 0);
    const used = Number(d.disk_used || 0);
    const pct = total ? Math.round((used / total) * 100) : 0;
    dial.style.setProperty('--p', pct);
    if (dialText) dialText.textContent = pct + '%';
    if (dialMeta) dialMeta.innerHTML = `<strong>${pct}%</strong> used · ${total ? Math.round(total/1048576) : 0} GiB total`;
  }

  function pushHistory(status) {
    const failed = Object.entries(status || {}).filter(([, v]) => v === 'failed').map(([k]) => k);
    let hist = [];
    try { hist = JSON.parse(localStorage.getItem(HISTORY_KEY) || '[]'); } catch (_) {}
    const sig = failed.join(',');
    const last = hist[0]?.sig;
    if (sig !== last) {
      hist.unshift({ sig, ts: Date.now(), text: failed.length ? 'Failed: ' + failed.join(', ') : 'All tracked services clear' });
      hist = hist.slice(0, 8);
      localStorage.setItem(HISTORY_KEY, JSON.stringify(hist));
    }
    if (!timeline) return;
    timeline.innerHTML = '';
    if (!hist.length) {
      const li = document.createElement('li');
      li.innerHTML = '<div>Watching for status changes. Open this panel after a fault to see when it changed.</div>';
      timeline.appendChild(li);
      return;
    }
    hist.forEach(h => {
      const li = document.createElement('li');
      li.className = h.sig ? 'bad' : 'ok';
      li.innerHTML = `<div>${h.text}<time>${new Date(h.ts).toLocaleString()}</time></div>`;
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
      if (timeline) timeline.innerHTML = '<li><div>Status unavailable. The dashboard will retry when the deck opens.</div></li>';
    }
  }
  setInterval(() => { if (deck.classList.contains('open')) load(); }, 15000);
})();
