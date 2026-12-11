-- lua/shared/clip_jump.lua
-- <leader>gj: Datei + Zeile aus der Zwischenablage oeffnen (z. B. aus einer Claude-Code-Ausgabe kopiert).
-- Warum: Claude nennt Stellen als "Sources/.../DicImportService.cs:83", "DicImportService.cs, Zeile 83",
-- "C:\...\X.cs:83:5" oder "/mnt/c/.../x.ts:12". Kopieren -> in nvim gj -> man steht da. (2026-12-11)
-- Erkennt: pfad:zeile[:spalte], pfad#L12, pfad(12), "pfad ... Zeile/line 12", Backticks, WSL- und Git-Bash-Pfade.
-- Nur Dateiname (ohne Ordner) -> Suche im Projekt; mehrdeutig -> Auswahl.
-- Mehrere Stellen -> alle Dateien als Buffer, Cursor je Datei auf ihrer Stelle, Alt+l/Alt+h-Fahrplan + Quickfix.
-- Schritt 1 (richtige Lane, frische Sitzung) macht der Starter ~/bin/nvc aus dem Claude-Code-Terminal.
local M = {}

local function trim_punct(s)
  return (s:gsub('^[%(%[%{<"\'%*]+', ''):gsub('[%)%]%}>"\'%*,;%.:]+$', ''))
end

-- Text -> { {path=, line=, col=}, ... } in Reihenfolge, ohne Doppel
function M.parse(text)
  text = (text or ''):gsub('\r', '')
  local out, seen = {}, {}
  local function add(p, l, c)
    if not p or p == '' then return end
    local key = p .. ':' .. tostring(l)
    if seen[key] then return end
    seen[key] = true
    table.insert(out, { path = p, line = tonumber(l), col = tonumber(c) })
  end
  -- Trenner vereinheitlichen: Backticks, Tabellen-Striche, Anfuehrungszeichen -> Leerzeichen
  local norm = text:gsub('[`|"]', ' ')
  local toks = {}
  for t in norm:gmatch('%S+') do table.insert(toks, t) end
  local i = 1
  while i <= #toks do
    local t = toks[i]
    -- Spaltenangaben wie "(12)" bzw. "#L12" / "#L12-L20"
    local p, l, c = t:match('^(.-%.%a[%w]*):(%d+):(%d+)')
    if not p then p, l = t:match('^(.-%.%a[%w]*):(%d+)') end
    if not p then p, l = t:match('^(.-%.%a[%w]*)#L(%d+)') end
    if not p then p, l = t:match('^(.-%.%a[%w]*)%((%d+)') end
    if p then
      add(trim_punct(p), l, c)
    else
      local bare = trim_punct(t)
      if bare:match('[%w_%-]%.%a[%w]*$') and (bare:find('[/\\]') or bare:match('^[%w_%-%.]+%.%a[%w]+$')) then
        -- Zeile in den naechsten Woertern? "Zeile 83", "line 83", "Zeilen 83-90", "L83"
        local line
        for k = i + 1, math.min(i + 4, #toks) do
          local w = toks[k]:lower()
          if k == i + 1 and w:match('^%d+$') then
            line = w -- Tabellenzelle: "| Datei.cs | 242 |"
            break
          elseif w:match('^zeilen?$') or w:match('^line[s]?$') or w == 'ab' then
            line = (toks[k + 1] or ''):match('^(%d+)')
            if line then break end
          elseif w:match('^l(%d+)') then
            line = w:match('^l(%d+)')
            break
          elseif w:match('%.%a[%w]*') then
            break -- naechste Datei
          end
        end
        -- Nur echte Dateinamen (Endung mit Buchstabe, keine Versionsnummern wie 10.0.302, keine URLs)
        if not bare:match('^https?:') and not bare:match('^%d') then add(bare, line, nil) end
      end
    end
    i = i + 1
  end
  return out
end

local function to_local(p)
  p = p:gsub('^file:///', '')
  local d, rest = p:match('^/mnt/(%a)/(.*)$')
  if d then p = d:upper() .. ':/' .. rest end
  if vim.fn.has('win32') == 1 then
    d, rest = p:match('^/(%a)/(.*)$')
    if d then p = d:upper() .. ':/' .. rest end
  else
    d, rest = p:match('^(%a):[/\\](.*)$')
    if d then p = '/mnt/' .. d:lower() .. '/' .. rest:gsub('\\', '/') end
  end
  if p:sub(1, 1) == '~' then p = vim.fn.expand('~') .. p:sub(2) end
  return p
end

local function is_abs(p)
  return p:match('^%a:[/\\]') or p:sub(1, 1) == '/'
end

local function roots()
  local r, seen = {}, {}
  local function add(x)
    if x and x ~= '' then
      local k = x:gsub('\\', '/'):lower()
      if not seen[k] then seen[k] = true; table.insert(r, x) end
    end
  end
  add(vim.fn.getcwd())
  add(vim.g.project_root_windows)
  local bufdir = vim.fn.expand('%:p:h')
  if bufdir ~= '' then
    local top = vim.fn.systemlist({ 'git', '-C', bufdir, 'rev-parse', '--show-toplevel' })[1]
    if vim.v.shell_error == 0 then add(top) end
  end
  return r
end

-- Pfad -> Liste moeglicher absoluter Dateien
function M.resolve(p)
  p = to_local(p)
  if is_abs(p) then
    return vim.fn.filereadable(p) == 1 and { p } or {}
  end
  local rel = p:gsub('^%./', '')
  for _, root in ipairs(roots()) do
    local f = root .. '/' .. rel
    if vim.fn.filereadable(f) == 1 then return { f } end
  end
  -- Nicht direkt gefunden: nach Dateinamen suchen, Ordneranteil muss am Ende passen
  local name = vim.fn.fnamemodify(rel, ':t')
  local suffix = rel:gsub('\\', '/'):lower()
  local root = roots()[1]
  local hits = vim.system({ 'rg', '--files', '-g', '**/' .. name, '-g', '!node_modules', '-g', '!bin', '-g', '!obj' },
    { cwd = root, text = true }):wait()
  local found = {}
  for f in (hits.stdout or ''):gmatch('[^\n]+') do
    local fn = f:gsub('\\', '/')
    if fn:lower():sub(-#suffix) == suffix then table.insert(found, root .. '/' .. fn) end
  end
  return found
end

local function open_at(file, line, col)
  vim.cmd('edit ' .. vim.fn.fnameescape(file))
  if line then
    pcall(vim.api.nvim_win_set_cursor, 0, { line, math.max((col or 1) - 1, 0) })
    vim.cmd('normal! zz')
  end
end

-- ---------------------------------------------------------------------------------------------
-- Stellenliste (Vertrag mit dem Skill /_stellen von OmniCommand, Handout P 2026-12-11):
--   Zeile 1: # stellen 1 | lane C | root C:\...\LaneC | zweig feature/... | commit 69b3ed40f | zeit 2026-12-11 11:56 | thema ...
--   danach:  relativer/pfad.cs:146:1: Satz, warum diese Stelle      (Quickfix-Format, Spalte optional)
-- Ablage je Lane: <Wurzel>/.claude/stellen/aktuell.qf (+ aeltere *.qf). .claude/ steht in .git/info/exclude.
-- ---------------------------------------------------------------------------------------------
function M.parse_list(text)
  local meta, refs = nil, {}
  for line in ((text or ''):gsub('\r', '')):gmatch('[^\n]+') do
    if not meta and line:match('^%s*#%s*stellen') then
      meta = {}
      for part in line:gmatch('[^|]+') do
        local pt = vim.trim(part)
        if pt:match('^%d%d%d%d%-%d%d%-%d%d') then
          meta.zeit = pt -- Zeitfeld ohne Schluessel (so schreibt es stellen.py von P)
        else
          local k, v = pt:match('^(%S+)%s+(.-)$')
          if k and k ~= '#' then meta[k] = vim.trim(v) end
        end
      end
    elseif not line:match('^%s*#') and vim.trim(line) ~= '' then
      local p, l, c, t = line:match('^%s*(.-):(%d+):(%d+):%s?(.*)$')
      if not p then p, l, t = line:match('^%s*(.-):(%d+):%s?(.*)$') end
      if p and p ~= '' then
        table.insert(refs, { path = p, line = tonumber(l), col = tonumber(c), note = vim.trim(t or '') })
      end
    end
  end
  return meta, refs
end

local function normk(p) return (tostring(p or ''):gsub('\\', '/'):gsub('/+$', ''):lower()) end

local function git_top(dir)
  local r = vim.system({ 'git', '-C', dir, 'rev-parse', '--show-toplevel' }, { text = true }):wait()
  return r.code == 0 and vim.trim(r.stdout) or nil
end

-- Kopfzeile gegen dieses Neovim pruefen: richtige Lane? derselbe Commit? -> Liste von Warnungen
function M.check_meta(meta)
  local warn = {}
  if not meta then return warn end
  local here = git_top(vim.fn.getcwd())
  if meta.root and here and normk(here) ~= normk(meta.root) then
    table.insert(warn, string.format('Liste gehoert zu %s, dieses Neovim steht in %s.\nDie Dateien kommen trotzdem aus der Lane der Liste.',
      meta.root, here))
  end
  if meta.root and vim.fn.isdirectory(meta.root) == 0 then
    table.insert(warn, 'Wurzel der Liste gibt es hier nicht: ' .. meta.root)
  elseif meta.commit and meta.commit ~= '' then
    local r = vim.system({ 'git', '-C', meta.root or here or '.', 'rev-parse', 'HEAD' }, { text = true }):wait()
    local head = vim.trim(r.stdout or '')
    local c = meta.commit:lower()
    if head ~= '' and head:sub(1, #c) ~= c and c:sub(1, #head) ~= head then
      local cnt = vim.system({ 'git', '-C', meta.root or here, 'rev-list', '--left-right', '--count', 'HEAD...' .. c }, { text = true }):wait()
      local ahead, behind = (cnt.stdout or ''):match('(%d+)%s+(%d+)')
      local a, b = tonumber(ahead), tonumber(behind)
      local how = not ahead and ' (Commit der Liste hier unbekannt -- fetch/pull?)'
        or (b > 0 and string.format(' (der Lane fehlen %d Commits der Liste -- erst pullen)', b)
          or string.format(' (die Lane ist %d Commits weiter)', a))
      table.insert(warn, string.format('Zeilen gemessen auf %s, ausgecheckt ist %s%s.\nZeilen koennen verschoben sein.',
        meta.commit, head:sub(1, 9), how))
    end
  end
  return warn
end

-- refs (+ meta) -> Buffer vorladen, Cursor je Datei, Fahrplan (Alt+l/Alt+h), Quickfix mit Satz je Stelle
function M.load(refs, meta, opts)
  opts = opts or {}
  local title = (meta and meta.thema) and ('Stellen: ' .. meta.thema) or 'gj: Stellen aus der Zwischenablage'
  -- quelle hook = vom Stop-Hook aus der Antwort gezogen, Zeilen NICHT nachgemessen -> sichtbar machen
  if meta and meta.quelle == 'hook' then title = title .. ' (Hook, Zeilen nicht nachgemessen)' end
  local qf, missing, pending = {}, {}, {}
  local function item(file, r)
    local text = (r.note and r.note ~= '') and r.note or r.path
    return { filename = file, lnum = r.line or 1, col = r.col or 1, text = text, has_line = r.line ~= nil }
  end
  for _, r in ipairs(refs) do
    local files
    local direct = meta and meta.root and not is_abs(r.path) and (meta.root .. '/' .. r.path:gsub('^%./', ''))
    if direct and vim.fn.filereadable(direct) == 1 then
      files = { direct }
    else
      files = M.resolve(r.path)
    end
    if #files == 0 then
      table.insert(missing, r.path)
    elseif #files == 1 then
      table.insert(qf, item(files[1], r))
    else
      table.insert(pending, { ref = r, files = files })
    end
  end
  local function finish()
    for _, w in ipairs(M.check_meta(meta)) do vim.notify(w, vim.log.levels.WARN, { title = 'Stellen', timeout = 15000 }) end
    if #missing > 0 then
      vim.notify('Nicht gefunden: ' .. table.concat(missing, ', '), vim.log.levels.WARN, { title = 'Stellen' })
    end
    if #qf == 0 then return end
    if #qf == 1 and not meta then
      return open_at(qf[1].filename, qf[1].lnum, qf[1].col)
    end
    -- Je Datei ein Buffer: Reihenfolge = erste Nennung, Cursor = erste Nennung MIT Zeile. Neovim merkt sich
    -- den Cursor je Buffer und Fenster -- Alt+l/Alt+h (Fahrplan vim.g.sdf_ring wie sDf) landen sofort dort.
    -- Nennungen ohne Zeile fliegen aus der Quickfix-Liste, wenn dieselbe Datei auch mit Zeile vorkommt.
    local order, pos, with_line = {}, {}, {}
    for _, it in ipairs(qf) do
      local k = normk(it.filename)
      if not pos[k] then table.insert(order, k); pos[k] = it end
      if it.has_line and not pos[k].has_line then pos[k] = it end
      if it.has_line then with_line[k] = true end
    end
    qf = vim.tbl_filter(function(it) return it.has_line or not with_line[normk(it.filename)] end, qf)
    local ring = {}
    for idx = #order, 1, -1 do
      local it = pos[order[idx]]
      open_at(it.filename, it.lnum, it.col)
      table.insert(ring, 1, vim.api.nvim_get_current_buf())
    end
    vim.g.sdf_ring = ring
    vim.fn.setqflist({}, ' ', { title = title, items = qf })
    vim.fn.setqflist({}, 'a', { idx = 1 })
    vim.notify(string.format('%s\n%d Stellen in %d Dateien, Cursor je Datei auf der Stelle.\n'
      .. 'Alt+l / Alt+h = Datei   ]q / [q = Stelle (Satz unten in der Zeile)\n1: %s', title, #qf, #ring, qf[1].text),
      vim.log.levels.INFO, { title = 'Stellen', timeout = 10000 })
  end
  local function next_pending()
    local p = table.remove(pending, 1)
    if not p then return finish() end
    vim.ui.select(p.files, { prompt = p.ref.path .. ' gibt es mehrfach:', format_item = function(f) return vim.fn.fnamemodify(f, ':~:.') end },
      function(choice)
        if choice then table.insert(qf, item(choice, p.ref)) end
        vim.schedule(next_pending)
      end)
  end
  next_pending()
end

-- <leader>gj: Zwischenablage. Mit Kopfzeile = Stellenliste (streng), sonst lockere Erkennung im Fliesstext.
function M.jump(text, opts)
  opts = opts or {}
  text = text or vim.fn.getreg('+')
  local meta, list = M.parse_list(text)
  if meta and #list > 0 then return M.load(list, meta, opts) end
  local refs = M.parse(text)
  if #refs == 0 then
    if opts.quiet then return end
    return vim.notify('Keine Datei in der Zwischenablage erkannt:\n' .. vim.trim(text):sub(1, 200), vim.log.levels.WARN, { title = 'gj' })
  end
  M.load(refs, nil, opts)
end

function M.dir(root)
  root = root or git_top(vim.fn.getcwd()) or vim.g.project_root_windows or vim.fn.getcwd()
  return root .. '/.claude/stellen'
end

-- Datei laden. opts.cleanup: vorher aufraeumen wie <leader>bD (unveraenderte Buffer zu, Hunk-Listen weg;
-- Geaendertes und Terminals bleiben).
function M.load_file(path, opts)
  opts = opts or {}
  if vim.fn.filereadable(path) == 0 then
    return vim.notify('Keine Stellenliste: ' .. path .. '\n(Skill /_stellen in der Lane schreibt sie)', vim.log.levels.WARN, { title = 'Stellen' })
  end
  local meta, list = M.parse_list(table.concat(vim.fn.readfile(path), '\n'))
  if #list == 0 then
    return vim.notify('Stellenliste ohne Stellen: ' .. path, vim.log.levels.WARN, { title = 'Stellen' })
  end
  if opts.cleanup then
    local bd = vim.fn.maparg('<leader>bD', 'n', false, true)
    if bd and bd.callback then pcall(bd.callback) end
  end
  M.load(list, meta or {}, opts)
end

-- <leader>gH: aeltere Listen dieser Lane (neueste zuerst)
function M.history()
  local d = M.dir()
  local files = vim.fn.globpath(d, '*.qf', false, true)
  if #files == 0 then return vim.notify('Keine Stellenlisten unter ' .. d, vim.log.levels.INFO, { title = 'Stellen' }) end
  table.sort(files, function(a, b) return vim.fn.getftime(a) > vim.fn.getftime(b) end)
  vim.ui.select(files, {
    prompt = 'Stellenliste laden:',
    format_item = function(f)
      local meta, list = M.parse_list(table.concat(vim.fn.readfile(f, '', 1), '\n'))
      local n = #select(2, M.parse_list(table.concat(vim.fn.readfile(f), '\n')))
      return string.format('%s  %-40s  %d Stellen  (%s)', os.date('%d.%m. %H:%M', vim.fn.getftime(f)),
        (meta and meta.thema) or '-', n, vim.fn.fnamemodify(f, ':t'))
    end,
  }, function(f) if f then M.load_file(f, { cleanup = true }) end end)
end

-- Fuer den Starter ~/bin/nvc: frische Sitzung in der Lane, danach die Stellen aus der Zwischenablage laden.
function M.on_start()
  vim.defer_fn(function()
    local f = M.dir() .. '/aktuell.qf'
    local age = os.time() - vim.fn.getftime(f)
    if vim.fn.filereadable(f) == 1 and age < 8 * 3600 then
      M.load_file(f)
    else
      M.jump(nil, { quiet = true })
    end
  end, 300)
end

return M
