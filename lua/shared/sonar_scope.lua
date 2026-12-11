-- lua/shared/sonar_scope.lua
-- Sonar lokal so, wie die Pipeline es meldet. EINE Definition von Umfang, Quellen und Filter fuer:
--   <leader>sDS / <leader>sDA  (interaktiv, Picker)
--   sonar_harvest.ps1          (headless -> <leader>sDr, /_sonar, /_TDD_polish)
--   <leader>sDP                (Server-Wahrheit des eigenen PRs)
--
-- Gemessen gegen die Gold-Liste von PR 340 (30.10.2026, 4 BE + 3 FE Funde laut Server-API):
--   * Sonar-Regeln stimmen nur mit den Analyzer-Jars VOM SERVER. Die Mason-Jars sind aelter und melden
--     anderes (FE: 0 von 3 S5906, dafuer 8 S7781/S2004, die der Server im ganzen FE nicht meldet).
--   * Roslyn-Regeln (beim Server "external_roslyn") stimmen nur aus dem ErrorLog eines dotnet build mit
--     dem SDK der Pipeline (10.0.302 / Roslyn 5.6): CA1825 kommt erst damit. OmniSharp meldet dagegen
--     zusaetzlich IDE0305 & Co., die nie im Build landen.
--   * dotnet waehlt das SDK nach dem ARBEITSORDNER (global.json), nicht nach dem Projekt. Darum baut dieses
--     Modul aus einem eigenen Ordner mit eigener global.json -- wie die Pipeline, die trotz
--     Sources/Backend/global.json (8.0.100) mit SDK 10 baut.
--
-- Klassen stehen im source-Feld, damit das 7-Feld-Format des Harvests gleich bleibt:
--   GATE  = source 'sonarqube' (SonarLint, Server-Profil) oder 'roslyn-build' (Build-ErrorLog)
--   EXTRA = alles Uebrige aus der Sitzung (OmniSharp-Hints, ts_ls, ...)
-- Ebene: 'hunks' = nur eigene geaenderte Zeilen (Standard), 'datei' = ganze geaenderte Datei.

local M = {}

M.PIPELINE_SDK = '10.0.302' -- SDK der Pipeline (Nighty 5375, Image sonar-dfv-dotnet:latest)
M.SERVER_PLUGINS = { 'csharpenterprise', 'javascript', 'web' }

-- Sonar-Projekte je vim.g.project_name. server_prefix = Pfad auf dem Server, dir = Pfad im Repo.
-- sources = was der Scanner der Pipeline ueberhaupt analysiert (relativ zu dir). Gemessen 30.10. per
-- api/components/tree: FE kennt nur apps/app-standalone und style -- libs/ (u.a. der generierte
-- api-client) wird gar nicht gescannt, meldet lokal aber Funde (S4165/S1128 ...).
M.PROJECTS = {
  DCSRE = {
    { part = 'Backend', key = 'DCSRE_Backend', server_prefix = 'backend/', dir = 'Sources/Backend/' },
    { part = 'Frontend', key = 'DCSRE_Frontend', server_prefix = '', dir = 'Sources/Frontend/',
      sources = { 'apps/app-standalone/', 'style/' } },
  },
}

-- Dateitypen, die der Frontend-SonarLint-Client analysiert (javascript-Plugin + web-Plugin).
-- htmlangular: so erkennt nvim Angular-Templates (*.component.html) -- ohne den Eintrag blieben sie
-- unanalysiert (gemessen: 2 von 52 Dateien). SonarLint bekommt dafuer die languageId 'html'.
M.FE_FILETYPES = { 'typescript', 'javascript', 'html', 'htmlangular', 'css', 'scss' }
local FE_EXTS = { ts = true, js = true, html = true, css = true, scss = true }
local SEV = { [1] = 'ERROR', [2] = 'WARN', [3] = 'INFO', [4] = 'HINT' }

function M.part(part, name)
  for _, p in ipairs(M.PROJECTS[name or vim.g.project_name] or {}) do
    if p.part == part then return p end
  end
end

function M.klass(source)
  local s = tostring(source or ''):lower()
  if s == 'roslyn-build' or s:find('sonar', 1, true) then return 'GATE' end
  return 'EXTRA'
end

-- Windows-Pfade case-insensitiv vergleichen (Buffer melden mal c:\, mal C:\). 8.3-Kurznamen
-- (C:\Users\ADMINI~1\..., typisch aus $env:TEMP) werden lang aufgeloest: OmniSharp und der ErrorLog
-- melden immer lange Pfade (gemessen 30.10.: sonst 0 Roslyn-Funde und OmniSharp "nie gemeldet").
local real_cache = {}
local function normp(p)
  local full = vim.fn.fnamemodify(p, ':p')
  local real = real_cache[full]
  if not real then
    real = vim.uv.fs_realpath(full) or full
    real_cache[full] = real
  end
  return (real:lower():gsub('/', '\\'))
end
M.normp = normp

-- ---------------------------------------------------------------------------------------------
-- Sonar-REST (nur lesend). Token geht per stdin als curl-Config (-K -) -- nie in argv/Config.
-- ---------------------------------------------------------------------------------------------
local function env()
  local url, token = vim.env.SONARQUBE_URL, vim.env.SONARQUBE_TOKEN
  if not url or url == '' or not token or token == '' then return nil end
  return (url:gsub('/+$', '')), token
end

function M.has_env()
  return env() ~= nil
end

local function curl(args, token)
  return vim.list_extend({ 'curl', '-sS', '-f', '-K', '-' }, args), { stdin = 'user = "' .. token .. ':"\n', text = true }
end

local function decode(res)
  if res.code ~= 0 then return nil, 'curl ' .. res.code .. ': ' .. vim.trim(res.stderr or '') end
  local okj, data = pcall(vim.json.decode, res.stdout or '')
  if not okj or type(data) ~= 'table' then return nil, 'Antwort ist kein JSON' end
  return data
end

-- Synchron (nur fuer Tastendruck-Aktionen wie sDP). Ohne VPN nach spaetestens 15 s Fehler statt Haenger.
function M.api_get(path)
  local url, token = env()
  if not url then return nil, 'SONARQUBE_URL/SONARQUBE_TOKEN fehlen (PowerShell-$PROFILE)' end
  local cmd, o = curl({ '--connect-timeout', '5', '--max-time', '15', url .. path }, token)
  local ok, res = pcall(function() return vim.system(cmd, o):wait(20000) end)
  if not ok then return nil, tostring(res) end
  return decode(res)
end

-- Asynchron (Start-Abgleich, Sammeln): blockiert nie die Oberflaeche. cb(data|nil, err) im Main-Loop.
function M.api_get_async(path, cb)
  local url, token = env()
  if not url then return cb(nil, 'SONARQUBE_URL/SONARQUBE_TOKEN fehlen (PowerShell-$PROFILE)') end
  local cmd, o = curl({ '--connect-timeout', '5', '--max-time', '15', url .. path }, token)
  vim.system(cmd, o, vim.schedule_wrap(function(res) cb(decode(res)) end))
end

-- ---------------------------------------------------------------------------------------------
-- Analyzer-Jars vom Server (statt Mason). Ablage: stdpath('data')/sonar-server-analyzers/<key>-<ver>.jar,
-- current.json merkt die aktive Version je key (Versionen sind nicht lexikographisch sortierbar).
-- ---------------------------------------------------------------------------------------------
local function plugin_dir()
  return vim.fn.stdpath('data') .. '/sonar-server-analyzers'
end

local function norm_version(v)
  return (tostring(v or ''):gsub('%s*%(build%s*(%d+)%)', '.%1'):gsub('[^%w%.%-]', '_'))
end

local function read_current()
  local f = plugin_dir() .. '/current.json'
  if vim.fn.filereadable(f) == 0 then return {} end
  local ok, d = pcall(vim.json.decode, table.concat(vim.fn.readfile(f), '\n'))
  return (ok and type(d) == 'table') and d or {}
end

-- -> { key = { path = ..., version = ... } } fuer die lokal vorliegenden Server-Analyzer
function M.local_plugins()
  local out = {}
  for key, ver in pairs(read_current()) do
    local p = plugin_dir() .. '/' .. key .. '-' .. ver .. '.jar'
    if vim.fn.filereadable(p) == 1 then out[key] = { path = p, version = ver } end
  end
  return out
end

-- Mit welchen Analyzern die laufenden SonarLint-Clients gestartet wurden (setzt core.lua beim Start).
M.started_with = {}

-- Server-Versionen holen, fehlende/abweichende Jars nachladen (Download async, ~130 MB beim ersten Mal).
-- on_done({ ok, err, server = {key=ver}, changed = {key...} }) laeuft im Main-Loop.
function M.sync_plugins(on_done)
  on_done = on_done or function() end
  M.api_get_async('/api/plugins/installed', function(data, err)
    if not data then return on_done({ ok = false, err = err }) end
    M.download_plugins(data, on_done)
  end)
end

local downloading = false
function M.download_plugins(data, on_done)
  if downloading then return on_done({ ok = true, changed = {}, busy = true }) end
  local done_cb = on_done
  on_done = function(st)
    downloading = false
    done_cb(st)
  end
  downloading = true
  local server = {}
  for _, p in ipairs(data.plugins or {}) do server[p.key] = norm_version(p.version) end
  local cur, todo = read_current(), {}
  for _, key in ipairs(M.SERVER_PLUGINS) do
    local jar = plugin_dir() .. '/' .. key .. '-' .. tostring(server[key]) .. '.jar'
    if server[key] and (cur[key] ~= server[key] or vim.fn.filereadable(jar) == 0) then table.insert(todo, key) end
  end
  if #todo == 0 then return on_done({ ok = true, server = server, changed = {} }) end
  vim.fn.mkdir(plugin_dir(), 'p')
  local url, token = env()
  local changed, failed, i = {}, {}, 0
  local function next_one()
    i = i + 1
    local key = todo[i]
    if not key then
      for _, k in ipairs(changed) do cur[k] = server[k] end
      vim.fn.writefile({ vim.json.encode(cur) }, plugin_dir() .. '/current.json')
      return on_done({ ok = #failed == 0, err = #failed > 0 and ('Download fehlgeschlagen: ' .. table.concat(failed, ', ')) or nil,
        server = server, changed = changed })
    end
    local final = plugin_dir() .. '/' .. key .. '-' .. server[key] .. '.jar'
    local tmp = final .. '.part'
    local cmd, o = curl({ '--connect-timeout', '5', '--max-time', '900', '-o', tmp, url .. '/api/plugins/download?plugin=' .. key }, token)
    vim.system(cmd, o, vim.schedule_wrap(function(res)
      if res.code == 0 and vim.fn.getfsize(tmp) > 0 then
        vim.fn.delete(final)
        vim.fn.rename(tmp, final)
        table.insert(changed, key)
      else
        vim.fn.delete(tmp)
        table.insert(failed, key)
      end
      next_one()
    end))
  end
  next_one()
end

-- Laufende Clients gegen Server-Versionen. -> nil (passt) oder Text der Abweichung
function M.drift_text(server)
  local d = {}
  for key, ver in pairs(M.started_with) do
    if server and server[key] and server[key] ~= ver then table.insert(d, key .. ' ' .. ver .. ' -> ' .. server[key]) end
  end
  return #d > 0 and table.concat(d, ', ') or nil
end

-- ---------------------------------------------------------------------------------------------
-- Umfang: Branch-Aenderungen vs Merge-Base MIT uncommittet/staged UND untracked.
-- ---------------------------------------------------------------------------------------------
local function git(root, args)
  local res = vim.system(vim.list_extend({ 'git', '-C', root }, args), { text = true }):wait()
  if res.code ~= 0 then return nil, vim.trim((res.stderr or '') .. (res.stdout or '')) end
  return vim.split(res.stdout or '', '\n', { trimempty = true })
end

-- opts.scope_filter: Substring fuer .cs-Pfade (Standard 'Backend', wie bisher im Harvest).
-- -> { files = { {rel, abs, kind = 'cs'|'fe', untracked} }, mb, base } | nil, fehlertext
function M.scope(root, opts)
  opts = opts or {}
  local filter = opts.scope_filter or 'Backend'
  local base = vim.g.project_git_base or 'origin/develop'
  local mb, err = git(root, { 'merge-base', base, 'HEAD' })
  if not mb or not mb[1] then return nil, 'git merge-base ' .. base .. ' HEAD: ' .. tostring(err) end
  mb = mb[1]
  -- Arbeitsbaum vs Merge-Base = committet + staged + unstaged in einem Aufruf
  local tracked = git(root, { 'diff', '--name-only', '--no-renames', mb }) or {}
  local untracked = git(root, { 'ls-files', '-o', '--exclude-standard' }) or {}
  local fe = M.part('Frontend')
  local files, seen = {}, {}
  local function add(rel, is_untracked)
    rel = rel:gsub('\\', '/')
    if seen[rel] then return end
    local ext = (rel:match('%.(%w+)$') or ''):lower()
    local kind
    if ext == 'cs' and rel:find(filter, 1, true) then
      kind = 'cs'
    elseif fe and FE_EXTS[ext] and vim.startswith(rel, fe.dir) then
      for _, s in ipairs(fe.sources or { '' }) do
        if vim.startswith(rel, fe.dir .. s) then kind = 'fe' end
      end
    end
    if not kind then return end
    local abs = vim.fn.fnamemodify(root .. '/' .. rel, ':p')
    if vim.fn.filereadable(abs) == 0 then return end -- geloeschte Dateien
    seen[rel] = true
    table.insert(files, { rel = rel, abs = abs, kind = kind, untracked = is_untracked })
  end
  for _, r in ipairs(tracked) do add(r, false) end
  for _, r in ipairs(untracked) do add(r, true) end
  return { files = files, mb = mb, base = base }
end

-- Geaenderte Zeilen je rel vs Merge-Base (Arbeitsbaum): { [rel] = { {von, bis}, ... } }
function M.changed_lines(root, mb, rels)
  local res = {}
  if #rels == 0 then return res end
  local out = git(root, vim.list_extend({ 'diff', '-U0', '--no-color', '--no-ext-diff', '--no-renames', mb, '--' }, rels)) or {}
  local cur
  for _, l in ipairs(out) do
    local p = l:match('^%+%+%+ b/(.+)$')
    if p then
      cur = p
      res[cur] = res[cur] or {}
    elseif l:match('^%+%+%+ ') then
      cur = nil
    elseif cur then
      local s, n = l:match('^@@ %-[%d,]+ %+(%d+),?(%d*) @@')
      if s then
        s, n = tonumber(s), (n == '' and 1 or tonumber(n))
        if n > 0 then table.insert(res[cur], { s, s + n - 1 }) end
      end
    end
  end
  return res
end

-- ---------------------------------------------------------------------------------------------
-- Roslyn aus dem Build: je Projekt ein ErrorLog (SARIF), gebaut mit dem Pipeline-SDK in einen eigenen
-- Ordner (--artifacts-path). bin/obj der Lane bleiben unberuehrt -- ein laufendes rbw stoert nicht.
-- ---------------------------------------------------------------------------------------------
-- vim.fs.find statt glob(): glob() findet in Pfaden mit 8.3-Kurznamen (ADMINI~1) nichts (gemessen 30.10.)
local function nearest_csproj(abs)
  return vim.fs.find(function(name) return name:match('%.csproj$') ~= nil end,
    { path = vim.fs.dirname((abs:gsub('\\', '/'))), upward = true, type = 'file', limit = 1 })[1]
end

function M.artifacts_dir(root, sdk)
  local r = root:gsub('\\', '/'):gsub('/+$', '')
  local name = vim.fs.basename(r):gsub('[^%w%-_]', '_')
  return vim.fn.stdpath('data') .. '/sb/' .. name .. '-' .. vim.fn.sha256(normp(root)):sub(1, 8) .. '/' .. sdk
end

local function uri_to_path(u)
  u = tostring(u or ''):gsub('^file:///', '')
  return (u:gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end))
end

local LEVEL = { error = 'ERROR', warning = 'WARN', note = 'INFO' }

-- SARIF v1 (Roslyn-Standard) und v2 lesen. Unterdrueckte Funde (pragma/SuppressMessage) zaehlen nicht.
-- S-Regeln aus dem NuGet-SonarAnalyzer bleiben draussen: die liefert SonarLint nach dem Server-Profil.
local function read_sarif(path, by_file, info)
  if vim.fn.filereadable(path) == 0 then return false end
  local ok, j = pcall(vim.json.decode, table.concat(vim.fn.readfile(path), '\n'))
  if not ok or type(j) ~= 'table' then return false end
  for _, run in ipairs(j.runs or {}) do
    local tool = type(run.tool) == 'table' and run.tool or {}
    info.compiler = info.compiler or tool.fileVersion or tool.version or (type(tool.driver) == 'table' and tool.driver.version) or nil
    for _, r in ipairs(run.results or {}) do
      local sup = (type(r.suppressionStates) == 'table' and #r.suppressionStates > 0)
        or (type(r.suppressions) == 'table' and #r.suppressions > 0)
      local lvl = LEVEL[type(r.level) == 'string' and r.level or 'warning']
      local code = tostring(r.ruleId or '?')
      local loc = type(r.locations) == 'table' and r.locations[1] or nil
      if lvl and not sup and loc and not code:match('^S%d+$') then
        local file, region
        if type(loc.resultFile) == 'table' then
          file, region = loc.resultFile.uri, loc.resultFile.region
        elseif type(loc.physicalLocation) == 'table' then
          local pl = loc.physicalLocation
          file, region = type(pl.artifactLocation) == 'table' and pl.artifactLocation.uri or nil, pl.region
        end
        if file and type(region) == 'table' then
          local key = normp(uri_to_path(file))
          local msg = r.message
          if type(msg) == 'table' then msg = msg.text end
          by_file[key] = by_file[key] or {}
          table.insert(by_file[key], {
            lnum = region.startLine or 1, col = region.startColumn or 1, severity = lvl, code = code,
            message = tostring(msg or ''),
          })
        end
      end
    end
  end
  return true
end

-- on_done({ ok, err, compiler, sdk, by_file = { [normp(abs)] = {...} }, projects, failed = {...}, dir })
function M.roslyn_build(root, cs_files, on_done)
  local order, seen = {}, {}
  for _, f in ipairs(cs_files) do
    local p = nearest_csproj(f.abs)
    if p and not seen[p] then
      seen[p] = true
      table.insert(order, p)
    end
  end
  local sdk = vim.g.sonar_pipeline_sdk or M.PIPELINE_SDK
  if #order == 0 then return on_done({ ok = true, by_file = {}, projects = 0, failed = {}, sdk = sdk }) end
  local A = M.artifacts_dir(root, sdk)
  vim.fn.mkdir(A .. '/sarif', 'p')
  vim.fn.writefile({ vim.json.encode({ sdk = { version = sdk, rollForward = 'latestPatch', allowPrerelease = false } }) }, A .. '/global.json')
  local sarif_dir = (A .. '/sarif'):gsub('/', '\\')
  vim.fn.writefile({
    '<Project>',
    '  <!-- Von sonar_scope.lua eingehaengt: jedes Projekt schreibt seinen eigenen Roslyn-ErrorLog (SARIF). -->',
    '  <PropertyGroup>',
    '    <ErrorLog>' .. sarif_dir .. '\\$(MSBuildProjectName).sarif</ErrorLog>',
    '  </PropertyGroup>',
    '</Project>',
  }, A .. '/errorlog.targets')
  local function sarif_of(proj) return A .. '/sarif/' .. vim.fn.fnamemodify(proj, ':t:r') .. '.sarif' end
  local before = {}
  for _, p in ipairs(order) do before[p] = vim.fn.getftime(sarif_of(p)) end
  local failed, i = {}, 0
  local function finish()
    local by_file, info = {}, {}
    for _, p in ipairs(order) do read_sarif(sarif_of(p), by_file, info) end
    on_done({
      ok = #failed == 0, err = #failed > 0 and ('Build ohne ErrorLog: ' .. table.concat(failed, '; ')) or nil,
      compiler = info.compiler, sdk = sdk, by_file = by_file, projects = #order, failed = failed, dir = A,
    })
  end
  local function step()
    i = i + 1
    local proj = order[i]
    if not proj then return finish() end
    -- cwd = A: dort liegt die global.json mit dem Pipeline-SDK (die des Repos greift so nicht)
    vim.system({ 'dotnet', 'build', proj, '-c', 'Release', '--artifacts-path', A, '-nologo', '-v:q',
      '-p:CustomBeforeMicrosoftCommonTargets=' .. A .. '/errorlog.targets' }, { cwd = A, text = true },
      vim.schedule_wrap(function(res)
        local now = vim.fn.getftime(sarif_of(proj))
        -- Fehlschlag ohne frischen ErrorLog = Roslyn-Teil fehlt fuer dieses Projekt (nie still "0 Funde").
        -- Erfolgreich ohne neue Datei = inkrementell uebersprungen, der vorhandene ErrorLog gilt weiter.
        if now < 0 or (res.code ~= 0 and now == before[proj]) then
          local tail = vim.split(vim.trim((res.stdout or '') .. '\n' .. (res.stderr or '')), '\n')
          table.insert(failed, vim.fn.fnamemodify(proj, ':t:r') .. ' (exit ' .. res.code .. ': ' .. (tail[#tail] or '') .. ')')
        end
        step()
      end))
  end
  step()
end

-- ---------------------------------------------------------------------------------------------
-- Wer hat fuer welche Datei schon Diagnostics geschickt (auch leere)? Nur so ist "SonarLint hat
-- analysiert, 0 Funde" von "noch nicht analysiert" zu unterscheiden.
-- ---------------------------------------------------------------------------------------------
M.published = {} -- [normp(pfad)] = { [client_name] = true }
local hooked = false
function M.hook_publish()
  if hooked then return end
  hooked = true
  local orig = vim.lsp.handlers['textDocument/publishDiagnostics']
  vim.lsp.handlers['textDocument/publishDiagnostics'] = function(err, result, ctx, config)
    local client = ctx and vim.lsp.get_client_by_id(ctx.client_id)
    if client and type(result) == 'table' and result.uri then
      local ok, path = pcall(vim.uri_to_fname, result.uri)
      if ok then
        local k = normp(path)
        M.published[k] = M.published[k] or {}
        M.published[k][client.name] = true
      end
    end
    return orig(err, result, ctx, config)
  end
end

local function count_diags(files)
  local n = 0
  for _, f in ipairs(files) do
    local b = vim.fn.bufnr(f.abs)
    if b > 0 then n = n + #vim.diagnostic.get(b) end
  end
  return n
end

-- ---------------------------------------------------------------------------------------------
-- Sammeln: Umfang -> Build (async) + SonarLint (Buffer laden, warten) -> Rohliste.
-- opts: root, mode ('gate'|'all'), scope_filter, timeout (s), on_progress(text)
-- on_done(res): res = { ok, err, err_code, root, files, mb, base, items_raw, roslyn, sonar, plugins, drift }
-- ---------------------------------------------------------------------------------------------
function M.collect(opts, on_done)
  M.hook_publish()
  -- root bleibt in der Form, in der er kommt: die SonarLint-Clients haengen an der Projekt-Root der
  -- nvim-Erkennung, Buffer in anderer Schreibweise fielen aus dem Connected Mode (gemessen 30.10.).
  -- Abgeglichen wird ueber normp.
  local root = opts.root
  local timeout = opts.timeout or 300
  local progress = opts.on_progress or function() end
  local sc, err = M.scope(root, opts)
  if not sc then return on_done({ ok = false, err = err, err_code = 3 }) end
  local res = { ok = true, root = root, files = sc.files, mb = sc.mb, base = sc.base, items_raw = {} }
  if #sc.files == 0 then return on_done(res) end
  if not env() then
    return on_done({ ok = false, err_code = 3, err = 'SONARQUBE_TOKEN/SONARQUBE_URL fehlen (auch nach Profil-Load)' })
  end

  -- Analyzer-Abgleich mit dem Server (Hinweis BDPlanner: sonst driftet es still auseinander).
  -- Die Drift-Pruefung wartet mit, ein evtl. Download laeuft danach im Hintergrund weiter.
  local plugins_checked = false
  M.api_get_async('/api/plugins/installed', function(data, perr)
    plugins_checked = true
    if not data then
      res.drift = 'Server-Versionen nicht lesbar (' .. tostring(perr) .. ')'
      return
    end
    local server = {}
    for _, p in ipairs(data.plugins or {}) do server[p.key] = norm_version(p.version) end
    res.drift = M.drift_text(server)
    M.download_plugins(data, function(st)
      if st.changed and #st.changed > 0 then
        vim.notify('Server-Analyzer aktualisiert: ' .. table.concat(st.changed, ', ')
          .. '\nGreift nach :LspRestart bzw. Neustart von nvim.', vim.log.levels.WARN, { title = 'Sonar lokal' })
      end
    end)
  end)

  local cs = vim.tbl_filter(function(f) return f.kind == 'cs' end, sc.files)
  local finished, roslyn_done = false, #cs == 0
  res.roslyn = { ok = true, by_file = {}, projects = 0, failed = {} }
  if #cs > 0 then
    progress(string.format('Build (SDK %s) fuer %d .cs-Dateien laeuft ...', vim.g.sonar_pipeline_sdk or M.PIPELINE_SDK, #cs))
    M.roslyn_build(root, cs, function(r)
      if finished then return end
      res.roslyn = r
      roslyn_done = true
    end)
  end

  -- SonarLint analysiert nur offene Buffer: Scope-Dateien laden (wie sDo), Ursprungs-Buffer zurueck
  local orig = vim.api.nvim_get_current_buf()
  for _, f in ipairs(sc.files) do pcall(vim.cmd, 'silent edit ' .. vim.fn.fnameescape(f.abs)) end
  if vim.api.nvim_buf_is_valid(orig) and vim.api.nvim_buf_get_name(orig) ~= '' then pcall(vim.api.nvim_set_current_buf, orig) end

  -- 'all' braucht auch die OmniSharp-Funde. OmniSharp meldet jede Datei, auch ohne Befund (leere Liste),
  -- aber schubweise ueber Minuten (gemessen PR 340: 38/40 nach 233 s, Plateaus bis 25 s) -- darum je
  -- .cs-Datei warten, nicht auf eine ruhige Gesamtzahl.
  local want_omni = opts.mode == 'all' and #cs > 0
  local start, last, stable, last_note = vim.uv.now(), -1, 0, 0
  -- Bleibt eine Datei ohne Analyse, steht die Zahl offener Dateien 60 s still: dann wird nicht laenger
  -- gewartet -- die Dateien stehen namentlich in der Meldung (kein stilles "sauber"). Fuer OmniSharp
  -- zaehlt das erst ab seiner ersten Meldung (Projekt-Load dauert kalt ~50 s).
  local last_pending, pending_since = -1, vim.uv.now()
  local last_omni, omni_since = -1, vim.uv.now()
  local timer = vim.uv.new_timer()
  timer:start(3000, 3000, vim.schedule_wrap(function()
    if finished then return end
    local sonar_up = #vim.lsp.get_clients({ name = 'sonarlint.nvim' }) > 0
    local pending, omni_seen, pending_files = 0, false, {}
    local omni_pending, omni_files = 0, {}
    for _, f in ipairs(sc.files) do
      local p = M.published[normp(f.abs)] or {}
      if not p['sonarlint.nvim'] then
        pending = pending + 1
        table.insert(pending_files, f.rel)
      end
      if p['omnisharp'] then
        omni_seen = true
      elseif f.kind == 'cs' then
        omni_pending = omni_pending + 1
        table.insert(omni_files, f.rel)
      end
    end
    if pending ~= last_pending then
      last_pending, pending_since = pending, vim.uv.now()
    end
    if omni_pending ~= last_omni then
      last_omni, omni_since = omni_pending, vim.uv.now()
    end
    -- SonarLint: Stillstand erst ab seiner ersten Meldung zaehlen. Seine gebuendelte OmniSharp-Instanz
    -- laedt die ganze Solution, bevor sie IRGENDETWAS meldet -- gemessen 03.12. LaneB (209 Dateien):
    -- nach 64 s noch 0/209, die 60-s-Regel brach ab und das Tor sah nur die Roslyn-Funde (S-Regeln fehlten).
    -- Ohne erste Meldung entscheidet allein opts.timeout.
    local sonar_seen = pending < #sc.files
    local stuck = sonar_seen and (vim.uv.now() - pending_since) / 1000 >= 60
    local omni_stuck = omni_seen and (vim.uv.now() - omni_since) / 1000 >= 60
    local n = count_diags(sc.files)
    if n == last then stable = stable + 1 else stable = 0 end
    last = n
    local el = (vim.uv.now() - start) / 1000
    if el - last_note >= 30 then
      last_note = el
      progress(string.format('%ds: SonarLint offen %d/%d%s, Build %s', el, pending, #sc.files,
        want_omni and string.format(', OmniSharp offen %d/%d', omni_pending, #cs) or '', roslyn_done and 'fertig' or 'laeuft'))
    end
    local done = sonar_up and roslyn_done and plugins_checked and (pending == 0 or stuck)
      and (not want_omni or ((omni_pending == 0 or omni_stuck) and stable >= 5))
    if done or el >= timeout then
      finished = true
      timer:stop()
      timer:close()
      if not roslyn_done then res.roslyn = { ok = false, err = 'Build-Timeout nach ' .. timeout .. 's', by_file = {}, failed = {} } end
      res.sonar = { attached = sonar_up, pending = pending, total = #sc.files, omni_seen = omni_seen,
        elapsed = math.floor(el), pending_files = pending_files,
        omni_pending = want_omni and omni_pending or 0, omni_files = want_omni and omni_files or {}, omni_total = #cs }
      local by_file = res.roslyn.by_file or {}
      for _, f in ipairs(sc.files) do
        for _, d in ipairs(by_file[normp(f.abs)] or {}) do
          table.insert(res.items_raw, { rel = f.rel, abs = f.abs, lnum = d.lnum, col = d.col, severity = d.severity,
            source = 'roslyn-build', code = d.code, message = d.message })
        end
        local b = vim.fn.bufnr(f.abs)
        if b > 0 then
          for _, d in ipairs(vim.diagnostic.get(b)) do
            table.insert(res.items_raw, { rel = f.rel, abs = f.abs, bufnr = b, lnum = d.lnum + 1, col = d.col + 1,
              severity = SEV[d.severity] or 'HINT', source = tostring(d.source or '?'), code = tostring(d.code or '?'),
              message = tostring(d.message or '') })
          end
        end
      end
      on_done(res)
    end
  end))
end

-- Filtern: mode 'gate'|'all', level 'hunks'|'datei'. Doppel (Build-Fund + gleicher OmniSharp-Fund) faellt weg.
function M.filter(res, mode, level)
  if level == 'hunks' and not res.lines then
    local rels = {}
    for _, f in ipairs(res.files) do
      if not f.untracked then table.insert(rels, f.rel) end
    end
    res.lines = M.changed_lines(res.root, res.mb, rels)
  end
  local untracked = {}
  for _, f in ipairs(res.files) do
    if f.untracked then untracked[f.rel] = true end
  end
  local roslyn = {}
  for _, it in ipairs(res.items_raw) do
    if it.source == 'roslyn-build' then roslyn[it.rel .. '|' .. it.lnum .. '|' .. it.code] = true end
  end
  local out, seen = {}, {}
  for _, it in ipairs(res.items_raw) do
    local k = M.klass(it.source)
    local keep = (mode ~= 'gate' or k == 'GATE')
      and not (k == 'EXTRA' and roslyn[it.rel .. '|' .. it.lnum .. '|' .. it.code])
    if keep and level == 'hunks' and not untracked[it.rel] then
      keep = false
      for _, r in ipairs(res.lines[it.rel] or {}) do
        if it.lnum >= r[1] and it.lnum <= r[2] then
          keep = true
          break
        end
      end
    end
    local key = table.concat({ it.rel, it.lnum, it.col, it.code, it.message }, '|')
    if keep and not seen[key] then
      seen[key] = true
      it.klass = k
      table.insert(out, it)
    end
  end
  table.sort(out, function(a, b)
    if a.rel ~= b.rel then return a.rel < b.rel end
    return a.lnum < b.lnum
  end)
  return out
end

-- Kopfzeile fuer Picker/Harvest: was lief, womit, und ob etwas fehlt
function M.status(res, mode, level, items)
  local gate, extra = 0, 0
  for _, it in ipairs(items) do
    if it.klass == 'GATE' then gate = gate + 1 else extra = extra + 1 end
  end
  local r, s = res.roslyn or {}, res.sonar or {}
  local analyzers = {}
  for key, v in pairs(M.started_with) do table.insert(analyzers, key .. '=' .. v) end
  table.sort(analyzers)
  local missing = {}
  local function names(rels, n)
    local t = vim.tbl_map(function(rel) return vim.fn.fnamemodify(rel, ':t') end, vim.list_slice(rels or {}, 1, 5))
    return table.concat(t, ', ') .. (n > 5 and ', ...' or '')
  end
  if not r.ok then table.insert(missing, 'Roslyn: ' .. tostring(r.err)) end
  if s.pending and s.pending > 0 then
    table.insert(missing, 'SonarLint: ' .. s.pending .. '/' .. s.total .. ' Dateien nicht analysiert (' .. names(s.pending_files, s.pending) .. ')')
  end
  if s.omni_pending and s.omni_pending > 0 then
    table.insert(missing, 'OmniSharp (nur EXTRA): ' .. s.omni_pending .. '/' .. s.omni_total .. ' Dateien nicht analysiert ('
      .. names(s.omni_files, s.omni_pending) .. ')')
  end
  if res.drift then table.insert(missing, 'Analyzer veraltet: ' .. res.drift .. ' (:LspRestart)') end
  return {
    gate = gate, extra = extra, missing = missing,
    roslyn = r.ok and ((r.compiler or 'kein .cs') .. (r.sdk and (' SDK ' .. r.sdk) or '')) or 'FEHLT',
    analyzers = #analyzers > 0 and table.concat(analyzers, ',') or 'unbekannt',
    line = string.format('mode=%s level=%s gate=%d extra=%d dateien=%d', mode, level, gate, extra, #res.files),
  }
end

-- ---------------------------------------------------------------------------------------------
-- Interaktiv: <leader>sDS (gate) / <leader>sDA (all). <C-t> im Picker = Hunks <-> Datei.
-- ---------------------------------------------------------------------------------------------
function M.show(res, mode, level)
  local items = M.filter(res, mode, level)
  local st = M.status(res, mode, level, items)
  local head = string.format('Sonar lokal %s/%s: %d GATE, %d EXTRA in %d Dateien | Roslyn %s',
    mode == 'gate' and 'GATE' or 'ALLES', level, st.gate, st.extra, #res.files, st.roslyn)
  if #st.missing > 0 then
    vim.notify(head .. '\nUNVOLLSTAENDIG:\n  ' .. table.concat(st.missing, '\n  '), vim.log.levels.WARN, { title = 'Sonar lokal', timeout = 15000 })
  end
  if #items == 0 then
    vim.notify(head .. (#st.missing > 0 and '\n0 Funde -- aber UNVOLLSTAENDIG, kein "sauber"!' or '\n0 Funde: sauber.'),
      #st.missing > 0 and vim.log.levels.WARN or vim.log.levels.INFO, { title = 'Sonar lokal' })
    return
  end
  local qf = {}
  for _, it in ipairs(items) do
    table.insert(qf, {
      bufnr = it.bufnr or vim.fn.bufadd(it.abs), filename = vim.fn.fnamemodify(it.abs, ':.'), lnum = it.lnum, col = it.col,
      text = (mode == 'all' and ('[' .. it.klass .. '] ') or '') .. vim.trim((it.message:gsub('\n', ' ')))
        .. ' [' .. tostring(it.code) .. ' ' .. it.source .. ']',
      type = it.severity,
    })
  end
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local make_entry = require('telescope.make_entry')
  local actions = require('telescope.actions')
  pickers.new({}, {
    prompt_title = head .. (#st.missing > 0 and ' | UNVOLLSTAENDIG' or '') .. ' | <C-t> ' .. (level == 'hunks' and 'ganze Dateien' or 'nur Hunks'),
    finder = finders.new_table({ results = qf, entry_maker = make_entry.gen_from_diagnostics({}) }),
    previewer = conf.qflist_previewer({}),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr, map)
      local function toggle()
        actions.close(prompt_bufnr)
        local other = level == 'hunks' and 'datei' or 'hunks'
        vim.g.sonar_scope_level = other
        M.show(res, mode, other)
      end
      map('i', '<C-t>', toggle)
      map('n', '<C-t>', toggle)
      return true
    end,
  }):find()
end

-- Zustand des letzten/laufenden Laufs (fuer <leader>sDSm). Ein Lauf je Neovim, gilt fuer sDS, sDA und sDSr.
M.run_state = nil

local function hms(ms)
  local s = math.floor(ms / 1000)
  return string.format('%d:%02d', math.floor(s / 60), s % 60)
end

-- opts.silent: kein Picker am Ende, nur eine kurze Meldung (sDSr). Das Ergebnis zeigt sDSm.
function M.pick(mode, opts)
  opts = opts or {}
  if vim.fn.has('win32') == 0 then
    return vim.notify('Sonar lokal nur im Windows-Neovim (Token aus $PROFILE, SDK ' .. M.PIPELINE_SDK .. ')',
      vim.log.levels.WARN, { title = 'Sonar lokal' })
  end
  if M.run_state and M.run_state.running then
    return vim.notify('Sonar lokal laeuft schon (seit ' .. hms(vim.uv.now() - M.run_state.started) .. ').\n<leader>sDSm zeigt den Stand.',
      vim.log.levels.WARN, { title = 'Sonar lokal' })
  end
  local root = vim.g.project_root_windows or vim.fn.getcwd()
  local level = vim.g.sonar_scope_level or 'hunks'
  local st = { running = true, mode = mode, root = root, started = vim.uv.now(), started_clock = os.date('%H:%M:%S'),
    progress = {}, silent = opts.silent }
  M.run_state = st
  local function log(t) table.insert(st.progress, os.date('%H:%M:%S') .. '  ' .. t) end
  log('gestartet (' .. (mode == 'gate' and 'GATE' or 'ALLES') .. ')')
  vim.notify(string.format('Sonar lokal (%s): Umfang ermitteln, Build + SonarLint laufen im Hintergrund.\n'
    .. 'Erster Lauf je Lane ~1-2 Min, danach schneller. Du kannst weiterarbeiten.\n<leader>sDSm = Stand/Ergebnis ansehen.',
    mode == 'gate' and 'GATE' or 'ALLES'), vim.log.levels.INFO, { title = 'Sonar lokal' })
  M.collect({ root = root, mode = mode, timeout = 300,
    on_progress = function(t)
      log(t)
      if not opts.silent then vim.notify(t, vim.log.levels.INFO, { title = 'Sonar lokal' }) end
    end,
  }, function(res)
    st.running = false
    st.finished = vim.uv.now()
    st.finished_clock = os.date('%H:%M:%S')
    st.res = res
    if not res.ok then
      st.err = tostring(res.err)
      log('FEHLER: ' .. st.err)
      return vim.notify('Sonar lokal: ' .. st.err, vim.log.levels.ERROR, { title = 'Sonar lokal' })
    end
    if #res.files == 0 then
      st.err = 'keine geaenderten Dateien vs ' .. tostring(res.base) .. ' (inkl. uncommittet/untracked)'
      log(st.err)
      return vim.notify('Sonar lokal: ' .. st.err, vim.log.levels.INFO, { title = 'Sonar lokal' })
    end
    M.last = res
    local items = M.filter(res, mode, level)
    local s = M.status(res, mode, level, items)
    log(string.format('fertig: %d GATE, %d EXTRA in %d Dateien%s', s.gate, s.extra, #res.files,
      #s.missing > 0 and ' -- UNVOLLSTAENDIG' or ''))
    if opts.silent then
      local clean = (#items == 0 and #s.missing == 0)
      vim.notify(string.format('Sonar lokal fertig: %s\n<leader>sDSm zeigt Details.',
        clean and '0 Funde, sauber.' or (#s.missing > 0 and 'UNVOLLSTAENDIG, ' or '') .. s.gate .. ' GATE, ' .. s.extra .. ' EXTRA'),
        clean and vim.log.levels.INFO or vim.log.levels.WARN, { title = 'Sonar lokal', timeout = 15000 })
    else
      M.show(res, mode, level)
    end
    if M.mon and M.mon.refresh then M.mon.refresh() end
  end)
end

-- ---------------------------------------------------------------------------------------------
-- <leader>sDSm: Monitor-Float fuer den letzten/laufenden Lauf (wie riAm). Aktualisiert sich alle 2 s,
-- solange der Lauf laeuft. <CR> auf einem Fund = hinspringen, sonst Picker; <C-t> Hunks <-> Datei;
-- r = neu starten (still); q/<Esc> = zu. Warum: Die Meldungen von sDS sind nach 15 s weg -- wer nicht
-- hingesehen hat, wusste nicht, ob "0 Funde: sauber" oder nichts kam. (2026-12-11)
-- ---------------------------------------------------------------------------------------------
M.mon = nil

function M.monitor()
  if M.mon and M.mon.win and vim.api.nvim_win_is_valid(M.mon.win) then
    vim.api.nvim_set_current_win(M.mon.win)
    return
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  local mon = { buf = buf, targets = {} }
  M.mon = mon

  local function render()
    local st = M.run_state
    local L, targets = {}, {}
    if not st then
      L = { ' Noch kein Lauf in dieser Neovim-Sitzung.', '', ' r = jetzt starten (GATE, still)   q = zu' }
    else
      local level = vim.g.sonar_scope_level or 'hunks'
      local head = st.running
        and string.format(' LAEUFT seit %s  (gestartet %s)', hms(vim.uv.now() - st.started), st.started_clock)
        or string.format(' FERTIG %s  (Dauer %s)', st.finished_clock or '?', hms((st.finished or st.started) - st.started))
      table.insert(L, head .. '   ' .. (st.mode == 'gate' and 'GATE' or 'ALLES') .. ' / ' .. level)
      table.insert(L, ' Lane: ' .. st.root)
      if st.res and st.res.ok and #st.res.files > 0 then
        local items = M.filter(st.res, st.mode, level)
        local s = M.status(st.res, st.mode, level, items)
        table.insert(L, '')
        if #items == 0 and #s.missing == 0 then
          table.insert(L, ' ERGEBNIS: 0 Funde -- sauber.')
        else
          table.insert(L, string.format(' ERGEBNIS: %d GATE, %d EXTRA in %d Dateien%s', s.gate, s.extra, #st.res.files,
            #s.missing > 0 and '   UNVOLLSTAENDIG (0 heisst dann NICHT sauber)' or ''))
        end
        table.insert(L, ' Roslyn: ' .. s.roslyn .. '   Analyzer: ' .. s.analyzers)
        for _, m in ipairs(s.missing) do table.insert(L, '   ! ' .. m) end
        if #items > 0 then
          table.insert(L, '')
          table.insert(L, ' Funde (<CR> springt hin):')
          for _, it in ipairs(items) do
            table.insert(L, string.format('   %s:%d  [%s] %s', vim.fn.fnamemodify(it.abs, ':t'), it.lnum or 0, tostring(it.code),
              vim.trim((tostring(it.message):gsub('\n', ' ')))))
            targets[#L] = it
          end
        end
      elseif st.err then
        table.insert(L, '')
        table.insert(L, ' ' .. st.err)
      end
      table.insert(L, '')
      table.insert(L, ' Verlauf:')
      for _, p in ipairs(st.progress) do table.insert(L, '   ' .. p) end
    end
    table.insert(L, '')
    table.insert(L, ' <CR> Fund/Picker   <C-t> Hunks<->Datei   r neu starten   q zu')
    mon.targets = targets
    if not vim.api.nvim_buf_is_valid(buf) then return end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, L)
    vim.bo[buf].modifiable = false
  end
  mon.refresh = vim.schedule_wrap(render)
  render()

  local w = math.min(math.floor(vim.o.columns * 0.85), 160)
  local h = math.min(math.floor(vim.o.lines * 0.7), 40)
  mon.win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor', width = w, height = h, row = math.floor((vim.o.lines - h) / 2), col = math.floor((vim.o.columns - w) / 2),
    style = 'minimal', border = 'rounded', title = ' Sonar lokal (sDSm) ', title_pos = 'center',
  })
  vim.wo[mon.win].wrap = false
  vim.wo[mon.win].cursorline = true

  local timer = vim.uv.new_timer()
  timer:start(2000, 2000, vim.schedule_wrap(function()
    if not vim.api.nvim_win_is_valid(mon.win) then
      timer:stop(); timer:close(); M.mon = nil
      return
    end
    if M.run_state and M.run_state.running then render() end
  end))

  local function close()
    if vim.api.nvim_win_is_valid(mon.win) then vim.api.nvim_win_close(mon.win, true) end
  end
  local o = { buffer = buf, nowait = true }
  vim.keymap.set('n', 'q', close, o)
  vim.keymap.set('n', '<Esc>', close, o)
  vim.keymap.set('n', '<CR>', function()
    local it = mon.targets[vim.api.nvim_win_get_cursor(0)[1]]
    local st = M.run_state
    if it then
      close()
      vim.cmd('edit ' .. vim.fn.fnameescape(it.abs))
      pcall(vim.api.nvim_win_set_cursor, 0, { it.lnum or 1, math.max((it.col or 1) - 1, 0) })
    elseif st and st.res and st.res.ok and #st.res.files > 0 then
      close()
      M.show(st.res, st.mode, vim.g.sonar_scope_level or 'hunks')
    end
  end, o)
  vim.keymap.set('n', '<C-t>', function()
    vim.g.sonar_scope_level = (vim.g.sonar_scope_level or 'hunks') == 'hunks' and 'datei' or 'hunks'
    render()
  end, o)
  vim.keymap.set('n', 'r', function()
    M.pick((M.run_state and M.run_state.mode) or 'gate', { silent = true })
    render()
  end, o)
end

-- ---------------------------------------------------------------------------------------------
-- <leader>sDP: die Server-Wahrheit des eigenen PRs (nach dem Nighty inkl. Duplikation/Coverage im Gate).
-- Rein lesend. Owner-Register der Ausnahmen wird als Label angezeigt, nicht gefiltert.
-- ---------------------------------------------------------------------------------------------
M.REGISTER = 'C:/Users/Administrator/Documents/DCS/DCSRE/_aussen/_sonar_regeln.md'

-- Regeln mit art: issue aus dem yaml-Block des Registers (bewusst minimal geparst: id/projekt/art/datei/label)
local function read_register()
  if vim.fn.filereadable(M.REGISTER) == 0 then return {} end
  local rules, cur, in_yaml = {}, nil, false
  for _, l in ipairs(vim.fn.readfile(M.REGISTER)) do
    if l:match('^```yaml') then
      in_yaml = true
    elseif l:match('^```') then
      in_yaml = false
    elseif in_yaml then
      local id = l:match('^%s*%-%s*id:%s*(%S+)')
      if id then
        cur = { id = id }
        table.insert(rules, cur)
      elseif cur then
        local k, v = l:match('^%s+(%w+):%s*"?(.-)"?%s*$')
        if k then cur[k] = v end
      end
    end
  end
  return vim.tbl_filter(function(r) return r.art == 'issue' end, rules)
end

local function glob_match(glob, path)
  local pat = '^' .. vim.pesc(glob):gsub('%%%*', '.*') .. '$'
  return path:match(pat) ~= nil
end

-- branch: optional (detached HEAD, z.B. Probe-Worktree); sonst der ausgecheckte Branch
function M.server_pr(branch)
  local root = vim.g.project_root_windows or vim.fn.getcwd()
  local parts = M.PROJECTS[vim.g.project_name]
  if not parts then return vim.notify('sDP: kein Sonar-Projekt fuer ' .. tostring(vim.g.project_name), vim.log.levels.WARN) end
  if not branch then
    local br = git(root, { 'rev-parse', '--abbrev-ref', 'HEAD' })
    branch = br and br[1]
  end
  if not branch or branch == 'HEAD' then return vim.notify('sDP: kein Branch ausgecheckt (detached HEAD)', vim.log.levels.WARN) end
  local rules = read_register()
  local qf, notes = {}, {}
  for _, part in ipairs(parts) do
    local prs, err = M.api_get('/api/project_pull_requests/list?project=' .. part.key)
    if not prs then return vim.notify('sDP: ' .. tostring(err), vim.log.levels.ERROR) end
    local pr
    for _, p in ipairs(prs.pullRequests or {}) do
      if p.branch == branch then pr = p end
    end
    if not pr then
      table.insert(notes, part.part .. ': kein PR-Lauf fuer ' .. branch)
    else
      local gate = M.api_get('/api/qualitygates/project_status?projectKey=' .. part.key .. '&pullRequest=' .. pr.key)
      local ps = gate and gate.projectStatus or {}
      local bad = {}
      for _, c in ipairs(ps.conditions or {}) do
        if c.status == 'ERROR' then table.insert(bad, c.metricKey .. '=' .. tostring(c.actualValue)) end
      end
      local analysed = pr.analysisDate and pr.analysisDate:sub(1, 16) or '?'
      table.insert(notes, string.format('%s PR %s: Gate %s%s (Analyse %s)', part.part, pr.key, tostring(ps.status or '?'),
        #bad > 0 and (' [' .. table.concat(bad, ', ') .. ']') or '', analysed))
      local issues, ierr = M.api_get('/api/issues/search?componentKeys=' .. part.key .. '&pullRequest=' .. pr.key
        .. '&resolved=false&ps=500')
      if not issues then return vim.notify('sDP: ' .. tostring(ierr), vim.log.levels.ERROR) end
      for _, it in ipairs(issues.issues or {}) do
        local spath = (it.component or ''):gsub('^[^:]+:', '')
        local rel = part.dir .. spath:gsub('^' .. vim.pesc(part.server_prefix), '')
        local label = ''
        for _, r in ipairs(rules) do
          local proj_ok = not r.projekt or (r.projekt == 'BE' and part.part == 'Backend') or (r.projekt == 'FE' and part.part == 'Frontend')
          if proj_ok and (not r.datei or glob_match(r.datei, spath)) then
            label = '[' .. tostring(r.label) .. '] '
            break
          end
        end
        local abs = root .. '\\' .. rel:gsub('/', '\\')
        table.insert(qf, {
          bufnr = vim.fn.bufadd(abs), lnum = it.line or 1, col = 1,
          type = (it.severity == 'BLOCKER' or it.severity == 'CRITICAL') and 'E' or (it.severity == 'INFO' and 'I' or 'W'),
          text = label .. tostring(it.message) .. ' [' .. tostring(it.rule) .. ' ' .. tostring(it.severity) .. ']',
        })
      end
    end
  end
  local title = 'Sonar-Server PR ' .. branch
  vim.fn.setqflist({}, ' ', { title = title, items = qf })
  vim.notify(string.format('%d Funde vom Server\n%s\n]q / [q = durchgehen, :copen = Liste', #qf, table.concat(notes, '\n')),
    #qf > 0 and vim.log.levels.WARN or vim.log.levels.INFO, { title = 'sDP', timeout = 15000 })
  if #qf > 0 then vim.cmd('copen') end
end

-- ---------------------------------------------------------------------------------------------
-- Headless fuer sonar_harvest.ps1. Format (7 Felder, unveraendert):
--   {relpfad}|{zeile}|{spalte}|{severity}|{source}|{code}|{message}
-- Erste Zeile: '# HARVEST sonar_attached=... ' (der Wrapper prueft genau das).
-- Exit: 0 ok (auch 0 Funde) | 2 Infra (SonarLint/Build) | 3 Voraussetzung (Env/Git)
-- ---------------------------------------------------------------------------------------------
function M.harvest_cli(a)
  -- flush: ohne landet die Zeile bei umgeleitetem stdout nicht mehr in der Datei, bevor nvim endet
  local function say(s)
    io.stdout:write(s .. '\n')
    io.stdout:flush()
  end
  local mode, level = a.mode or 'all', a.level or 'hunks'
  -- -Base des Wrappers (z.B. 'HEAD' = nur Arbeitsbaum, oder ein Commit) geht vor die Projekt-Basis
  if a.base and a.base ~= '' then vim.g.project_git_base = a.base end
  M.collect({ root = a.root, mode = mode, scope_filter = a.scope_filter, timeout = a.timeout or 300 }, function(res)
    if not res.ok then
      say('HARVEST_FAIL: ' .. tostring(res.err))
      return vim.cmd('cquit ' .. (res.err_code or 2))
    end
    if #res.files == 0 then
      vim.fn.writefile({}, a.out)
      say("HARVEST_OK: 0 dirty files im Scope '" .. (a.scope_filter or 'Backend') .. "' -- nichts zu analysieren")
      return vim.cmd('qa!')
    end
    local items = M.filter(res, mode, level)
    local st = M.status(res, mode, level, items)
    local s = res.sonar or {}
    local lines = {
      string.format('# HARVEST sonar_attached=%s elapsed=%ds diagnostics=%d %s roslyn=%s analyzer=%s sonar_offen=%d omni_offen=%d%s',
        tostring(s.attached), s.elapsed or 0, #items, st.line, st.roslyn:gsub('%s', '_'), st.analyzers, s.pending or 0, s.omni_pending or 0,
        res.drift and (' drift=' .. res.drift:gsub('%s', '')) or ''),
    }
    for _, it in ipairs(items) do
      table.insert(lines, string.format('%s|%d|%d|%s|%s|%s|%s', it.rel, it.lnum, it.col, it.severity, it.source,
        tostring(it.code), (it.message:gsub('[\r\n]', ' '))))
    end
    vim.fn.writefile(lines, a.out)
    if not (res.roslyn or {}).ok then
      say('HARVEST_FAIL: Roslyn-Teil fehlt -- ' .. tostring(res.roslyn.err))
      return vim.cmd('cquit 2')
    end
    say(string.format('HARVEST_OK: %d Findings (%s)', #items, st.line))
    vim.cmd('qa!')
  end)
end

return M
