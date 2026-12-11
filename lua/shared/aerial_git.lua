-- Aenderungs-Zeichen im aerial-Fenster (<leader>a), zwei Spalten je Klasse/Methode:
--   links  + » _ (gitsigns-Farben) = Hunks der geladenen Hunk-Liste: sDC/hC (gewaehlte Commits) bzw.
--          qh/hO (ganzer Branch). Nur wenn so eine Liste im Quickfix-Verlauf liegt (nach bD: keine).
--   rechts rotes + = noch nicht committet (git diff HEAD; untracked = ganze Datei). Immer.
--
-- Bereich eines Symbols = seine Zeilen PLUS die direkt darueber liegenden Kommentar-, Attribut- und
-- Leerzeilen (XML-Doku, [Attribute], @Decorator) bis zum vorigen Geschwister: Doku-Aenderungen gehoeren
-- zur Methode darunter, eine geaenderte using-Zeile aber nicht zur Klasse.
-- Aktualisiert bei jedem gitsigns-Update (auch nach hC/qh/bD, die die gitsigns-Base umstellen) und
-- jedem Neuzeichnen von aerial (Zuklappen, neue Symbole).
local M = {}

local ns = vim.api.nvim_create_namespace('aerial_git')
local HL = { add = 'GitSignsAdd', change = 'GitSignsChange', delete = 'GitSignsDelete' }
local DEFAULT_TEXT = { add = '+', change = '~', delete = '_' }

local function sign_text(kind)
  local ok, cfg = pcall(function() return require('gitsigns.config').config.signs[kind].text end)
  return ok and cfg or DEFAULT_TEXT[kind]
end

local function norm(p) return (vim.fn.fnamemodify(p, ':p'):gsub('\\', '/'):lower()) end

-- git diff -U0 <rev> -- Datei (Arbeitsbaum) -> zeilengenaue Hunks { s, e, kind } in der heutigen Datei
local function exact_hunks(abs, rev)
  local dir = vim.fn.fnamemodify(abs, ':h')
  local r = vim.system({ 'git', '-C', dir, 'diff', '-U0', '--no-color', rev, '--', abs }, { text = true }):wait()
  local out = {}
  for oc, s, c in (r.stdout or ''):gmatch('\n@@ %-%d+,?(%d*) %+(%d+),?(%d*) @@') do
    oc, s, c = (oc == '' and 1 or tonumber(oc)), math.max(tonumber(s), 1), (c == '' and 1 or tonumber(c))
    local kind = (oc == 0 and 'add') or (c == 0 and 'delete') or 'change'
    table.insert(out, { s = s, e = (c == 0) and s or (s + c - 1), kind = kind })
  end
  return out
end

-- Hunks dieser Datei zur juengsten Hunk-Liste im Quickfix-Verlauf (wie sDf).
-- Die Liste entscheidet nur OB die Datei dazugehoert und gegen welche Base; die Zeilen kommen aus
-- git diff -U0, denn die Listen-Hunks haben 3 Zeilen Kontext und verschmelzen nahe Aenderungen zu einem
-- Block -- dann hiessen alle Methoden darin "geaendert".
--   "Hunks ab <hash>~1 (...)"            (sDC/hC) -> Base <hash>~1
--   "Branch-Hunks vs <base> (<mergebase>)" (qh/hO) -> Base <mergebase>
local function episode_hunks(src)
  local abs = vim.api.nvim_buf_get_name(src)
  if abs == '' then return nil end
  local want = norm(abs)
  local last = vim.fn.getqflist({ nr = '$' }).nr
  for nr = last, 1, -1 do
    local l = vim.fn.getqflist({ nr = nr, title = 0, items = 0 })
    local rev = l.title and (l.title:match('^Hunks ab (%S+)') or l.title:match('^Branch%-Hunks vs .- %((%x+)%)$'))
    if rev then
      for _, it in ipairs(l.items) do
        if it.bufnr > 0 and norm(vim.api.nvim_buf_get_name(it.bufnr)) == want then
          return exact_hunks(abs, rev)
        end
      end
      return {}
    end
  end
  return nil
end

-- Noch nicht committet: git diff -U0 HEAD; untracked -> ganze Datei
local function uncommitted_hunks(src)
  local abs = vim.api.nvim_buf_get_name(src)
  if abs == '' then return {} end
  local dir = vim.fn.fnamemodify(abs, ':h')
  local tracked = vim.system({ 'git', '-C', dir, 'ls-files', '--error-unmatch', '--', abs }, { text = true }):wait()
  if tracked.code ~= 0 then
    local inrepo = vim.system({ 'git', '-C', dir, 'rev-parse', '--git-dir' }, { text = true }):wait()
    return inrepo.code == 0 and { { s = 1, e = math.huge } } or {}
  end
  return exact_hunks(abs, 'HEAD')
end

-- Erste Zeile inkl. Doku/Attribute darueber, nicht ueber `floor` (Ende des vorigen Geschwisters) hinaus
local function doc_start(lines, lnum, floor)
  local s = lnum
  while s - 1 > floor do
    local l = lines[s - 1] or ''
    -- Leerzeile, // /* * (C#/TS), -- (Lua/SQL), # (PowerShell/#region), [Attribut], @Decorator
    if l:match('^%s*$') or l:match('^%s*//') or l:match('^%s*/%*') or l:match('^%s*%*')
      or l:match('^%s*%-%-') or l:match('^%s*#') or l:match('^%s*%[') or l:match('^%s*@') then
      s = s - 1
    else
      break
    end
  end
  return s
end

function M.update(src)
  local util = require('aerial.util')
  local aer = util.get_aerial_buffer(src)
  if not aer or not vim.api.nvim_buf_is_valid(aer) or not vim.api.nvim_buf_is_valid(src) then return end
  vim.api.nvim_buf_clear_namespace(aer, ns, 0, -1)
  local bufdata = require('aerial.data').get(src)
  if not bufdata then return end
  local episode = episode_hunks(src)
  local local_changes = uncommitted_hunks(src)
  if (not episode or #episode == 0) and #local_changes == 0 then return end

  local nlines = vim.api.nvim_buf_line_count(aer)
  local src_lines = vim.api.nvim_buf_get_lines(src, 0, -1, false)
  local last_end = {} -- [parent] = Endzeile des vorigen Geschwisters
  local row = 0
  -- dieselbe Reihenfolge wie render.lua: eine Zeile je sichtbarem Symbol
  for _, item in bufdata:iter({ skip_hidden = true }) do
    local key = item.parent or 0
    local floor = last_end[key] or (item.parent and item.parent.lnum) or 0
    local s = doc_start(src_lines, item.lnum, floor)
    local e = item.end_lnum or item.lnum
    last_end[key] = e
    if row < nlines then
      local kind
      for _, h in ipairs(episode or {}) do
        if h.s <= e and h.e >= s then
          kind = (kind == nil or kind == h.kind) and h.kind or 'change'
        end
      end
      if kind then
        pcall(vim.api.nvim_buf_set_extmark, aer, ns, row, 0,
          { sign_text = sign_text(kind), sign_hl_group = HL[kind], priority = 20 })
      end
      for _, h in ipairs(local_changes) do
        if h.s <= e and h.e >= s then
          pcall(vim.api.nvim_buf_set_extmark, aer, ns, row, 0,
            { sign_text = '+', sign_hl_group = 'DiagnosticError', priority = 10 })
          break
        end
      end
    end
    row = row + 1
  end
end

local attached = {}

function M.setup()
  local group = vim.api.nvim_create_augroup('AerialGitSigns', { clear = true })
  vim.api.nvim_create_autocmd('User', {
    group = group, pattern = 'GitSignsUpdate',
    callback = function(ev)
      local src = ev.data and ev.data.buffer
      if src then vim.schedule(function() M.update(src) end) end
    end,
  })
  -- aerial schreibt seine Zeilen bei jedem Neuzeichnen neu -- dabei fallen die Zeichen weg
  vim.api.nvim_create_autocmd('FileType', {
    group = group, pattern = 'aerial',
    callback = function(ev)
      local aer = ev.buf
      local src = require('aerial.util').get_source_buffer(aer)
      if src then vim.schedule(function() M.update(src) end) end
      if attached[aer] then return end
      attached[aer] = true
      vim.api.nvim_buf_attach(aer, false, {
        on_lines = function()
          local s = require('aerial.util').get_source_buffer(aer)
          if s then vim.schedule(function() M.update(s) end) end
        end,
        on_detach = function() attached[aer] = nil end,
      })
    end,
  })
end

return M
