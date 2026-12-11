// Tab-Umzug: markierte Tabs / Gruppe / ganzes Fenster in ein frei gewaehltes anderes Chrome-Fenster.
// Alles per Tastatur im Popup (Alt+Shift+M). Fenster sind nach ihrem aktiven Tab benannt, darunter die
// Hosts ihrer Tabs -- so findet man das Themen-Fenster auch auf einem anderen Workspace.

const SCOPES = [
  { key: 'marked', label: 'markierte Tabs' },
  { key: 'group', label: 'Gruppe des aktiven Tabs' },
  { key: 'window', label: 'ganzes Fenster' },
];

let src, tabs, targets = [], shown = [], sel = 0, scopeIdx = 0;
const $ = (id) => document.getElementById(id);

function scopeTabs(scope) {
  const active = tabs.find((t) => t.active);
  if (scope === 'marked') return tabs.filter((t) => t.highlighted);
  if (scope === 'group') return active && active.groupId !== -1 ? tabs.filter((t) => t.groupId === active.groupId) : [];
  return tabs;
}

function hosts(ts) {
  const seen = [];
  for (const t of ts) {
    try {
      const h = new URL(t.url).host;
      if (h && !seen.includes(h)) seen.push(h);
    } catch (_) { /* chrome:// usw. */ }
  }
  return seen.slice(0, 5).join(', ');
}

function renderScope() {
  const s = SCOPES[scopeIdx];
  $('scope').textContent = `${s.label} (${scopeTabs(s.key).length})`;
}

function render() {
  const q = $('q').value.toLowerCase();
  shown = targets.filter((w) => !q || w.search.includes(q));
  shown.push({ id: 'new', title: 'Neues Fenster', hostsText: '', count: 0 });
  sel = Math.min(sel, shown.length - 1);
  $('list').innerHTML = '';
  shown.forEach((w, i) => {
    const li = document.createElement('li');
    if (i === sel) li.className = 'sel';
    if (w.id === 'new') li.classList.add('new');
    const n = i < 9 ? `${i + 1}` : '';
    li.innerHTML = `<span class="n">${n}</span><span class="t"></span> <span class="c"></span><span class="h"></span>`;
    li.querySelector('.t').textContent = w.title;
    li.querySelector('.c').textContent = w.count ? `(${w.count} Tabs)` : '';
    li.querySelector('.h').textContent = w.hostsText;
    li.onclick = () => { sel = i; go(); };
    $('list').appendChild(li);
  });
  const cur = $('list').children[sel];
  if (cur) cur.scrollIntoView({ block: 'nearest' });
}

async function go() {
  const target = shown[sel];
  const scope = SCOPES[scopeIdx].key;
  const moving = scopeTabs(scope);
  if (!target || moving.length === 0) return;
  const ids = moving.map((t) => t.id);
  let winId;
  if (target.id === 'new') {
    const w = await chrome.windows.create({ tabId: ids[0] });
    winId = w.id;
    if (ids.length > 1) await chrome.tabs.move(ids.slice(1), { windowId: winId, index: -1 });
  } else if (scope === 'group') {
    // Ganze Gruppe: bleibt als Gruppe erhalten (Name, Farbe)
    winId = target.id;
    await chrome.tabGroups.move(moving[0].groupId, { windowId: winId, index: -1 });
  } else {
    winId = target.id;
    await chrome.tabs.move(ids, { windowId: winId, index: -1 });
  }
  const activeMoved = moving.find((t) => t.active) || moving[0];
  await chrome.tabs.update(activeMoved.id, { active: true });
  await chrome.windows.update(winId, { focused: true });
  window.close();
}

document.addEventListener('keydown', (e) => {
  const down = e.key === 'ArrowDown' || (e.ctrlKey && e.key === 'j');
  const up = e.key === 'ArrowUp' || (e.ctrlKey && e.key === 'k');
  if (down || up) {
    sel = (sel + (down ? 1 : -1) + shown.length) % shown.length;
    render();
  } else if (e.key === 'Tab') {
    scopeIdx = (scopeIdx + (e.shiftKey ? SCOPES.length - 1 : 1)) % SCOPES.length;
    renderScope();
  } else if (e.key === 'Enter') {
    go();
  } else if (e.key === 'Escape') {
    window.close();
  } else if (/^[1-9]$/.test(e.key) && !$('q').value) {
    const i = Number(e.key) - 1;
    if (i < shown.length) { sel = i; go(); }
  } else {
    return;
  }
  e.preventDefault();
});
$('q').addEventListener('input', () => { sel = 0; render(); });

(async () => {
  src = await chrome.windows.getCurrent({ populate: true });
  tabs = src.tabs;
  // Startumfang: mehrere markiert -> markierte; aktiver Tab in Gruppe -> Gruppe; sonst markierte (= aktiver Tab)
  const active = tabs.find((t) => t.active);
  scopeIdx = tabs.filter((t) => t.highlighted).length > 1 ? 0 : active && active.groupId !== -1 ? 1 : 0;
  const all = await chrome.windows.getAll({ populate: true, windowTypes: ['normal'] });
  targets = all
    .filter((w) => w.id !== src.id && w.incognito === src.incognito)
    .sort((a, b) => b.id - a.id)
    .map((w) => {
      const act = w.tabs.find((t) => t.active) || w.tabs[0];
      const hostsText = hosts(w.tabs);
      const title = act ? act.title : '(leer)';
      return { id: w.id, title, hostsText, count: w.tabs.length, search: (title + ' ' + w.tabs.map((t) => t.title + ' ' + t.url).join(' ')).toLowerCase() };
    });
  renderScope();
  render();
  $('q').focus();
})();
