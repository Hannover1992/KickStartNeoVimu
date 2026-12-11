-- Zeitreise in place: eine Datei in ihren alten Fassungen ansehen, ohne Checkout.
--
-- Einstieg <leader>gO
--   - in der Datei (keybindings/git.lua): dasselbe Fenster zeigt die vorige Fassung, gleiche Zeile
--   - in der Datei-Historie von Diffview (<leader>gf, core.lua): Diffview geht zu, die Datei steht in
--     genau der Fassung des Diff-Fensters, in dem der Cursor ist, auf dessen Zeile
-- Darin:
--   Alt+h / Alt+l = eine Fassung aelter / neuer (Zahl davor: 5 Alt+h = 5 zurueck);
--                   Alt+l ueber die neueste hinaus = zurueck in die Datei
--   <leader>gO    = Liste aller Fassungen mit Vorschau, <CR> springt hin
--   q             = zurueck in die Datei, an die Stelle von vorher
-- Fassung = Stand nach einem Commit, der die Datei geaendert hat (git log --follow, also auch ueber
-- Umbenennungen). Die Zeile oben im Fenster (winbar) zeigt Commit, Datum, Autor, Text.
-- Nur `git show <commit>:<pfad>` -- Arbeitsbaum, Index und Branch bleiben unberuehrt.
-- Kein filetype auf dem Buffer, nur Treesitter-Farben: sonst haengen sich OmniSharp/SonarLint an
-- eine Datei, die es auf der Platte nicht gibt.
local M = {}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.WARN, { title = 'Zeitreise' })
end

-- Dieselbe Stelle in einer anderen Fassung: dieselbe Codezeile (ohne Einrueckung) suchen, die
-- naechstgelegene gewinnt -- so bleibt man an der Stelle, auch wenn darueber Code dazukam oder
-- wegfiel. Gibt es sie dort nicht, dieselbe Zeilennummer. Kurze Zeilen ({, }, leer) taugen nicht.
local function same_spot(lines, line, text)
  local n = #lines
  line = math.max(1, math.min(line, n))
  local t = vim.trim(text or '')
  if #t < 8 or vim.trim(lines[line] or '') == t then return line end
  for d = 1, n do
    local up, down = line - d, line + d
    if up >= 1 and vim.trim(lines[up]) == t then return up end
    if down <= n and vim.trim(lines[down]) == t then return down end
    if up < 1 and down > n then break end
  end
  return line
end

-- Zeile unter dem Cursor eines Fensters: Nummer + Text (Anker fuer same_spot)
local function cursor_spot(win)
  local line = vim.api.nvim_win_get_cursor(win)[1]
  return line, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), line - 1, line, false)[1]
end

-- opts: hash = Commit, dessen Stand gezeigt werden soll (sonst: eine Fassung zurueck),
--       path = Pfad der Datei in JENEM Commit (Umbenennungen), line = Startzeile
function M.start(opts)
  opts = opts or {}
  local abs = vim.api.nvim_buf_get_name(0)
  if abs == '' or vim.bo.buftype ~= '' then
    return notify('Keine Datei im Buffer')
  end
  -- git laeuft in der Repo-Wurzel: Pfade hinter `--` gelten relativ zum Arbeitsordner
  local cwd = vim.fn.fnamemodify(abs, ':h')
  local function git(args)
    local cmd = { 'git', '-C', cwd }
    vim.list_extend(cmd, args)
    local r = vim.system(cmd, { text = true }):wait()
    return r.stdout or '', r.code
  end
  local top, top_code = git({ 'rev-parse', '--show-toplevel' })
  if top_code ~= 0 then return notify('Datei liegt in keinem git-Repo') end
  cwd = vim.trim(top)
  -- Inhalt einer alten Fassung: Leerzeilen behalten
  local function show(hash, path)
    local out, code = git({ 'show', hash .. ':' .. path })
    if code ~= 0 then return nil end
    local lines = vim.split(out, '\r?\n', { regex = true })
    if lines[#lines] == '' then table.remove(lines) end
    return lines
  end

  local rel = vim.trim((git({ 'ls-files', '--full-name', '--', abs })))
  if rel == '' then return notify('Datei ist nicht in git (neu/untracked) -- keine alten Fassungen') end

  -- --name-only liefert den Pfad, den die Datei in JENEM Commit hatte
  local log = git({ 'log', '--follow', '-n', '300', '--name-only', '--date=format:%d.%m.%y %H:%M',
    '--format=%x1e%H%x09%h%x09%ad%x09%an%x09%s', '--', rel })
  local entries = {}
  for rec in log:gmatch('\30([^\30]*)') do
    local lines = vim.split(rec, '\r?\n', { regex = true, trimempty = true })
    local full, hash, date, author, subject = (lines[1] or ''):match('^(%x+)\t(%S+)\t([^\t]*)\t([^\t]*)\t(.*)$')
    if full then
      table.insert(entries, { full = full, hash = hash, date = date, author = author, subject = subject,
        path = #lines > 1 and lines[#lines] or rel })
    end
  end

  local win = vim.api.nvim_get_current_win()
  local orig_buf = vim.api.nvim_get_current_buf()
  local orig_pos = vim.api.nvim_win_get_cursor(win)
  local orig_winbar = vim.wo[win].winbar
  local lang = vim.treesitter.language.get_lang(vim.bo.filetype ~= '' and vim.bo.filetype or 'text')

  -- Ist die Datei seit dem letzten Commit unveraendert, ist die neueste Fassung genau das, was man
  -- sieht -- dann zaehlt sie als "jetzt", Fassung 1 ist die davor.
  local newest = entries[1] and show(entries[1].hash, entries[1].path)
  local now = vim.api.nvim_buf_get_lines(orig_buf, 0, -1, false)
  local first = (newest and table.concat(newest, '\n') == table.concat(now, '\n')) and 2 or 1

  -- Startfassung: der Commit aus Diffview = juengster Commit an der Datei bis dorthin
  local start = first
  if opts.hash then
    local hit = vim.trim((git({ 'log', '-1', '--format=%H', opts.hash, '--', opts.path or rel })))
    start = nil
    for i, e in ipairs(entries) do
      if e.full == hit then start = i; break end
    end
    if not start then return notify('Fassung ' .. opts.hash:sub(1, 9) .. ' nicht in der Historie von ' .. rel) end
    if start < first then
      -- der Stand ist der heutige: einfach die Datei an der Stelle zeigen
      if opts.line then pcall(vim.api.nvim_win_set_cursor, win, { opts.line, 0 }) end
      return notify('Diese Fassung ist der aktuelle Stand der Datei', vim.log.levels.INFO)
    end
  elseif first > #entries then
    return notify('Keine aeltere Fassung von ' .. rel)
  end

  local b = vim.api.nvim_create_buf(false, true)
  vim.bo[b].bufhidden = 'wipe'
  pcall(vim.api.nvim_buf_set_name, b, '[Zeitreise] ' .. rel)
  if lang then pcall(vim.treesitter.start, b, lang) end
  -- Fenster verlassen/anderer Buffer -> Zeitreise-Buffer wird geloescht, winbar zurueck
  vim.api.nvim_create_autocmd('BufWipeout', {
    buffer = b, once = true,
    callback = function()
      if vim.api.nvim_win_is_valid(win) then vim.wo[win].winbar = orig_winbar end
    end,
  })

  local idx
  local function leave()
    if vim.api.nvim_buf_is_valid(orig_buf) and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_set_buf(win, orig_buf)
      pcall(vim.api.nvim_win_set_cursor, win, orig_pos)
    end
  end
  local function go(i, line)
    if i < first then return leave() end
    i = math.min(#entries, i)
    local e = entries[i]
    local lines = show(e.hash, e.path)
    if not lines then
      return notify(string.format('git show %s:%s fehlgeschlagen', e.hash, e.path), vim.log.levels.ERROR)
    end
    -- ohne feste Zeile (Diffview): dieselbe Codezeile wie gerade unter dem Cursor
    local text
    if not line then line, text = cursor_spot(win) end
    vim.bo[b].modifiable = true
    vim.api.nvim_buf_set_lines(b, 0, -1, false, lines)
    vim.bo[b].modifiable = false
    if vim.api.nvim_win_get_buf(win) ~= b then vim.api.nvim_win_set_buf(win, b) end
    pcall(vim.api.nvim_win_set_cursor, win, { same_spot(lines, line, text), 0 })
    vim.cmd('normal! zz')
    idx = i
    -- winbar ist Statuszeilen-Syntax: % im Commit-Text verdoppeln
    vim.wo[win].winbar = (string.format(' Zeitreise %d/%d  %s  %s  %s: %s   | Alt+h aelter  Alt+l neuer  <leader>gO Liste  q zurueck',
      i - first + 1, #entries - first + 1, e.hash, e.date, e.author, e.subject):gsub('%%', '%%%%'))
  end

  local function pick()
    local pickers = require('telescope.pickers')
    local finders = require('telescope.finders')
    local previewers = require('telescope.previewers')
    local actions = require('telescope.actions')
    local action_state = require('telescope.actions.state')
    local conf = require('telescope.config').values
    local line, text = cursor_spot(win)
    local ns = vim.api.nvim_create_namespace('zeitreise_vorschau')
    local list = {}
    for i = first, #entries do table.insert(list, { i = i, e = entries[i] }) end
    -- Eingabe oben, neueste zuerst: nach unten = weiter in die Vergangenheit
    pickers.new({ sorting_strategy = 'ascending', layout_config = { prompt_position = 'top' } }, {
      prompt_title = string.format('Fassungen von %s (neueste oben)', vim.fn.fnamemodify(rel, ':t')),
      default_selection_index = idx - first + 1,
      finder = finders.new_table({
        results = list,
        entry_maker = function(x)
          local display = string.format('%3d  %s  %s  %-12s  %s', x.i - first + 1, x.e.hash, x.e.date, x.e.author:sub(1, 12), x.e.subject)
          return { value = x, display = display, ordinal = display }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = previewers.new_buffer_previewer({
        title = 'Datei in diesem Stand',
        define_preview = function(self, entry)
          local lines = show(entry.value.e.hash, entry.value.e.path) or { '(git show fehlgeschlagen)' }
          local buf = self.state.bufnr
          vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
          if lang then pcall(vim.treesitter.start, buf, lang) end
          local target = same_spot(lines, line, text)
          vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
          pcall(vim.api.nvim_buf_set_extmark, buf, ns, target - 1, 0, { line_hl_group = 'TelescopePreviewLine' })
          -- Telescope haengt den Buffer erst per vim.schedule ins Fenster (buffer_previewer.lua:433),
          -- also NACH define_preview: Cursor ebenfalls per schedule setzen, dann laeuft es danach
          vim.schedule(function()
            local w = self.state.winid
            if w and vim.api.nvim_win_is_valid(w) and vim.api.nvim_win_get_buf(w) == buf then
              pcall(vim.api.nvim_win_set_cursor, w, { target, 0 })
              pcall(vim.api.nvim_win_call, w, function() vim.cmd('normal! zz') end)
            end
          end)
        end,
      }),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local sel = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if sel then go(sel.value.i) end
        end)
        return true
      end,
    }):find()
  end

  local o = { buffer = b, nowait = true }
  vim.keymap.set('n', '<A-h>', function() go(idx + vim.v.count1) end, vim.tbl_extend('force', o, { desc = 'Zeitreise: aeltere Fassung' }))
  vim.keymap.set('n', '<A-l>', function() go(idx - vim.v.count1) end, vim.tbl_extend('force', o, { desc = 'Zeitreise: neuere Fassung' }))
  vim.keymap.set('n', '<leader>gO', pick, vim.tbl_extend('force', o, { desc = 'Zeitreise: Liste aller Fassungen' }))
  vim.keymap.set('n', 'q', leave, vim.tbl_extend('force', o, { desc = 'Zeitreise beenden' }))

  go(start, opts.line)
end

-- Aus der Diffview-Datei-Historie: Fassung + Zeile des Diff-Fensters, in dem der Cursor steht.
-- Im Commit-Panel unten: die rechte Seite (= der gewaehlte Commit).
function M.from_diffview()
  local ok, lib = pcall(require, 'diffview.lib')
  local view = ok and lib.get_current_view() or nil
  if not view or not view.cur_layout then return notify('Keine Diffview offen') end
  local cur = vim.api.nvim_get_current_win()
  local file, line
  for _, w in ipairs(view.cur_layout.windows or {}) do
    if w.id == cur then file = w.file end
  end
  if file then
    line = vim.api.nvim_win_get_cursor(cur)[1]
  else
    file = view.cur_layout.b and view.cur_layout.b.file
  end
  if not file or not file.adapter then return notify('Keine Datei im Diff-Fenster') end

  local top = file.adapter.ctx.toplevel
  local abs = top .. '/' .. file.path
  -- umbenannt seitdem: die Datei, aus der <leader>gf geoeffnet wurde
  if vim.fn.filereadable(abs) == 0 then abs = vim.g.zeitreise_origin or abs end
  if vim.fn.filereadable(abs) == 0 then return notify('Datei gibt es heute nicht mehr: ' .. file.path) end
  -- LOCAL = Arbeitskopie: kein Commit, einfach die Datei an der Stelle
  local hash = file.rev and file.rev.type ~= 1 and file.rev.commit or nil
  local path = file.path

  vim.cmd('DiffviewClose')
  vim.schedule(function()
    if vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':p'):lower() ~= vim.fn.fnamemodify(abs, ':p'):lower() then
      vim.cmd('edit ' .. vim.fn.fnameescape(abs))
    end
    -- q fuehrt dann an die Stelle zurueck, die man in der Historie angeschaut hat
    if line then pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 }) end
    if hash then
      M.start({ hash = hash, path = path, line = line })
    elseif line then
      pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
    end
  end)
end

return M
