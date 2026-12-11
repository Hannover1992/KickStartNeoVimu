-- lua/shared/img_preview.lua
-- Bild-Vorschau direkt in nvim: steht der Cursor in einer Markdown-Zeile mit ![[bild.png]] oder
-- ![](pfad/bild.png), erscheint nach kurzem Verweilen (CursorHold) ein kleines Fenster darunter mit
-- dem Bild in Blockzeichen (chafa, C, startet in ~0,1 s). Zeile verlassen oder tippen = weg.
-- Grob, aber sofort; scharf im externen Betrachter weiter mit <leader>op.
-- Sixel/Kitty-Grafik waere schaerfer, kommt aber durch nvims eingebautes Terminal nicht durch.
local M = {}

local EXTS = { png = true, jpg = true, jpeg = true, gif = true, webp = true, bmp = true }
local win, shown, shown_line
local found = {} -- [vault .. name] = pfad | false (rg-Suche nur einmal je Name)

-- Erster Bild-Link der aktuellen Zeile
function M.link_on_line()
  local line = vim.api.nvim_get_current_line()
  return line:match('!%[%[([^%]|#]+)') or line:match('!%[[^%]]*%]%(([^)]+)%)')
end

-- Wo Obsidian/img-clip Bilder ablegen: neben der Notiz, <vault>/attachments, Vault-Root;
-- sonst irgendwo im Vault (rg, gemerkt)
function M.resolve(name)
  name = vim.trim(name):gsub('%%20', ' ')
  if not EXTS[(name:match('%.(%w+)$') or ''):lower()] then return nil end
  local dir = vim.fn.expand('%:p:h')
  local vault = vim.fs.root(0, '.obsidian') or dir
  for _, p in ipairs({ dir .. '/' .. name, vault .. '/attachments/' .. name, vault .. '/' .. name, dir .. '/attachments/' .. name }) do
    if vim.fn.filereadable(p) == 1 then return p end
  end
  local key = vault .. '|' .. name
  if found[key] == nil then
    -- {} [] * ? sind Glob-Zeichen (Windows-Screenshots heissen {GUID}.png)
    local glob = '**/' .. vim.fs.basename(name):gsub('([%[%]{}*?])', '\\%1')
    local r = vim.system({ 'rg', '--files', '--iglob', glob, vault }, { text = true }):wait()
    found[key] = (r.stdout or ''):match('[^\r\n]+') or false
  end
  return found[key] or nil
end

-- Bild in JPEGView oeffnen (C++, startet sofort); fehlt es, die Windows-Standard-App
function M.open_external(path)
  local viewer = 'C:\\Program Files\\JPEGView\\JPEGView.exe'
  if vim.fn.has('win32') == 1 then
    if vim.fn.executable(viewer) == 1 then
      vim.system({ viewer, (path:gsub('/', '\\')) }, { detach = true })
    else
      vim.system({ 'powershell.exe', '-NoProfile', '-Command', "Start-Process -LiteralPath '" .. path .. "'" }, { detach = true })
    end
  else
    vim.system({ '/mnt/c/Program Files/JPEGView/JPEGView.exe', vim.trim(vim.fn.system({ 'wslpath', '-w', path })) }, { detach = true })
  end
end

-- Alle Bilder der Notiz in ihrer Reihenfolge in EINER JPEGView-Ansicht: Kopien als 01_, 02_ ...
-- in einen eigenen Temp-Ordner (JPEGView blaettert durch den Ordner der geoeffneten Datei; die
-- Originale liegen mit allen anderen Bildern des Vaults in attachments). Zeitstempel aufsteigend
-- gesetzt, damit die Reihenfolge auch bei Sortierung nach Datum stimmt.
function M.open_all()
  local paths, seen, missing = {}, {}, {}
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    for _, pat in ipairs({ '!%[%[([^%]|#]+)', '!%[[^%]]*%]%(([^)]+)%)' }) do
      for name in line:gmatch(pat) do
        local p = M.resolve(name)
        if p and not seen[p] then
          seen[p] = true
          table.insert(paths, p)
        elseif not p and EXTS[(name:match('%.(%w+)$') or ''):lower()] then
          table.insert(missing, name)
        end
      end
    end
  end
  if #paths == 0 then
    vim.notify('Keine Bilder in dieser Notiz gefunden', vim.log.levels.WARN)
    return
  end
  local tmp = (vim.fn.has('win32') == 1 and vim.fn.expand('$TEMP') or require('shared.platform').user_home() .. '/AppData/Local/Temp')
    .. '/nvim-bilder'
  vim.fn.delete(tmp, 'rf')
  vim.fn.mkdir(tmp, 'p')
  local t0, first = os.time() - #paths, nil
  for i, p in ipairs(paths) do
    local dst = string.format('%s/%02d_%s', tmp, i, vim.fs.basename(p))
    if vim.uv.fs_copyfile(p, dst) then
      vim.uv.fs_utime(dst, t0 + i, t0 + i)
      first = first or dst
    end
  end
  M.open_external(first)
  vim.notify(string.format('%d Bild(er) in JPEGView -- Bild runter/Bild hoch blaettert%s', #paths,
    #missing > 0 and ('\nNicht gefunden: ' .. table.concat(missing, ', ')) or ''), vim.log.levels.INFO)
end

function M.close()
  if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  win, shown, shown_line = nil, nil, nil
end

function M.show(path)
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  if path == shown and lnum == shown_line and win and vim.api.nvim_win_is_valid(win) then return end
  M.close()
  local w = math.min(70, math.floor(vim.o.columns * 0.5))
  local h = math.min(24, math.floor(vim.o.lines * 0.5))
  local r = vim.system({ 'chafa', '--format=symbols', '--size=' .. w .. 'x' .. h, '--animate=off', '--polite=on', path }, { text = true }):wait()
  if r.code ~= 0 or not r.stdout or r.stdout == '' then return end
  local out = r.stdout:gsub('\r', ''):gsub('\n+$', '')
  local rows = select(2, out:gsub('\n', '')) + 1
  local buf = vim.api.nvim_create_buf(false, true)
  win = vim.api.nvim_open_win(buf, false, {
    relative = 'cursor', row = 1, col = 0, width = w, height = rows,
    style = 'minimal', border = 'rounded', focusable = false, noautocmd = true,
    title = ' ' .. vim.fs.basename(path) .. ' ', title_pos = 'center',
  })
  vim.api.nvim_chan_send(vim.api.nvim_open_term(buf, {}), (out:gsub('\n', '\r\n')))
  shown, shown_line = path, lnum
end

function M.setup()
  if vim.fn.executable('chafa') == 0 then return end
  local group = vim.api.nvim_create_augroup('ImgPreview', { clear = true })
  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    pattern = 'markdown',
    callback = function(ev)
      vim.api.nvim_create_autocmd('CursorHold', {
        group = group,
        buffer = ev.buf,
        callback = function()
          local name = M.link_on_line()
          local path = name and M.resolve(name)
          if path then M.show(path) else M.close() end
        end,
      })
      vim.api.nvim_create_autocmd('CursorMoved', {
        group = group,
        buffer = ev.buf,
        callback = function()
          if win and vim.api.nvim_win_get_cursor(0)[1] ~= shown_line then M.close() end
        end,
      })
      vim.api.nvim_create_autocmd({ 'InsertEnter', 'BufLeave', 'WinLeave' }, { group = group, buffer = ev.buf, callback = M.close })
    end,
  })
end

return M
