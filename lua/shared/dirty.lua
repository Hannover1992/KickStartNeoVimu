-- lua/shared/dirty.lua
-- Dirty-Dateien = Branch-geaenderte Dateien gegen die Base (vim.g.project_git_base, z.B. origin/develop).
-- Reine Helfer ohne Telescope-State, ausgelagert aus core.lua, damit sowohl die sD*-Familie (core.lua)
-- als auch die Dirty-Test-Keys sDti/sDtI/sDtu/sDtU (keybindings/tests.lua) dieselbe Liste sehen.
--
-- Bewusst: `base...HEAD` (drei Punkte) = nur COMMITTETE Aenderungen seit dem Merge-Base.
-- Working-Tree/Staged/Untracked sind NICHT enthalten (Verhalten von sDo seit jeher).

local M = {}

-- Endungen, die als Code zaehlen. Profil-uebergreifend: jedes Profil bekommt automatisch
-- nur was es enthaelt (Backend -> .cs, Frontend -> .ts/.html/.scss, Database -> .sql).
M.CODE_EXTS = { 'cs', 'ts', 'js', 'html', 'scss', 'css', 'sql', 'ps1', 'sh', 'yaml', 'yml' }

function M.is_code_file(rel)
  for _, ext in ipairs(M.CODE_EXTS) do
    if rel:match('%.' .. ext .. '$') then return true end
  end
  return false
end

-- Profil fuer das ganze Repo (Backend + Frontend + Tests ...): kein Pfadsegment, sondern alles.
M.ALL = 'Alle'

-- Aktives Dirty-Profil (per <leader>sDp umgeschaltet). Default: alles -- im Branch stecken meist
-- Backend UND Frontend, und sDo/Explorer sollen beides zeigen.
function M.profile()
  return vim.g.dirty_profile or M.ALL
end

-- Profilname als Pfadsegment im git-relativen (Forward-Slash-)Pfad.
function M.in_profile(rel, profile)
  if profile == M.ALL then return true end
  local p = vim.pesc(profile)
  return rel:match('/' .. p .. '/') ~= nil or rel:match('^' .. p .. '/') ~= nil
end

-- Rohe Liste der Branch-geaenderten Dateien (vs Base), ungefiltert.
-- with_worktree: zusaetzlich Uncommittetes (staged, unstaged, neue Dateien) -- fuer die Dirty-Tests,
-- deren Tests meist gerade erst geschrieben und noch nicht committet sind.
-- -> raw_lines|nil, base, cwd
function M.git_dirty_raw(with_worktree)
  local base = vim.g.project_git_base or 'origin/develop'
  local cwd = vim.fn.getcwd()
  local raw = vim.fn.systemlist(string.format('git -C "%s" diff --name-only %s...HEAD 2>&1', cwd, base))
  if vim.v.shell_error ~= 0 then
    vim.notify('git diff fehlgeschlagen:\n' .. table.concat(raw, '\n'), vim.log.levels.ERROR, { title = 'Dirty-Dateien', timeout = 10000 })
    return nil, base, cwd
  end
  if with_worktree then
    local seen = {}
    for _, l in ipairs(raw) do seen[l] = true end
    -- vim.system statt systemlist: nur stdout, sonst landen CRLF-Warnungen von stderr in der Liste
    for _, args in ipairs({ { 'diff', '--name-only', 'HEAD' }, { 'ls-files', '--others', '--exclude-standard', '--full-name' } }) do
      local r = vim.system(vim.list_extend({ 'git', '-C', cwd, '-c', 'core.quotepath=false' }, args), { text = true }):wait()
      if r.code == 0 then
        for l in (r.stdout or ''):gmatch('[^\r\n]+') do
          if not seen[l] then
            seen[l] = true
            table.insert(raw, l)
          end
        end
      end
    end
  end
  return raw, base, cwd
end

-- Branch-geaenderte Code-Dateien des Profils als absolute Pfade (gemischte Separatoren auf Windows:
-- cwd-Teil mit Backslash, git-relativer Teil mit Forward-Slash — vor Pfad-Matching normalisieren!).
-- -> files(abs)|nil, base
function M.get_dirty_files(profile, with_worktree)
  profile = profile or M.profile()
  local raw, base, cwd = M.git_dirty_raw(with_worktree)
  if not raw then return nil, base end
  local files = {}
  for _, line in ipairs(raw) do
    local rel = (line or ''):gsub('%s+$', '')
    if rel ~= '' and M.is_code_file(rel) and M.in_profile(rel, profile) then
      local abs = vim.fn.fnamemodify(cwd .. '/' .. rel, ':p')
      if vim.fn.filereadable(abs) == 1 then
        table.insert(files, abs)
      end
    end
  end
  return files, base
end

return M
