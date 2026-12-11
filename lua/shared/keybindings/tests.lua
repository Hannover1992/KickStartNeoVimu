-- lua/shared/keybindings/tests.lua
-- E2E + Integration Test Keybindings: reb, reg, rim, rid, riC, riE, riF, rif, ris + TRX Infrastructure
-- Dirty Tests (nur geaenderte Test-Dateien vs develop): sDti, sDtI, sDtu, sDtU
-- Lade-Voraussetzung: require('shared.core') muss bereits geladen sein (toggleterm, gitsigns etc.)

local platform = require('shared.platform')
local is_windows = platform.is_windows  -- Kompatibilität

-- Helper: TEMP-Verzeichnis portabel ermitteln (Windows %TEMP%/%TMP%, sonst $TMPDIR/$TEMP, Fallback user_home\AppData\Local\Temp)
-- Ersetzt 8x hardcoded 'C:\Users\Administrator\AppData\Local\Temp' Fallback.
local function tests_temp()
  local t = os.getenv('TEMP') or os.getenv('TMP') or os.getenv('TMPDIR')
  if t and t ~= '' then return t end
  return platform.user_home_windows() .. '\\AppData\\Local\\Temp'
end

-- Helper: Get Cypress path dynamically (works with all worktrees)
local function get_cypress_path_windows()
  local root = vim.g.project_root_windows
  if not root then return nil end
  return root .. '\\Sources\\Tests\\Cypress'
end

-- E2E Install: npm install in Cypress directory (needed for new worktrees)
-- E2E Build: TypeScript type-check (npx tsc --noEmit)
vim.keymap.set('n', '<leader>reb', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local build = Terminal:new({
    cmd = "powershell.exe -Command \"cd '" .. cypress_path .. "'; npx tsc --noEmit\"",
    direction = 'horizontal',
    close_on_exit = false,
  })
  build:toggle()
  vim.notify('[DCSRE] Running E2E TypeScript check...', vim.log.levels.INFO)
end, { desc = '[R]un [E]2E [B]uild | npx tsc --noEmit' })

vim.keymap.set('n', '<leader>rei', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local install = Terminal:new({
    cmd = "powershell.exe -Command \"cd '" .. cypress_path .. "'; npm install\"",
    direction = 'horizontal',
    close_on_exit = false,
  })
  install:toggle()
  vim.notify('[DCSRE] Running npm install in Cypress...', vim.log.levels.INFO)
end, { desc = '[R]un [E]2E [I]nstall | npm install (Cypress)' })

-- E2E Gesamtsystemtest: Run full integration E2E tests (DCSRE only, headless via PowerShell)
vim.keymap.set('n', '<leader>reg', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local test = Terminal:new({
    cmd = "powershell.exe -Command \"cd '" .. cypress_path .. "'; npm run cypress:run:gesamtsystemtest\"",
    direction = 'horizontal',
    close_on_exit = false,
    count = 30, -- Separate terminal ID for E2E tests
  })
  test:toggle()
  vim.notify('[DCSRE] Running E2E Gesamtsystemtest (headless)...', vim.log.levels.INFO)
end, { desc = '[R]un [E]2E [G]esamtsystemtest | npm run cypress:run:gesamtsystemtest' })

-- E2E Systemtest: Run isolated system tests (DCSRE only, headless via PowerShell)
vim.keymap.set('n', '<leader>res', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local test = Terminal:new({
    cmd = "powershell.exe -Command \"cd '" .. cypress_path .. "'; npm run cypress:run:systemtest\"",
    direction = 'horizontal',
    close_on_exit = false,
    count = 31, -- Separate terminal ID for E2E tests
  })
  test:toggle()
  vim.notify('[DCSRE] Running E2E Systemtest (isolated)...', vim.log.levels.INFO)
end, { desc = '[R]un [E]2E [S]ystemtest | npm run cypress:run:systemtest' })

-- E2E Open: Interactive Cypress UI (DCSRE only, via PowerShell)
vim.keymap.set('n', '<leader>reo', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local test = Terminal:new({
    cmd = "powershell.exe -Command \"cd '" .. cypress_path .. "'; npm run cypress:open:systemtest\"",
    direction = 'horizontal',
    close_on_exit = false,
    count = 32, -- Separate terminal ID for Cypress UI
  })
  test:toggle()
  vim.notify('[DCSRE] Opening Cypress UI...', vim.log.levels.INFO)
end, { desc = '[R]un [E]2E [O]pen | npm run cypress:open:systemtest' })

-- E2E by Tag: prompt fuer Ticket-Nr -> Telescope mit allen @DCSRE-XXXX-getaggten Feature-Files
-- Tab = multi-select, Enter = run alle gewaehlten, <C-h> = headed mode
vim.keymap.set('n', '<leader>ret', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end

  vim.ui.input({ prompt = 'DCSRE Ticket-Nr(n), mehrere per Komma/Space (z.B. 1944, 6432 DCSRE-457): ' }, function(input)
    if not input or input == '' then return end

    -- Mehrere Tickets -> ODER-Verknuepfung. Zwei Ausgaben aus derselben Eingabe:
    --   tags[]    -> Cucumber-Ausdruck fuer --env tags="@A or @B" (Szenario-Filter)
    --   pattern   -> Regex fuer Select-String, um die Feature-FILES zu finden
    -- Beides noetig: --spec waehlt die Dateien, --env tags waehlt die Szenarien DARIN.
    -- Ohne den Tag-Filter liefen bisher ALLE Szenarien der gefundenen Files mit.
    local function normalise(tok)
      if tok:match('^@') then return tok end
      if tok:match('^DCSRE%-') then return '@' .. tok end
      return '@DCSRE-' .. tok
    end

    local tags = {}
    for tok in input:gmatch('[^%s,]+') do
      table.insert(tags, normalise(tok))
    end
    if #tags == 0 then return end

    local tag_expr = table.concat(tags, ' or ')          -- Cucumber-Syntax
    local tag = tag_expr                                  -- Anzeige-Label (Notify/Picker-Titel)
    -- Regex-Alternation fuer Select-String; '-' ist ausserhalb einer Zeichenklasse literal,
    -- '@' ebenfalls -- daher kein Escaping noetig.
    local pattern = table.concat(tags, '|')

    local e2e_path = cypress_path .. '\\e2e'
    local ps_cmd = string.format(
      'powershell.exe -NoProfile -Command "Get-ChildItem -Path \'%s\' -Filter *.feature -Recurse | Select-String -Pattern \'%s\' -List | Select-Object -ExpandProperty Path"',
      e2e_path,
      pattern
    )
    local raw = vim.fn.systemlist(ps_cmd)

    local cypress_fwd = cypress_path:gsub('\\', '/')
    local prefix = cypress_fwd .. '/'
    local results = {}
    for _, line in ipairs(raw) do
      local trimmed = (line or ''):gsub('\r', ''):match('^%s*(.-)%s*$')
      if trimmed and trimmed ~= '' then
        local fwd = trimmed:gsub('\\', '/')
        local rel = vim.startswith(fwd, prefix) and fwd:sub(#prefix + 1) or fwd
        local display = rel:gsub('^e2e/', ''):gsub('%.feature$', '')
        table.insert(results, {
          path = trimmed,
          rel_path = rel,
          display = display,
        })
      end
    end

    if #results == 0 then
      vim.notify('Keine Feature-Files mit Tag ' .. tag .. ' gefunden.', vim.log.levels.WARN)
      return
    end

    table.sort(results, function(a, b) return a.display < b.display end)

    local pickers = require('telescope.pickers')
    local finders = require('telescope.finders')
    local conf = require('telescope.config').values
    local actions = require('telescope.actions')
    local action_state = require('telescope.actions.state')

    local function build_and_run(prompt_bufnr, headed)
      local picker = action_state.get_current_picker(prompt_bufnr)
      local multi = picker:get_multi_selection()
      actions.close(prompt_bufnr)

      local selected = {}
      if #multi > 0 then
        for _, sel in ipairs(multi) do
          table.insert(selected, sel.value.rel_path)
        end
      else
        local single = action_state.get_selected_entry()
        if single then
          table.insert(selected, single.value.rel_path)
        end
      end

      if #selected == 0 then
        vim.notify('Nichts ausgewaehlt', vim.log.levels.WARN)
        return
      end

      local spec_arg = table.concat(selected, ',')
      local headed_flag = headed and ' --headed' or ''
      -- --spec waehlt die Feature-FILES, --env tags waehlt die SZENARIEN darin.
      -- Ohne den Tag-Filter liefen alle Szenarien der getroffenen Files mit, auch
      -- ungetaggte. --browser chrome: Electron-Default weicht im Rendering ab.
      local cmd = string.format(
        'powershell.exe -Command "Set-Location \'%s\'; npx cypress run%s --spec \'%s\' --env tags=\'%s\' --browser chrome"',
        cypress_path,
        headed_flag,
        spec_arg,
        tag_expr
      )

      local mode_label = headed and 'HEADED' or 'HEADLESS'
      vim.notify(string.format('[DCSRE] %s %s: %d Spec(s)', tag, mode_label, #selected), vim.log.levels.INFO)

      local Terminal = require('toggleterm.terminal').Terminal
      local e2e_term = Terminal:new({
        cmd = cmd,
        id = headed and 31 or 30,
        direction = 'horizontal',
        close_on_exit = false,
      })
      e2e_term:toggle()
    end

    pickers.new({}, {
      prompt_title = string.format('E2E %s (%d) | Tab=multi, Enter=run, <C-h>=headed', tag, #results),
      finder = finders.new_table({
        results = results,
        entry_maker = function(entry)
          return {
            value = entry,
            display = entry.display,
            ordinal = entry.display,
            path = entry.path,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = conf.file_previewer({}),
      attach_mappings = function(prompt_bufnr, map)
        actions.select_default:replace(function() build_and_run(prompt_bufnr, false) end)
        map('i', '<C-h>', function() build_and_run(prompt_bufnr, true) end)
        map('n', '<C-h>', function() build_and_run(prompt_bufnr, true) end)
        return true
      end,
    }):find()
  end)
end, { desc = '[R]un [E]2E by [T]ag | Prompt DCSRE-Nr -> Telescope tagged .feature files' })

-- E2E by Tag HEADED (single spec): prompt fuer Ticket-Nr -> Telescope mit @DCSRE-XXXX
-- Enter = die FOKUSSIERTE Spec im sichtbaren Browser (--headed)
-- Bewusst kein Multi-Select - genau eine Spec zum Debuggen mit den Augen.
vim.keymap.set('n', '<leader>reT', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('E2E Tests only available for DCSRE', vim.log.levels.WARN)
    return
  end
  local cypress_path = get_cypress_path_windows()
  if not cypress_path then
    vim.notify('Could not determine Cypress path', vim.log.levels.ERROR)
    return
  end

  vim.ui.input({ prompt = 'DCSRE Ticket-Nr (z.B. 1944): ' }, function(input)
    if not input or input == '' then return end
    local tag
    if input:match('^%d+$') then
      tag = '@DCSRE-' .. input
    elseif input:match('^@') then
      tag = input
    elseif input:match('^DCSRE%-') then
      tag = '@' .. input
    else
      tag = '@DCSRE-' .. input
    end

    local e2e_path = cypress_path .. '\\e2e'
    local ps_cmd = string.format(
      'powershell.exe -NoProfile -Command "Get-ChildItem -Path \'%s\' -Filter *.feature -Recurse | Select-String -Pattern \'%s\' -List | Select-Object -ExpandProperty Path"',
      e2e_path,
      tag
    )
    local raw = vim.fn.systemlist(ps_cmd)

    local cypress_fwd = cypress_path:gsub('\\', '/')
    local prefix = cypress_fwd .. '/'
    local results = {}
    for _, line in ipairs(raw) do
      local trimmed = (line or ''):gsub('\r', ''):match('^%s*(.-)%s*$')
      if trimmed and trimmed ~= '' then
        local fwd = trimmed:gsub('\\', '/')
        local rel = vim.startswith(fwd, prefix) and fwd:sub(#prefix + 1) or fwd
        local display = rel:gsub('^e2e/', ''):gsub('%.feature$', '')
        table.insert(results, {
          path = trimmed,
          rel_path = rel,
          display = display,
        })
      end
    end

    if #results == 0 then
      vim.notify('Keine Feature-Files mit Tag ' .. tag .. ' gefunden.', vim.log.levels.WARN)
      return
    end

    table.sort(results, function(a, b) return a.display < b.display end)

    local pickers = require('telescope.pickers')
    local finders = require('telescope.finders')
    local conf = require('telescope.config').values
    local actions = require('telescope.actions')
    local action_state = require('telescope.actions.state')

    pickers.new({}, {
      prompt_title = string.format('E2E %s HEADED (%d) | Enter = 1 Spec im Browser', tag, #results),
      finder = finders.new_table({
        results = results,
        entry_maker = function(entry)
          return {
            value = entry,
            display = entry.display,
            ordinal = entry.display,
            path = entry.path,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = conf.file_previewer({}),
      attach_mappings = function(prompt_bufnr, _map)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not entry then
            vim.notify('Nichts ausgewaehlt', vim.log.levels.WARN)
            return
          end
          local spec = entry.value.rel_path
          local cmd = string.format(
            'powershell.exe -Command "Set-Location \'%s\'; npx cypress run --headed --no-exit --spec \'%s\'"',
            cypress_path,
            spec
          )
          vim.notify(string.format('[DCSRE] %s HEADED: %s', tag, entry.value.display), vim.log.levels.INFO)
          local Terminal = require('toggleterm.terminal').Terminal
          local e2e_term = Terminal:new({
            cmd = cmd,
            id = 31,
            direction = 'horizontal',
            close_on_exit = false,
          })
          e2e_term:toggle()
        end)
        return true
      end,
    }):find()
  end)
end, { desc = '[R]un [E]2E by [T]ag HEADED | 1 Spec im sichtbaren Browser' })

-- === Integration Tests (TRX Infrastructure) ===

-- Helper function to modify xunit.runner.json maxParallelThreads
local function set_xunit_threads(threads)
  if vim.g.project_name ~= 'DCSRE' then
    return false
  end
  local xunit_file = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests\\xunit.runner.json'
  local file = io.open(xunit_file, 'r')
  if not file then
    vim.notify('xunit.runner.json not found: ' .. xunit_file, vim.log.levels.ERROR)
    return false
  end
  local content = file:read('*all')
  file:close()
  local new_content = content:gsub('"maxParallelThreads": %d+', '"maxParallelThreads": ' .. threads)
  file = io.open(xunit_file, 'w')
  if not file then
    vim.notify('Cannot write xunit.runner.json', vim.log.levels.ERROR)
    return false
  end
  file:write(new_content)
  file:close()
  return true
end

-- === Integration Test Infrastructure (TRX + Telescope) ===

-- Write PowerShell script that runs tests with detailed output + TRX summary at end
-- extra_flags: additional dotnet test flags (e.g. '--no-build --no-restore')
local function write_it_script(filter, label, extra_flags)
  local temp = tests_temp()
  local script_path = temp .. '\\run-it.ps1'
  local trx_path = temp .. '\\it-latest.trx'
  local test_dir = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local flags = extra_flags or '--no-build --no-restore'

  local script = string.format([[$ErrorActionPreference = "Continue"
$trx = "%s"
if (Test-Path $trx) { Remove-Item $trx -Force }
dotnet test "%s" %s --filter "%s" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$trx" --verbosity detailed
if (Test-Path $trx) {
    Write-Host ""
    Write-Host "===============================" -ForegroundColor Cyan
    [xml]$r = Get-Content $trx
    $all = $r.TestRun.Results.UnitTestResult
    $p = @($all | Where-Object { $_.outcome -eq 'Passed' })
    $f = @($all | Where-Object { $_.outcome -eq 'Failed' })
    $s = @($all | Where-Object { $_.outcome -eq 'NotExecuted' })
    $color = if ($f.Count -gt 0) { 'Red' } else { 'Green' }
    Write-Host ("  PASSED: {0}  FAILED: {1}  SKIPPED: {2}" -f $p.Count, $f.Count, $s.Count) -ForegroundColor $color
    if ($f.Count -gt 0) {
        Write-Host ""
        Write-Host "  FAILED TESTS:" -ForegroundColor Red
        foreach ($t in $f) {
            Write-Host ("  X " + $t.testName) -ForegroundColor Red
            if ($t.Output -and $t.Output.ErrorInfo -and $t.Output.ErrorInfo.Message) {
                $msg = $t.Output.ErrorInfo.Message
                if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + "..." }
                Write-Host ("    " + $msg) -ForegroundColor Yellow
            }
        }
    }
    Write-Host "===============================" -ForegroundColor Cyan
    Write-Host ("  TRX: " + $trx) -ForegroundColor Gray
    Write-Host ("  Hint: <leader>riE = Failed (Error) | <leader>riF = Files | <leader>rif = from Clipboard | <leader>ris = All Tests (Telescope)") -ForegroundColor DarkGray
} else {
    Write-Host "TRX file not found - tests may not have run!" -ForegroundColor Red
}]], trx_path, test_dir, flags, filter)

  local file = io.open(script_path, 'w')
  if file then
    file:write(script)
    file:close()
  end
  return script_path
end

-- Run integration tests with TRX summary
local function run_integration_tests(filter, label, terminal_id)
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Tests only for DCSRE', vim.log.levels.WARN)
    return
  end

  local script_path = write_it_script(filter, label)

  local Terminal = require('toggleterm.terminal').Terminal
  local test = Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = terminal_id,
  })
  test:toggle()
  vim.notify('[DCSRE] Running Integration ' .. label .. ' tests...', vim.log.levels.INFO)
end

-- Parse TRX file → Lua table of {outcome, name}
local function parse_trx_results()
  local temp = tests_temp()
  local trx_path = temp .. '\\it-latest.trx'
  local parsed_file = temp .. '\\it-parsed.txt'

  -- PowerShell parses TRX → simple text file (outcome|testName per line)
  vim.fn.system(
    'powershell.exe -NoProfile -Command "'
      .. "[xml]$r=Get-Content '"
      .. trx_path
      .. "'; $r.TestRun.Results.UnitTestResult | ForEach-Object { $_.outcome + '|' + $_.testName } | Out-File -Encoding UTF8 '"
      .. parsed_file
      .. "'\""
  )

  local lines = vim.fn.readfile(parsed_file)
  local results = {}
  for _, line in ipairs(lines) do
    local trimmed = line:match('^%s*(.-)%s*$')
    if trimmed and trimmed ~= '' then
      local outcome, name = trimmed:match('^(.-)|(.*)')
      if outcome and name then
        table.insert(results, { outcome = outcome, name = name })
      end
    end
  end
  return results
end

-- Cache: class_name → file size in KB (avoid repeated disk lookups)
local _file_size_cache = {}

-- Extrahiert Klassenname aus fully-qualified test name und gibt Dateigröße in KB zurück
-- z.B. "VDEK.DCSP.IntegrationTests.Foo.BarTest.Method" → "BarTest" → 14 KB
local function get_test_file_kb(test_name, test_dir)
  -- Klassenname = vorletztes Segment des FQN
  local segments = {}
  for seg in test_name:gmatch('[^.]+') do
    table.insert(segments, seg)
  end
  local class_name = #segments >= 2 and segments[#segments - 1] or segments[#segments]
  if not class_name then return nil end

  if _file_size_cache[class_name] ~= nil then
    return _file_size_cache[class_name]
  end

  local matches = vim.fn.globpath(test_dir, '**\\' .. class_name .. '.cs', false, true)
  -- Filtere obj/ Ordner raus
  local file
  for _, m in ipairs(matches) do
    if not m:match('\\obj\\') then file = m; break end
  end

  local kb = nil
  if file then
    local size = vim.fn.getfsize(file)
    if size > 0 then kb = math.ceil(size / 1024) end
  end
  _file_size_cache[class_name] = kb
  return kb
end

-- Telescope picker for test results (shared by riE and ris)
local function telescope_test_picker(title, test_list)
  local test_dir = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local entry_display = require('telescope.pickers.entry_display')

  -- Spalten: [icon 2] [testname flex] [KB 7 right]
  local displayer = entry_display.create({
    separator = ' ',
    items = {
      { width = 2 },
      { remaining = true },
      { width = 7, right_justify = true },
    },
  })

  pickers
    .new({}, {
      prompt_title = title,
      finder = finders.new_table({
        results = test_list,
        entry_maker = function(entry)
          local icon = entry.outcome == 'Passed' and 'V ' or entry.outcome == 'Failed' and 'X ' or '- '
          local kb = get_test_file_kb(entry.name, test_dir)
          local kb_str = kb and (kb .. ' KB') or '?'
          local short_name = entry.name:gsub('^.*IntegrationTests%.', '')
          return {
            value = entry.name,
            display = function()
              return displayer({ icon, short_name, kb_str })
            end,
            ordinal = short_name,
          }
        end,
      }),
      sorter = require('telescope.config').values.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local picker = action_state.get_current_picker(prompt_bufnr)
          local selections = picker:get_multi_selection()

          if #selections == 0 then
            local entry = action_state.get_selected_entry()
            if entry then
              selections = { entry }
            end
          end

          actions.close(prompt_bufnr)
          if #selections == 0 then return end

          -- Build filter: FullyQualifiedName=Test1|FullyQualifiedName=Test2
          local filter_parts = {}
          for _, sel in ipairs(selections) do
            table.insert(filter_parts, 'FullyQualifiedName=' .. sel.value)
          end
          local filter = table.concat(filter_parts, '|')

          local temp = tests_temp()
          local it_trx = temp .. '\\it-latest.trx'
          local rerun_trx = temp .. '\\it-rerun.trx'
          -- Script: re-run mit TRX + merge back into it-latest.trx
          local script_path = temp .. '\\run-it-rerun.ps1'
          local script = string.format([[$ErrorActionPreference = "Continue"
$rerunTrx = "%s"
$mainTrx  = "%s"
if (Test-Path $rerunTrx) { Remove-Item $rerunTrx -Force }
dotnet test '%s' --no-build --no-restore --filter '%s' --verbosity detailed --logger "console;verbosity=detailed" --logger "trx;LogFileName=$rerunTrx"

# Merge re-run results back into main TRX (round-based convergence)
if ((Test-Path $rerunTrx) -and (Test-Path $mainTrx)) {
    [xml]$mainXml  = Get-Content $mainTrx
    [xml]$rerunXml = Get-Content $rerunTrx
    $merged = 0
    foreach ($newTest in $rerunXml.TestRun.Results.UnitTestResult) {
        $match = $mainXml.TestRun.Results.UnitTestResult | Where-Object { $_.testName -eq $newTest.testName }
        if ($match) {
            $match.outcome = $newTest.outcome
            $merged++
        }
    }
    $mainXml.Save($mainTrx)
    $nowGreen = @($rerunXml.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Passed' }).Count
    $stillRed = @($mainXml.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' }).Count
    Write-Host ""
    Write-Host ("  Merge: {0} aktualisiert, {1} jetzt GRUEN, {2} noch FAILED" -f $merged, $nowGreen, $stillRed) -ForegroundColor Magenta
    Write-Host "  Hint: riE = verbleibende Failed anzeigen" -ForegroundColor DarkGray
} elseif (Test-Path $rerunTrx) {
    Write-Host ""
    [xml]$r = Get-Content $rerunTrx
    $p = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Passed' }).Count
    $f = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' }).Count
    Write-Host ("  Re-run: {0} Passed, {1} Failed (kein Merge - it-latest.trx fehlt)" -f $p, $f) -ForegroundColor Yellow
}]], rerun_trx, it_trx, test_dir, filter)
          local file = io.open(script_path, 'w')
          if file then file:write(script); file:close() end

          local Terminal = require('toggleterm.terminal').Terminal
          local test = Terminal:new({
            cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
            direction = 'horizontal',
            close_on_exit = false,
            count = 42,
          })
          test:toggle()
          vim.notify('[DCSRE] Re-running ' .. #selections .. ' test(s)...', vim.log.levels.INFO)
        end)
        return true
      end,
    })
    :find()
end

-- <leader>rim - Run Integration Mock (DicMockServer, TRX summary)
vim.keymap.set('n', '<leader>rim', function()
  run_integration_tests('FullyQualifiedName~IntegrationTests&FullyQualifiedName~DicMockServer', 'Mock', 40)
end, { desc = '[DEPRECATED -> rT3] [R]un [I]ntegration [M]ock | DicMockServer + TRX summary' })

-- <leader>rid - Run Integration Docker: Project-aware (DCSRE: DB tests, CENCOCD: Stufe 3 IsolatedDocker)
vim.keymap.set('n', '<leader>rid', function()
  if vim.g.project_name == 'CENCOCD' then
    -- CenCoCo Stufe 3: Isolated Docker tests (ServiceDesk SystemTests project)
    local test_proj = vim.g.project_root_windows .. '\\tests\\CenCoCo.ServiceDesk.SystemTests\\CenCoCo.ServiceDesk.SystemTests.csproj'
    local Terminal = require('toggleterm.terminal').Terminal
    local test = Terminal:new({
      cmd = "powershell.exe -Command \"dotnet test '" .. test_proj .. "' --filter 'Category=IsolatedDocker' --verbosity minimal\"",
      direction = 'horizontal',
      close_on_exit = false,
      count = 41,
    })
    test:toggle()
    vim.notify('[CENCOCD] Running Isolated Docker Tests (Stufe 3)...', vim.log.levels.INFO)
  else
    -- DCSRE: Integration DB tests (ohne DicMockServer, TRX summary)
    run_integration_tests('FullyQualifiedName~IntegrationTests&FullyQualifiedName!~DicMockServer', 'DB', 41)
  end
end, { desc = '[DEPRECATED -> rT4/rT3] [R]un [I]ntegration [D]ocker | DCSRE: DB tests | CENCOCD: IsolatedDocker' })

-- <leader>riR - Run Integration Retry (bis zu N Runden, nur noch-fehlgeschlagene)
-- Flaky-Test-Filter: nach 3 Runden bleiben nur wirklich kaputte Tests übrig
vim.keymap.set('n', '<leader>riR', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Retry only for DCSRE', vim.log.levels.WARN)
    return
  end

  local temp = tests_temp()
  if vim.fn.filereadable(temp .. '\\it-latest.trx') == 0 then
    vim.notify('Kein it-latest.trx. Zuerst <leader>riAr laufen lassen.', vim.log.levels.WARN)
    return
  end

  vim.ui.input({ prompt = 'Max Runden (default 3): ' }, function(rounds_input)
    if rounds_input == nil then return end
    local max_rounds = tonumber(rounds_input) or 3

    -- Threads NICHT ändern — läuft mit der aktuell gesetzten Zahl aus xunit.runner.json
    local test_dir   = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
      local script_path = temp .. '\\run-it-retry.ps1'
      local trx_path    = temp .. '\\it-latest.trx'

      local script = string.format([[
$ErrorActionPreference = "Continue"
$trx       = "%s"
$testDir   = "%s"
$maxRounds = %d
$prevFailed = 9999

Write-Host ""
Write-Host "=== RETRY-MODUS: bis zu $($maxRounds) Runden ===" -ForegroundColor Cyan
# Jede Runde ueberschreibt it-latest.trx -- das volle Ergebnis des Hauptlaufs vorher sichern
if (Test-Path $trx) {
    $bak = $trx -replace 'it-latest\.trx$', 'it-vor-retry.trx'
    Copy-Item $trx $bak -Force
    Write-Host "  Volles Ergebnis gesichert: $bak" -ForegroundColor DarkGray
}

for ($round = 1; $round -le $maxRounds; $round++) {
    if (-not (Test-Path $trx)) {
        Write-Host "  [Round $($round)] Kein TRX - Abbruch." -ForegroundColor Red
        break
    }
    [xml]$r = Get-Content $trx
    $failed = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' })

    if ($failed.Count -eq 0) {
        Write-Host "  [Round $($round)] Alle Tests GRUEN!" -ForegroundColor Green
        break
    }
    if ($failed.Count -eq $prevFailed) {
        Write-Host "  [Round $($round)] Keine Verbesserung ($($failed.Count) fehlgeschlagen) - wirklich kaputt!" -ForegroundColor Red
        break
    }

    Write-Host ""
    Write-Host "  --- Round $($round): $($failed.Count) fehlgeschlagen - erneut starten ---" -ForegroundColor Yellow
    $prevFailed = $failed.Count
    $filterParts = $failed | ForEach-Object { "FullyQualifiedName=" + $_.testName }
    $filter = $filterParts -join "|"
    Remove-Item $trx -Force

    dotnet test $testDir --no-build --no-restore --filter $filter --logger "console;verbosity=detailed" --logger "trx;LogFileName=$trx" --verbosity detailed
}

Write-Host ""
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "  ERGEBNIS nach $($maxRounds) Runden:" -ForegroundColor Cyan
if (Test-Path $trx) {
    [xml]$r = Get-Content $trx
    $f = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' })
    if ($f.Count -eq 0) {
        Write-Host "  ALLE GRUEN - Tests waren flaky!" -ForegroundColor Green
    } else {
        Write-Host "  WIRKLICH KAPUTT ($($f.Count) Tests):" -ForegroundColor Red
        foreach ($t in $f) {
            Write-Host ("  X " + $t.testName) -ForegroundColor Red
            if ($t.Output -and $t.Output.ErrorInfo -and $t.Output.ErrorInfo.Message) {
                $msg = $t.Output.ErrorInfo.Message
                if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + "..." }
                Write-Host ("    " + $msg) -ForegroundColor Yellow
            }
        }
    }
}
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "  Hint: <leader>riE = Failed anzeigen" -ForegroundColor DarkGray
]], trx_path, test_dir, max_rounds)

      local file = io.open(script_path, 'w')
      if file then file:write(script); file:close() end

      local Terminal = require('toggleterm.terminal').Terminal
      local term = Terminal:new({
        cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
        direction = 'horizontal',
        close_on_exit = false,
        count = 45, -- nicht 44: das ist das riAr-Terminal (riAm "t")
      })
      term:toggle()
      vim.notify('[DCSRE] Retry-Modus: bis zu ' .. max_rounds .. ' Runden (Threads aus xunit.runner.json)...', vim.log.levels.INFO)
  end)
end, { desc = '[R]un [I]ntegration [R]etry | Fehlschlaege aus riAr N Runden neu (--no-build, sichert it-vor-retry.trx)' })

-- <leader>riC - Run Integration Clean (Docker nuke - PURE, kein dotnet build)
-- Loescht: alle Container, alle Volumes, alle Images, kompletter Build-Cache.
-- KEIN dotnet build danach — der naechste Test-Lauf (rim/rid/riA) baut von selbst neu.
vim.keymap.set('n', '<leader>riC', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Clean only for DCSRE', vim.log.levels.WARN)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local clean = Terminal:new({
    cmd = "powershell.exe -NoProfile -Command \""
      .. "Write-Host '=== Docker Cleanup ===' -ForegroundColor Cyan; "
      .. "docker container prune -f; "
      .. "docker volume prune -f; "
      .. "Write-Host '=== Remove ALL Docker images ===' -ForegroundColor Cyan; "
      .. "docker images -q | ForEach-Object { docker rmi -f `$_ }; "
      .. "Write-Host '=== Clear ALL build cache ===' -ForegroundColor Cyan; "
      .. "docker builder prune -f --all; "
      .. "Write-Host '=== Clean complete (NO rebuild — naechster Test-Lauf baut neu) ===' -ForegroundColor Green\"",
    direction = 'horizontal',
    close_on_exit = false,
    count = 43,
  })
  clean:toggle()
  vim.notify('[DCSRE] Docker NUKE (container/volumes/images/cache) — kein rebuild', vim.log.levels.INFO)
end, { desc = '[R]un [I]ntegration [C]lean | Docker nuke only (kein rebuild)' })

-- <leader>riD - Run Integration Delete (nur MockServer-Image löschen — der Bottleneck)
vim.keymap.set('n', '<leader>riD', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('riD nur fuer DCSRE', vim.log.levels.WARN)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local clean = Terminal:new({
    cmd = 'powershell.exe -NoProfile -Command "docker rmi dic-mock-server:integration-test -f; Write-Host \'MockServer-Image geloescht. Wird beim naechsten Test neu gebaut.\' -ForegroundColor Green"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 43,
  })
  clean:toggle()
  vim.notify('[DCSRE] Lösche dic-mock-server:integration-test...', vim.log.levels.INFO)
end, { desc = '[R]un [I]ntegration [D]elete | docker rmi dic-mock-server:integration-test (gezielt)' })

-- <leader>riA - Run Integration All (Mock + DB, sequentiell 38T→8T, TRX merge → it-latest.trx)
-- ---------------------------------------------------------------------------
-- Live-Zwischenbericht fuer riA
--
-- Die TRX-Datei schreibt dotnet test erst am ENDE einer Phase -- bei einem Lauf von
-- 30+ Minuten sieht man Fehlschlaege also erst ganz zum Schluss. Die Konsole meldet sie
-- aber sofort ("Failed <Name> [..]", danach "Error Message:" / "Stack Trace:").
-- riA schreibt die Konsole darum zusaetzlich nach it-live.log (UTF-8); Neovim liest alle
-- 5 s die neuen Zeilen, meldet jeden neuen Fehlschlag per Notify, und
-- <leader>riAm baut daraus JEDERZEIT (auch mitten im Lauf) eine Quickfix-Liste:
-- Sprung auf die Testzeile aus dem Stack-Trace, Text = erste Zeile der Fehlermeldung.

local function win_to_local(p)
  if not p or vim.fn.has('win32') == 1 then return p end
  return (p:gsub('^(%a):[\\/]', function(d) return '/mnt/' .. d:lower() .. '/' end):gsub('\\', '/'))
end

local it_live = { path = nil, offset = 0, rest = '', failures = {}, passed = 0, cur = nil, phase = '', timer = nil, done = false }

local function it_live_reset(path)
  it_live.path, it_live.offset, it_live.rest = path, 0, ''
  it_live.failures, it_live.passed, it_live.cur, it_live.phase, it_live.done = {}, 0, nil, '', false
  it_live.dir, it_live.started = nil, nil
end

-- Neue Bytes ab dem letzten Stand lesen und zeilenweise auswerten
local function it_live_read()
  if not it_live.path then return end
  local f = io.open(win_to_local(it_live.path), 'rb')
  if not f then return end
  -- Datei kleiner als unser Lesestand = neuer Lauf hat it-live.log neu angelegt.
  -- Ohne diesen Check blieb der Monitor auf dem ALTEN Lauf stehen (gemessen 2026-12-03 LaneB:
  -- riAm zeigte "PHASE 2: DB (57:23), 466 ok" vom Vorlauf, waehrend der neue in Phase 1 baute).
  -- Ursache: riAr oeffnet den Monitor sofort und liest dabei noch das alte Log bis zum Ende;
  -- danach schneidet das Skript die Datei ab und der Offset zeigt hinter das Dateiende.
  local size = f:seek('end')
  if size < it_live.offset then
    local timer = it_live.timer
    it_live_reset(it_live.path)
    it_live.timer = timer
  end
  f:seek('set', it_live.offset)
  local chunk = f:read('*a') or ''
  it_live.offset = f:seek('cur')
  f:close()
  if chunk == '' then
    -- Kein ENDE-Vermerk (abgebrochen, Fenster zu, aelteres Skript) und 15 Min still: als beendet werten
    local st = vim.uv.fs_stat(win_to_local(it_live.path))
    if st and os.time() - st.mtime.sec > 900 then it_live.done = true end
    return
  end

  local text = it_live.rest .. chunk
  local last_nl = text:match('.*()\n')
  if not last_nl then it_live.rest = text; return end
  it_live.rest = text:sub(last_nl + 1)

  for line in text:sub(1, last_nl):gmatch('([^\n]*)\n') do
    line = line:gsub('\r$', '')
    local failed = line:match('^%s*Failed (%S+)')
    local start_ts, start_dir = line:match('^=== START (%d+) (.-) ===$')
    if start_ts then
      it_live.started, it_live.dir = tonumber(start_ts), start_dir
    elseif line:match('^=== ENDE') then
      -- vom Skript selbst geschrieben: der Lauf ist durch (egal welche nvim-Instanz ihn startete)
      it_live.done = true
      it_live.cur = nil
    elseif line:match('^=== PHASE') then
      it_live.phase = line:match('^=== (.-) ===') or line
      it_live.cur = nil
    elseif failed then
      it_live.cur = { name = failed, phase = it_live.phase, msg = {}, file = nil, lnum = nil, state = 'head' }
      table.insert(it_live.failures, it_live.cur)
    elseif line:match('^%s*Passed ') then
      it_live.passed = it_live.passed + 1
      it_live.cur = nil
    elseif line:match('^%s*Skipped ') or line:match('^%s*Standard Output Messages:') then
      it_live.cur = nil
    elseif it_live.cur then
      local c = it_live.cur
      if line:match('^%s*Error Message:') then
        c.state = 'msg'
      elseif line:match('^%s*Stack Trace:') then
        c.state = 'stack'
      elseif c.state == 'msg' and #c.msg < 15 and vim.trim(line) ~= '' then
        table.insert(c.msg, vim.trim(line))
      elseif c.state == 'stack' and not c.file then
        -- erster Frame im Testprojekt = die Testzeile
        local path, lnum = line:match(' in (.+):line (%d+)')
        if path and path:find('IntegrationTests', 1, true) then
          c.file, c.lnum = win_to_local(path), tonumber(lnum)
        end
      end
    end
  end
end

-- Neue, fertig gelesene Fehlschlaege melden (fertig = es kam schon die naechste Ergebniszeile)
local function it_live_announce(final)
  for _, f in ipairs(it_live.failures) do
    if not f.announced and (final or f ~= it_live.cur) then
      f.announced = true
      vim.notify(string.format('✗ %s\n%s\n(Stand: %d ok, %d failed -- <leader>riAm = Quickfix)',
        f.name:gsub('^.*IntegrationTests%.', ''), f.msg[1] or '(keine Meldung)', it_live.passed, #it_live.failures),
        vim.log.levels.WARN, { title = 'riA live ' .. f.phase, timeout = 8000 })
    end
  end
end

local function it_live_stop()
  if it_live.timer then it_live.timer:stop(); it_live.timer:close(); it_live.timer = nil end
  it_live_read()
  it_live_announce(true)
end

-- Mitlesen starten (ohne Reset): von riAr beim Start, von riAm, wenn ein Lauf aus einer
-- ANDEREN nvim-Instanz noch laeuft -- dann kommen die Meldungen auch hier an.
local function it_live_watch()
  if it_live.timer then return end
  it_live.timer = vim.uv.new_timer()
  it_live.timer:start(5000, 5000, vim.schedule_wrap(function()
    it_live_read()
    it_live_announce(false)
    if it_live.done then
      it_live_stop()
      vim.notify(string.format('riA Live-Log: Lauf beendet -- %d ok, %d failed', it_live.passed, #it_live.failures),
        #it_live.failures > 0 and vim.log.levels.WARN or vim.log.levels.INFO, { title = 'riA live' })
    end
  end))
end

local function it_live_start(path)
  if it_live.timer then it_live.timer:stop(); it_live.timer:close(); it_live.timer = nil end
  it_live_reset(path)
  it_live_watch()
end

-- Quickfix-Eintraege aus den bisherigen Fehlschlaegen (Ort: Stack-Trace, sonst Methodensuche)
local function it_live_items()
  local items = {}
  for _, f in ipairs(it_live.failures) do
    if not f.file and not f.looked then
      f.looked = true -- Suche nur einmal je Fehlschlag (Monitor aktualisiert alle 5 s)
      -- kein Frame im Stack-Trace (z.B. Timeout/Fixture): Methode im Testprojekt suchen
      local method = f.name:match('([%w_]+)%(') or f.name:match('([%w_]+)$')
      local bw = vim.g.project_backend_windows
      local dir = bw and win_to_local(bw .. '\\VDEK.DCSP.IntegrationTests')
      if method and dir then
        local r = vim.system({ 'rg', '-n', '-m', '1', '--no-heading', '-g', '*.cs',
          '-e', '\\b' .. method .. '\\s*\\(', dir }, { text = true }):wait()
        local file, lnum = (r.stdout or ''):match('^(.-):(%d+):')
        if file then f.file, f.lnum = file, tonumber(lnum) end
      end
    end
    table.insert(items, {
      filename = f.file, lnum = f.lnum or 1,
      text = string.format('[%s] %s | %s', f.phase:gsub('PHASE %d: ', ''), f.name:gsub('^.*IntegrationTests%.', ''),
        table.concat(f.msg, ' '):sub(1, 300)),
      valid = f.file ~= nil,
    })
  end
  return items
end

local function it_live_status()
  return it_live.done and 'beendet' or ('laeuft, ' .. (it_live.phase ~= '' and it_live.phase or 'Start'))
end

local function it_live_quickfix()
  local items = it_live_items()
  if #items == 0 then
    vim.notify(string.format('riA (%s): bisher %d ok, 0 failed', it_live_status(), it_live.passed), vim.log.levels.INFO)
    return
  end
  vim.fn.setqflist({}, ' ', { title = string.format('riA live (%s): %d failed, %d ok', it_live_status(), #items, it_live.passed), items = items })
  vim.cmd('botright copen')
end

-- Monitor-Fenster: schwebt rechts oben, aktualisiert sich alle 5 s, solange es offen ist.
-- <CR> auf einem Fehlschlag = hinspringen, Q = Quickfix, t = Test-Terminal zeigen, q/Esc = zu.
local it_mon = { win = nil, buf = nil, timer = nil, rows = {} }

local function it_mon_close()
  if it_mon.timer then it_mon.timer:stop(); it_mon.timer:close(); it_mon.timer = nil end
  if it_mon.win and vim.api.nvim_win_is_valid(it_mon.win) then vim.api.nvim_win_close(it_mon.win, true) end
  it_mon.win = nil
end

local function it_mon_render()
  if not (it_mon.buf and vim.api.nvim_buf_is_valid(it_mon.buf)) then return end
  it_live_read()
  local items = it_live_items()
  local lines, rows = {}, {}
  local elapsed = it_live.started and os.time() - it_live.started or nil
  table.insert(lines, string.format(' %s  %s%s', it_live.done and '■' or '●', it_live_status(),
    elapsed and string.format('  (%02d:%02d)', math.floor(elapsed / 60), elapsed % 60) or ''))
  if it_live.dir then table.insert(lines, ' ' .. it_live.dir:gsub('^.*Code2[\\/]', ''):gsub('[\\/]Sources.*$', '')) end
  table.insert(lines, string.format(' ✓ %d ok    ✗ %d failed', it_live.passed, #items))
  table.insert(lines, string.rep('─', 60))
  if #items == 0 then
    table.insert(lines, ' (noch keine Fehlschlaege)')
  else
    for _, it in ipairs(items) do
      table.insert(lines, ' ✗ ' .. it.text:gsub('\n', ' '))
      rows[#lines] = it
    end
  end
  table.insert(lines, string.rep('─', 60))
  table.insert(lines, ' <CR> hinspringen  Q Quickfix  t Terminal  q zu')
  it_mon.rows = rows
  vim.bo[it_mon.buf].modifiable = true
  vim.api.nvim_buf_set_lines(it_mon.buf, 0, -1, false, lines)
  vim.bo[it_mon.buf].modifiable = false
  if it_mon.win and vim.api.nvim_win_is_valid(it_mon.win) then
    vim.api.nvim_win_set_height(it_mon.win, math.min(#lines, math.floor(vim.o.lines * 0.6)))
  end
end

local function it_mon_open(focus)
  focus = focus ~= false
  if it_mon.win and vim.api.nvim_win_is_valid(it_mon.win) then
    if focus then vim.api.nvim_set_current_win(it_mon.win) end
    return
  end
  it_mon.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[it_mon.buf].bufhidden = 'wipe'
  local width = math.min(110, math.floor(vim.o.columns * 0.6))
  it_mon.win = vim.api.nvim_open_win(it_mon.buf, focus, {
    relative = 'editor', anchor = 'NE', row = 1, col = vim.o.columns - 1, width = width, height = 6,
    style = 'minimal', border = 'rounded', title = ' riA Monitor ', title_pos = 'center',
  })
  vim.wo[it_mon.win].wrap = false
  vim.wo[it_mon.win].cursorline = true
  local o = { buffer = it_mon.buf, nowait = true, silent = true }
  vim.keymap.set('n', 'q', it_mon_close, o)
  vim.keymap.set('n', '<Esc>', it_mon_close, o)
  vim.keymap.set('n', 'Q', function() it_mon_close(); it_live_quickfix() end, o)
  vim.keymap.set('n', 't', function()
    it_mon_close()
    if it_live.term then it_live.term:toggle() else vim.notify('Test-Terminal laeuft in einer anderen nvim-Instanz', vim.log.levels.INFO) end
  end, o)
  vim.keymap.set('n', '<CR>', function()
    local it = it_mon.rows[vim.api.nvim_win_get_cursor(0)[1]]
    if not it then return end
    if not it.filename then
      vim.notify('Ort nicht gefunden -- Fehlermeldung siehe Zeile', vim.log.levels.WARN)
      return
    end
    it_mon_close()
    vim.cmd('edit ' .. vim.fn.fnameescape(it.filename))
    pcall(vim.api.nvim_win_set_cursor, 0, { it.lnum, 0 })
  end, o)
  vim.api.nvim_create_autocmd('BufWipeout', { buffer = it_mon.buf, once = true, callback = function()
    if it_mon.timer then it_mon.timer:stop(); it_mon.timer:close(); it_mon.timer = nil end
    it_mon.win = nil
  end })
  it_mon_render()
  it_mon.timer = vim.uv.new_timer()
  it_mon.timer:start(5000, 5000, vim.schedule_wrap(it_mon_render))
end

vim.keymap.set('n', '<leader>riAm', function()
  local path = it_live.path or (tests_temp() .. '\\it-live.log')
  if not it_live.timer then
    -- kein Lauf aus DIESER Sitzung (andere nvim-Instanz, Neustart): Datei komplett neu lesen
    it_live_reset(path)
  end
  it_live_read()
  if vim.fn.filereadable(win_to_local(path)) == 0 then
    vim.notify('Noch kein Live-Log (' .. path .. ') -- erst <leader>riAr starten', vim.log.levels.WARN)
    return
  end
  if not it_live.done and not it_live.timer then
    -- Lauf noch aktiv, aber woanders gestartet: ab jetzt hier mitlesen. Bisherige
    -- Fehlschlaege stehen gleich im Monitor -- nicht noch einmal einzeln melden.
    for _, f in ipairs(it_live.failures) do f.announced = true end
    it_live_watch()
  end
  it_mon_open()
end, { desc = '[R]un [I]ntegration [A]ll [m]onitor: Live-Fenster (alle 5 s) mit Stand + Fehlschlaegen, <CR> springt hin' })

vim.keymap.set('n', '<leader>riAt', function()
  local term = it_live.term
  if not term then
    local ok, t = pcall(function() return require('toggleterm.terminal').get(44, true) end)
    term = ok and t or nil
  end
  if term then
    term:toggle()
  else
    vim.notify('Kein riA-Terminal in dieser nvim-Instanz (Lauf woanders gestartet?) -- <leader>riAm zeigt den Stand', vim.log.levels.INFO)
  end
end, { desc = '[R]un [I]ntegration [A]ll [t]erminal: Test-Terminal (Nr. 44) unten auf/zu' })

vim.keymap.set('n', '<leader>riAr', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('riA nur fuer DCSRE', vim.log.levels.WARN)
    return
  end

  local temp = tests_temp()
  local it_trx   = temp .. '\\it-latest.trx'
  local db_trx   = temp .. '\\it-db.trx'
  local live_log = temp .. '\\it-live.log'
  local test_dir = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local script_path = temp .. '\\run-it-all.ps1'

  -- Threads per Zaehler: 12<leader>riAr = beide Phasen mit 12 parallelen Threads.
  -- Ohne Zaehler gilt maxParallelThreads aus der xunit.runner.json der Lane (DCSRE: 8).
  -- Warum nicht die json aendern (wie set_xunit_threads)? Sie ist eingecheckt (Lane waere
  -- dirty) und wird beim Build nach bin kopiert, riAr laeuft aber --no-build. Stattdessen
  -- RunSettings inline: "-- xUnit.MaxParallelThreads=N" schlaegt die json.
  -- Gemessen 2026-12-03 LaneB (xunit.runner.visualstudio 3.1.5): Ausgabe
  -- "parallel test collections = on [12 threads]" trotz json=8.
  local threads = vim.v.count > 0 and vim.v.count or nil
  local xa = threads and ("'--','xUnit.MaxParallelThreads=" .. threads .. "'") or ''

  local script = string.format([[$ErrorActionPreference = "Continue"
$trx   = "%s"
$dbTrx = "%s"
$dir   = "%s"
$live  = "%s"
$xa    = @(%s)
$start = Get-Date

# Live-Log fuer <leader>riAm: jede Konsolenzeile zusaetzlich nach $live (UTF-8, sofort geschrieben)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$sw = [System.IO.StreamWriter]::new($live, $false, [System.Text.UTF8Encoding]::new($false))
$sw.AutoFlush = $true
$sw.WriteLine("=== START " + [DateTimeOffset]::Now.ToUnixTimeSeconds() + " $dir ===")
function Live {
    process {
        $l = "$_"
        $sw.WriteLine($l)
        if ($l -match '^\s*Failed ') { Write-Host $l -ForegroundColor Red }
        elseif ($l -match '^\s*Passed ') { Write-Host $l -ForegroundColor DarkGreen }
        else { Write-Host $l }
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  riA: ALLE Integration Tests (DCSRE)" -ForegroundColor Cyan
Write-Host "  Start: $($start.ToString('HH:mm:ss'))" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan

# === PHASE 1: Mock ===
Write-Host ""
Write-Host "=== PHASE 1: DicMockServer ===" -ForegroundColor Yellow
if (Test-Path $trx) { Remove-Item $trx -Force }
$sw.WriteLine("=== PHASE 1: Mock ===")
dotnet test "$dir" --no-build --no-restore --filter "FullyQualifiedName~IntegrationTests&FullyQualifiedName~DicMockServer" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$trx" --verbosity detailed $xa 2>&1 | Live
if (Test-Path $trx) {
    [xml]$r = Get-Content $trx
    $p = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Passed' }).Count
    $f = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' }).Count
    $c = if ($f -gt 0) { 'Red' } else { 'Green' }
    Write-Host ("  => Mock: PASSED={0}  FAILED={1}" -f $p, $f) -ForegroundColor $c
}

# === PHASE 2: DB ===
Write-Host ""
Write-Host "=== PHASE 2: DB Tests ===" -ForegroundColor Yellow
if (Test-Path $dbTrx) { Remove-Item $dbTrx -Force }
$sw.WriteLine("=== PHASE 2: DB ===")
dotnet test "$dir" --no-build --no-restore --filter "FullyQualifiedName~IntegrationTests&FullyQualifiedName!~DicMockServer" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$dbTrx" --verbosity detailed $xa 2>&1 | Live
$sw.WriteLine("=== ENDE ===")
$sw.Close()
if (Test-Path $dbTrx) {
    [xml]$r = Get-Content $dbTrx
    $p = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Passed' }).Count
    $f = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' }).Count
    $c = if ($f -gt 0) { 'Red' } else { 'Green' }
    Write-Host ("  => DB: PASSED={0}  FAILED={1}" -f $p, $f) -ForegroundColor $c
}

# === MERGE: DB results → it-latest.trx ===
if ((Test-Path $trx) -and (Test-Path $dbTrx)) {
    Write-Host ""
    Write-Host "  Merge DB → it-latest.trx..." -ForegroundColor DarkGray
    [xml]$mainXml = Get-Content $trx
    [xml]$dbXml   = Get-Content $dbTrx
    foreach ($node in $dbXml.TestRun.Results.UnitTestResult) {
        $imp = $mainXml.ImportNode($node, $true)
        $mainXml.TestRun.Results.AppendChild($imp) | Out-Null
    }
    foreach ($node in $dbXml.TestRun.TestDefinitions.UnitTest) {
        $imp = $mainXml.ImportNode($node, $true)
        $mainXml.TestRun.TestDefinitions.AppendChild($imp) | Out-Null
    }
    $mainXml.Save($trx)
} elseif (Test-Path $dbTrx) {
    Copy-Item $dbTrx $trx -Force
}

# === ZUSAMMENFASSUNG ===
$end = Get-Date
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ("  Dauer: $(($end - $start).ToString('hh\:mm\:ss'))") -ForegroundColor Gray
if (Test-Path $trx) {
    [xml]$r = Get-Content $trx
    $all = $r.TestRun.Results.UnitTestResult
    $p = @($all | Where-Object { $_.outcome -eq 'Passed' }).Count
    $f = @($all | Where-Object { $_.outcome -eq 'Failed' }).Count
    $s = @($all | Where-Object { $_.outcome -eq 'NotExecuted' }).Count
    $c = if ($f -gt 0) { 'Red' } else { 'Green' }
    Write-Host ("  TOTAL: PASSED={0}  FAILED={1}  SKIPPED={2}" -f $p, $f, $s) -ForegroundColor $c
    if ($f -gt 0) {
        Write-Host "  Hint: <leader>riAm = Quickfix, <leader>riE/riR = Failed waehlen/wiederholen" -ForegroundColor DarkGray
    }
}
Write-Host "========================================" -ForegroundColor Cyan
]], it_trx, db_trx, test_dir, live_log, xa)

  local file = io.open(script_path, 'w')
  if file then file:write(script); file:close() end

  -- Start-Zeit fuer Duration-Tracking
  local start_ts = os.time()

  local Terminal = require('toggleterm.terminal').Terminal
  local test = Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 44,
    on_exit = function()
      vim.schedule(function()
        it_live_stop()
        local elapsed = os.time() - start_ts
        local mm = math.floor(elapsed / 60)
        local ss = elapsed % 60
        local dur = string.format('%02d:%02d', mm, ss)

        -- TRX parsen — nutzt existierende parse_trx_results() Helper
        if vim.fn.filereadable(it_trx) == 0 then
          vim.notify(
            string.format('[riA] Fertig nach %s — aber kein TRX gefunden (Tests sind nicht gelaufen?)', dur),
            vim.log.levels.ERROR,
            { title = 'Integration Tests', timeout = 15000 }
          )
          return
        end

        local results = parse_trx_results()
        local passed = vim.tbl_filter(function(r) return r.outcome == 'Passed' end, results)
        local failed = vim.tbl_filter(function(r) return r.outcome == 'Failed' end, results)
        local skipped = vim.tbl_filter(function(r) return r.outcome == 'NotExecuted' end, results)

        -- Failed-Test-Namen kuerzen (nur Klassen + Method, ohne 'VDEK.DCSP.IntegrationTests.' Prefix)
        local failed_short = {}
        for _, t in ipairs(failed) do
          local short = t.name:gsub('^.*IntegrationTests%.', '')
          table.insert(failed_short, '  ✗ ' .. short)
        end

        -- Max 10 Failures zeigen, Rest als "(+N more)"
        local max_show = 10
        local failed_display
        if #failed_short <= max_show then
          failed_display = table.concat(failed_short, '\n')
        else
          local first = { unpack(failed_short, 1, max_show) }
          failed_display = table.concat(first, '\n') .. string.format('\n  ... (+%d weitere)', #failed_short - max_show)
        end

        local icon, level, title
        if #failed == 0 then
          icon = '✓'
          level = vim.log.levels.INFO
          title = 'riA ERFOLG'
        else
          icon = '✗'
          level = vim.log.levels.WARN
          title = 'riA mit Failures'
        end

        local msg = string.format(
          '%s riA fertig | Dauer: %s\nPASSED: %d  FAILED: %d  SKIPPED: %d',
          icon, dur, #passed, #failed, #skipped
        )
        if #failed > 0 then
          msg = msg .. '\n\n--- FAILED ---\n' .. failed_display
        end

        vim.notify(msg, level, { title = title, timeout = 30000 })
      end)
    end,
  })
  -- Im Hintergrund starten statt im Split: blockiert kein Fenster. Ansehen ueber
  -- <leader>riAm (Monitor, dort t = Terminal) oder <leader>st.
  -- Altes Log weg, damit der Monitor nicht kurz den Vorlauf anzeigt.
  os.remove(win_to_local(live_log))
  it_live_start(live_log)
  it_live.term = test
  test:spawn()
  vim.schedule(function() it_mon_open(false) end) -- ohne Fokus: man arbeitet weiter, riAm holt ihn
  vim.notify('[DCSRE] riA: Alle Integration Tests (Mock → DB → merge), Threads: ' .. (threads or 'aus xunit.runner.json') .. '\nFehlschlaege kommen sofort als Meldung, <leader>riAm = Zwischenbericht als Quickfix', vim.log.levels.INFO)
end, { desc = '[R]un [I]ntegration [A]ll [r]un | Mock + DB im Hintergrund, Zaehler = Threads (12<leader>riAr), sonst xunit.runner.json' })

-- <leader>riE - Run Integration Error (failed tests) (Telescope picker, Tab=multi-select, Enter=re-run)
vim.keymap.set('n', '<leader>riE', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Tests only for DCSRE', vim.log.levels.WARN)
    return
  end

  local temp = tests_temp()
  if vim.fn.filereadable(temp .. '\\it-latest.trx') == 0 then
    vim.notify('Kein it-latest.trx. Zuerst <leader>riAr laufen lassen.', vim.log.levels.WARN)
    return
  end

  local all_results = parse_trx_results()
  local failed = vim.tbl_filter(function(r) return r.outcome == 'Failed' end, all_results)

  if #failed == 0 then
    vim.notify('No failed tests! All ' .. #all_results .. ' tests passed.', vim.log.levels.INFO)
    return
  end

  telescope_test_picker('Failed Integration Tests (' .. #failed .. ') | Tab=select, Enter=re-run', failed)
end, { desc = '[R]un [I]ntegration [E]rror | Fehlschlaege aus riAr (it-latest.trx): Tab=Auswahl, Enter=nur die neu starten' })

-- <leader>riF - Run Integration Files (Telescope picker for test files, Tab=multi-select, Enter=run)
vim.keymap.set('n', '<leader>riF', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Tests only for DCSRE', vim.log.levels.WARN)
    return
  end

  local test_root = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  -- Find all *Tests*.cs files, excluding obj/ directories
  local all_files = vim.fn.globpath(test_root, '**/*Tests*.cs', false, true)
  local test_files = {}
  -- ROBUSTER Prefix-Strip: beide Seiten auf Forward-Slash normalisieren.
  -- Vorher: file:gsub(test_root:gsub('\\','\\\\')..'\\', '') — Lua-Pattern mit
  -- doppelten Backslashes matchte nicht gegen Single-Backslashes in globpath-Ergebnis,
  -- daher landete der FULL PATH im Display → unbrauchbarer Filter.
  local prefix_fwd = (test_root:gsub('\\', '/')) .. '/'
  for _, file in ipairs(all_files) do
    local file_fwd = file:gsub('\\', '/')
    if not file_fwd:match('/obj/') then
      local rel
      if vim.startswith(file_fwd, prefix_fwd) then
        rel = file_fwd:sub(#prefix_fwd + 1)
      else
        rel = file_fwd
      end
      local display = rel:gsub('%.cs$', '')
      table.insert(test_files, { path = file, rel = rel, display = display })
    end
  end

  if #test_files == 0 then
    vim.notify('No test files found in: ' .. test_root, vim.log.levels.WARN)
    return
  end

  table.sort(test_files, function(a, b) return a.display < b.display end)

  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')

  pickers.new({}, {
    prompt_title = 'Integration Tests (' .. #test_files .. ') | Tab=multi-select, Enter=run',
    finder = finders.new_table({
      results = test_files,
      entry_maker = function(entry)
        return {
          value = entry,
          display = entry.display,
          ordinal = entry.display,
          path = entry.path,
        }
      end,
    }),
    sorter = require('telescope.config').values.generic_sorter({}),
    previewer = conf.file_previewer({}),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local picker = action_state.get_current_picker(prompt_bufnr)
        local multi = picker:get_multi_selection()
        actions.close(prompt_bufnr)

        local selected = {}
        if #multi > 0 then
          for _, sel in ipairs(multi) do
            table.insert(selected, sel.value)
          end
        else
          local single = action_state.get_selected_entry()
          if single then
            table.insert(selected, single.value)
          end
        end

        if #selected == 0 then
          vim.notify('No tests selected', vim.log.levels.WARN)
          return
        end

        -- Build filter: FullyQualifiedName~ClassName1|FullyQualifiedName~ClassName2
        local filters = {}
        for _, sel in ipairs(selected) do
          -- rel ist jetzt forward-slash-normalisiert (siehe rel-fix oben)
          local class_name = sel.rel:match('([^/\\]+)%.cs$')
          if class_name then
            table.insert(filters, 'FullyQualifiedName~' .. class_name)
          end
        end
        local filter_str = table.concat(filters, '|')

        -- Ask for thread count
        local names = {}
        for _, sel in ipairs(selected) do table.insert(names, sel.display) end
        vim.ui.input({ prompt = 'Parallel threads (default 8): ' }, function(input)
          if input == nil then return end -- cancelled
          local threads = tonumber(input) or 8
          if not set_xunit_threads(threads) then return end

          local label = #selected .. ' classes, ' .. threads .. ' threads'
          local script_path = write_it_script(filter_str, label, '')

          vim.notify('[DCSRE] ' .. label .. ': ' .. table.concat(names, ', '), vim.log.levels.INFO)

          local Terminal = require('toggleterm.terminal').Terminal
          local term = Terminal:new({
            cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
            direction = 'horizontal',
            close_on_exit = false,
            count = 42,
            on_exit = function()
              set_xunit_threads(1)
              vim.notify('[DCSRE] Reset maxParallelThreads=1', vim.log.levels.INFO)
            end,
          })
          term:toggle()
        end)
      end)
      return true
    end,
  }):find()
end, { desc = '[R]un [I]ntegration [F]iles | Telescope picker for test files' })

-- ============================================================================
-- Test-Scanner + Picker + Runner — geteilt von rif und den Dirty-Test-Keys sDti/sDtI/sDtu/sDtU
-- ============================================================================

-- Scannt .cs-Dateien statisch nach [Fact]/[Theory]-Methoden (kein Build, keine TRX, < 1s).
-- files: Liste aus Strings (abs. Pfad) ODER Tabellen { abs = <pfad>, root_fwd = <Forward-Slash-Root mit '/'> }.
-- prefix_fwd: Default-Root fuer String-Eintraege (bestimmt `rel`), darf nil sein.
-- Eigene `seen`-Tabelle pro Aufruf (Klassennamen koennen in Unit- und Integration-Welt kollidieren).
-- -> entries { key = 'Klasse.Methode', class, method, rel, file }, sortiert nach key
local function scan_test_methods(files, prefix_fwd)
  local entries, seen = {}, {}
  for _, item in ipairs(files) do
    local file = type(item) == 'table' and item.abs or item
    local root = type(item) == 'table' and item.root_fwd or prefix_fwd
    local ff = file:gsub('\\', '/')
    if not ff:match('/obj/') and not ff:match('/bin/') then
      local fh = io.open(file, 'r')
      if fh then
        local content = fh:read('*a')
        fh:close()
        local rel = (root and vim.startswith(ff, root)) and ff:sub(#root + 1) or ff
        local current_class, pending = nil, false
        for line in content:gmatch('[^\r\n]+') do
          local cls = line:match('^%s*public%s+[%w%s]-class%s+([%w_]+)')
          if cls then current_class = cls end
          if line:match('^%s*%[%s*Fact') or line:match('^%s*%[%s*Theory') then pending = true end
          if pending then
            local m = line:match('^%s*public%s+.-%s([%w_]+)%s*%(')
            if m and current_class then
              local key = current_class .. '.' .. m
              if not seen[key] then
                seen[key] = true
                table.insert(entries, { key = key, class = current_class, method = m, rel = rel, file = file })
              end
              pending = false
            end
          end
        end
      end
    end
  end
  table.sort(entries, function(a, b) return a.key < b.key end)
  return entries
end

-- Telescope-Picker ueber Test-Eintraege: tippen = filtern (Klasse, Methode, Pfad),
-- Tab = mehrere markieren, Enter -> run_fn(selected_entries) (ohne Tab: nur der markierte).
local function pick_and_run_tests(title, entries, run_fn, make_entry)
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')

  pickers.new({}, {
    prompt_title = title,
    finder = finders.new_table({
      results = entries,
      entry_maker = function(e)
        -- make_entry optional: E2E-Szenarien haben test_id/name statt class/method.
        -- Ohne diese Weiche waere e.class nil und der Picker wuerde beim Oeffnen werfen.
        if make_entry then return make_entry(e) end
        return {
          value = e,
          display = e.class .. '.' .. e.method .. '    (' .. e.rel .. ')',
          ordinal = e.key .. ' ' .. e.rel,
        }
      end,
    }),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr, _)
      actions.select_default:replace(function()
        local picker = action_state.get_current_picker(prompt_bufnr)
        local multi = picker:get_multi_selection()
        local selected = {}
        if #multi > 0 then
          for _, sel in ipairs(multi) do table.insert(selected, sel.value) end
        else
          local single = action_state.get_selected_entry()
          if single then table.insert(selected, single.value) end
        end
        actions.close(prompt_bufnr)
        if #selected == 0 then
          vim.notify('No tests selected', vim.log.levels.WARN)
          return
        end
        run_fn(selected)
      end)
      return true
    end,
  }):find()
end

-- dotnet-test-Filter aus Eintraegen. per_class = true: FullyQualifiedName~Klasse (dedupliziert) — fuer
-- "alle Tests der Datei", haelt die Kommandozeile kurz (PowerShell-Limit ~8k). Sonst ~Klasse.Methode.
-- -> filter_str, names
local function build_fqn_filter(entries, per_class)
  local parts, seen, names = {}, {}, {}
  for _, e in ipairs(entries) do
    local k = per_class and e.class or e.key
    if not seen[k] then
      seen[k] = true
      table.insert(parts, 'FullyQualifiedName~' .. k)
      table.insert(names, k)
    end
  end
  return table.concat(parts, '|'), names
end

-- Integration-Runner: Thread-Prompt (Default 8) -> xunit maxParallelThreads -> run-it.ps1 (Build inklusive,
-- TRX it-latest.trx) im Terminal 42 -> on_exit Threads zurueck auf 1.
local function run_integration_entries(entries, opts)
  opts = opts or {}
  local filter_str, names = build_fqn_filter(entries, opts.per_class)
  vim.ui.input({ prompt = #entries .. ' Tests — Parallel threads (default 8): ' }, function(input)
    if input == nil then return end
    local threads = tonumber(input) or 8
    if not set_xunit_threads(threads) then return end

    local label = #entries .. ' tests, ' .. threads .. ' threads'
    local script_path = write_it_script(filter_str, label, '')
    vim.notify('[DCSRE] ' .. label .. ':\n' .. table.concat(names, '\n'), vim.log.levels.INFO)

    local Terminal = require('toggleterm.terminal').Terminal
    Terminal:new({
      cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
      direction = 'horizontal',
      close_on_exit = false,
      count = 42,
      on_exit = function()
        set_xunit_threads(1)
        vim.notify('[DCSRE] Reset maxParallelThreads=1', vim.log.levels.INFO)
      end,
    }):toggle()
  end)
end

-- Projektordner eines *.UnitTests-Files als Backslash-Pfad (z.B. <backend>\VDEK.DCSP.Domain.UnitTests), sonst nil.
local function unit_project_dir(abs)
  local ff = abs:gsub('\\', '/')
  local pos = 1
  while true do
    local s, e = ff:find('[^/]+', pos)
    if not s then return nil end
    if ff:sub(s, e):match('%.UnitTests$') then
      return (ff:sub(1, e):gsub('/', '\\'))
    end
    pos = e + 1
  end
end

-- Schreibt %TEMP%\run-ut.ps1: pro Projekt sequentiell `dotnet test <projdir> --filter ...` (Build inklusive,
-- geaenderter Code muss gebaut werden), Exit-Codes sammeln, Summary PASS/FAIL pro Projekt.
-- groups: { { dir, name, filter, count }, ... }
local function write_ut_script(groups)
  local lines = {
    '$ErrorActionPreference = "Continue"',
    '$results = @()',
  }
  for _, g in ipairs(groups) do
    table.insert(lines, '')
    table.insert(lines, string.format('Write-Host "=== %s (%d Tests) ===" -ForegroundColor Cyan', g.name, g.count))
    table.insert(lines, string.format('dotnet test "%s" --filter "%s" --logger "console;verbosity=normal"', g.dir, g.filter))
    table.insert(lines, string.format('$results += [pscustomobject]@{ Project = "%s"; Exit = $LASTEXITCODE }', g.name))
  end
  vim.list_extend(lines, {
    '',
    'Write-Host ""',
    'Write-Host "===============================" -ForegroundColor Cyan',
    'foreach ($r in $results) {',
    '  if ($r.Exit -eq 0) { Write-Host ("  PASS  " + $r.Project) -ForegroundColor Green }',
    '  else               { Write-Host ("  FAIL  " + $r.Project + " (exit " + $r.Exit + ")") -ForegroundColor Red }',
    '}',
    '$failed = @($results | Where-Object { $_.Exit -ne 0 }).Count',
    '$color = if ($failed -gt 0) { "Red" } else { "Green" }',
    'Write-Host ("  Projekte: {0}  FAILED: {1}" -f $results.Count, $failed) -ForegroundColor $color',
    'Write-Host "===============================" -ForegroundColor Cyan',
  })
  local script_path = tests_temp() .. '\\run-ut.ps1'
  local f = io.open(script_path, 'w')
  if not f then
    vim.notify('Kann Skript nicht schreiben: ' .. script_path, vim.log.levels.ERROR)
    return nil
  end
  f:write(table.concat(lines, '\r\n'))
  f:close()
  return script_path
end

-- Unit-Runner: gruppiert nach *.UnitTests-Projektordner, ein dotnet test pro Projekt (Terminal 46).
-- Kein xunit-Thread-Handling (das ist IntegrationTests-spezifisch).
local function run_unit_entries(entries, opts)
  opts = opts or {}
  local by_dir = {}
  for _, e in ipairs(entries) do
    local dir = unit_project_dir(e.file)
    if dir then
      by_dir[dir] = by_dir[dir] or {}
      table.insert(by_dir[dir], e)
    end
  end
  local groups = {}
  for dir, list in pairs(by_dir) do
    local filter = build_fqn_filter(list, opts.per_class)
    table.insert(groups, { dir = dir, name = dir:match('([^\\]+)$') or dir, filter = filter, count = #list })
  end
  table.sort(groups, function(a, b) return a.name < b.name end)
  if #groups == 0 then
    vim.notify('Keine *.UnitTests-Projekte aus den Pfaden ermittelbar', vim.log.levels.WARN)
    return
  end

  local script_path = write_ut_script(groups)
  if not script_path then return end
  local names = {}
  for _, e in ipairs(entries) do table.insert(names, e.key) end
  vim.notify(string.format('[DCSRE] %d Unit-Tests in %d Projekt(en), Build inklusive (erster Lauf langsam):\n%s',
    #entries, #groups, table.concat(names, '\n')), vim.log.levels.INFO)

  local Terminal = require('toggleterm.terminal').Terminal
  Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 46,
  }):toggle()
end

-- <leader>rif - Run Integration: ALLE Tests des IntegrationTests-Projekts als Picker
--   tippen = filtern (Klasse, Methode oder Dateipfad) · Tab = mehrere markieren · Enter = NUR die markierten starten
-- Filter pro Test: FullyQualifiedName~Klasse.Methode (Substring → robust gegen Namespace-
-- Abweichungen; Theory-Datenzeilen werden mit erfasst).
vim.keymap.set('n', '<leader>rif', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Tests only for DCSRE', vim.log.levels.WARN)
    return
  end
  local test_root = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local prefix_fwd = (test_root:gsub('\\', '/')) .. '/'
  local files = vim.fn.globpath(test_root, '**/*.cs', false, true)
  local entries = scan_test_methods(files, prefix_fwd)
  if #entries == 0 then
    vim.notify('Keine [Fact]/[Theory]-Tests gefunden unter ' .. test_root, vim.log.levels.ERROR)
    return
  end
  pick_and_run_tests('Integration Tests (' .. #entries .. ') — tippen = filtern, Tab = mehrere, Enter = starten',
    entries, function(sel) run_integration_entries(sel) end)
end, { desc = '[R]un [I]ntegration [f]ind test | Picker ueber ALLE [Fact]/[Theory]-Tests (Tab=mehrere, Enter=nur die starten)' })

-- ============================================================================
-- Dirty Tests: sDti / sDtI / sDtu / sDtU — nur Tests aus Dateien, die gegen die Base geaendert sind
-- (shared.dirty wie <leader>sDo, Profil fest 'Backend', aber MIT Uncommittetem: frisch geschriebene
-- Tests sind meist noch nicht committet -- sonst meldete sDti in LaneC "0 Dateien").
-- Zwei Welten: Integration (VDEK.DCSP.IntegrationTests) und Unit (*.UnitTests-Projekte).
-- ============================================================================

-- Dirty-Test-Dateien einer Welt. kind = 'integration' | 'unit'
-- -> items { abs, root_fwd } | nil, base, total_dirty_backend_files
local function dirty_test_files(kind)
  local files, base = require('shared.dirty').get_dirty_files('Backend', true)
  if not files then return nil, base, 0 end
  local out = {}
  for _, abs in ipairs(files) do
    local ff = abs:gsub('\\', '/')
    if ff:match('%.cs$') then
      if kind == 'integration' then
        local _, e = ff:find('/VDEK.DCSP.IntegrationTests/', 1, true)
        if e then table.insert(out, { abs = abs, root_fwd = ff:sub(1, e) }) end
      else
        -- Root = Ordner UEBER dem Projekt, damit `rel` mit dem Projektnamen beginnt (VDEK.DCSP.Domain.UnitTests/...)
        local s = ff:find('/[^/]+%.UnitTests/')
        if s then table.insert(out, { abs = abs, root_fwd = ff:sub(1, s) }) end
      end
    end
  end
  return out, base, #files
end

local function dirty_tests(kind, run_all)
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Dirty Tests only for DCSRE', vim.log.levels.WARN)
    return
  end
  local files, base, total = dirty_test_files(kind)
  if not files then return end
  local label = kind == 'integration' and 'Integration' or 'Unit'
  if #files == 0 then
    vim.notify(string.format('0 geaenderte %s-Test-Dateien gegen %s (%d dirty Backend-Dateien insgesamt, inkl. uncommittet)',
      label, base, total), vim.log.levels.INFO)
    return
  end
  local entries = scan_test_methods(files)
  if #entries == 0 then
    vim.notify(string.format('%d %s-Test-Dateien dirty, aber keine [Fact]/[Theory]-Methoden erkannt', #files, label), vim.log.levels.WARN)
    return
  end
  local runner = kind == 'integration' and run_integration_entries or run_unit_entries
  if run_all then
    runner(entries, { per_class = true })
  else
    pick_and_run_tests(string.format('Dirty %s Tests (%d in %d Dateien vs %s) — Tab = mehrere, Enter = starten',
      label, #entries, #files, base), entries, function(sel) runner(sel) end)
  end
end

vim.keymap.set('n', '<leader>sDti', function() dirty_tests('integration', false) end,
  { desc = '[S]earch [D]irty [T]ests [i]ntegration | Picker: nur Tests aus geaenderten IntegrationTests-Dateien (Tab=mehrere)' })
vim.keymap.set('n', '<leader>sDtI', function() dirty_tests('integration', true) end,
  { desc = '[S]earch [D]irty [T]ests [I]ntegration ALL | alle Tests der geaenderten IntegrationTests-Dateien starten' })
vim.keymap.set('n', '<leader>sDtu', function() dirty_tests('unit', false) end,
  { desc = '[S]earch [D]irty [T]ests [u]nit | Picker: nur Tests aus geaenderten *.UnitTests-Dateien (Tab=mehrere)' })
vim.keymap.set('n', '<leader>sDtU', function() dirty_tests('unit', true) end,
  { desc = '[S]earch [D]irty [T]ests [U]nit ALL | alle Tests der geaenderten *.UnitTests-Dateien (ein dotnet test pro csproj)' })

-- ---------------------------------------------------------------------------
-- Dirty E2E: sDte / sDtE
--
-- Anderer Mechanismus als sDti/sDtu, gleiche Bedienung. Bei Integration/Unit sind die
-- geaenderten DATEIEN schon die Tests. Bei E2E gibt es diese Verbindung nicht -- eine
-- geaenderte Backend-Datei weiss nichts ueber Cypress. Die Bruecke ist die TICKET-Nummer:
--
--   Branch/Commits  ->  DCSRE-nnn  ->  @DCSRE-nnn auf Feature-Ebene  ->  Szenarien darin
--
-- Das Tag-Schema ist Xray-Konvention (siehe support/xray-upload/): der Tag ueber
-- "Funktionalität:" ist die Story, der ERSTE Tag ueber einem "Szenario:" ist das
-- Xray-Test-Ticket. Genau darum wird die Story-Ebene fuer die Auswahl genutzt und der
-- erste Szenario-Tag als Test-ID angezeigt.
--
-- Bekannte Grenzen, bewusst in die Meldungen gezogen statt versteckt:
--   * Feature-Tag-Listen sind Sammelcontainer (eine Datei traegt bis zu 11 Story-Tags)
--     -> die Treffermenge ist grobkoernig, nicht exakt "nur diese Story".
--   * Die Tag-Pflege hinkt hinterher: DCSRE-258 (LaneC) steht in KEINER .feature-Datei.
--     Darum wird "Story nicht getaggt" getrennt von "keine Szenarien" gemeldet.

-- Ticket-Nummern dieses Branches: Branchname zuerst (feature/DCSRE-30_...), dann die
-- Commit-Betreffs (DCSRE-30: ...). Mehrere moeglich -- LaneC nennt DCSRE-258 UND DCSRE-1803.
local function branch_tickets()
  local cwd = vim.fn.getcwd()
  local seen, out = {}, {}
  local function add(t)
    if t and not seen[t] then seen[t] = true; table.insert(out, t) end
  end

  local br = vim.fn.systemlist(string.format('git -C "%s" rev-parse --abbrev-ref HEAD 2>&1', cwd))
  if vim.v.shell_error == 0 and br and br[1] then
    add(br[1]:match('(DCSRE%-%d+)'))
  end

  local base = vim.g.project_git_base or 'origin/develop'
  local subj = vim.fn.systemlist(string.format(
    'git -C "%s" log --no-merges --format=%%s %s..HEAD 2>&1', cwd, base))
  if vim.v.shell_error == 0 then
    for _, line in ipairs(subj or {}) do
      add((line or ''):match('(DCSRE%-%d+)'))
    end
  end
  return out
end

-- Alle Szenarien aus .feature-Dateien, deren FEATURE-Ebene eines der Tickets traegt.
-- -> entries { test_id, story, name, rel, file, line }, n_files, n_untagged_tickets
local function e2e_scenarios_for(tickets)
  local cypress = get_cypress_path_windows()
  if not cypress then return nil end
  local e2e_root = cypress .. '\\e2e'
  if vim.fn.isdirectory(e2e_root) == 0 then
    vim.notify('Kein e2e-Verzeichnis unter ' .. e2e_root, vim.log.levels.ERROR)
    return nil
  end

  local want = {}
  for _, t in ipairs(tickets) do want[t] = true end

  local files = vim.fn.globpath(e2e_root, '**/*.feature', false, true)
  local root_fwd = (e2e_root:gsub('\\', '/')) .. '/'
  local entries, hit_files, matched_tickets = {}, 0, {}

  for _, abs in ipairs(files) do
    local fwd = abs:gsub('\\', '/')
    -- Artefakt-Kopien unter cypress/screenshots/ sind Duplikate echter Specs.
    if not fwd:lower():find('/cypress/screenshots/', 1, true) then
      local ok, lines = pcall(vim.fn.readfile, abs)
      if ok and lines then
        local pending, feature_tags, story_hit = nil, nil, false
        local rel = fwd:sub(#root_fwd + 1)
        local file_entries = {}

        for i, raw in ipairs(lines) do
          -- fuehrende Leerzeichen UND Tabs: beide Einrueckungen kommen im Repo vor
          local line = raw:gsub('^[ \t]+', ''):gsub('[\r ]+$', '')
          if line:match('^@') then
            pending = line
          elseif line:match('^Funktionalit') or line:match('^Feature:') then
            feature_tags = pending
            if feature_tags then
              for tag in feature_tags:gmatch('@(DCSRE?%-%d+)') do
                if want[tag] then
                  story_hit = true
                  matched_tickets[tag] = true
                end
              end
            end
            pending = nil
          elseif line:match('^Szenario') or line:match('^Scenario') then
            local name = line:gsub('^[%a%s]+:%s*', '')
            -- erster Tag der Szenario-Zeile = Xray-Test-Ticket
            local test_id = pending and pending:match('@(DCSRE?%-%d+)') or '?'
            table.insert(file_entries, {
              test_id = test_id,
              name = name,
              rel = rel,
              file = abs,
              line = i,
            })
            pending = nil
          end
        end

        if story_hit and #file_entries > 0 then
          hit_files = hit_files + 1
          for _, e in ipairs(file_entries) do table.insert(entries, e) end
        end
      end
    end
  end

  local untagged = {}
  for _, t in ipairs(tickets) do
    if not matched_tickets[t] then table.insert(untagged, t) end
  end

  table.sort(entries, function(a, b)
    if a.rel ~= b.rel then return a.rel < b.rel end
    return a.line < b.line
  end)
  return entries, hit_files, untagged
end

-- Cypress-Lauf ueber die Test-Ticket-Tags der gewaehlten Szenarien.
-- --spec waehlt die Dateien, --env tags waehlt die Szenarien DARIN -- beides noetig,
-- sonst liefen alle Szenarien der getroffenen Dateien mit (gleiche Logik wie ret).
local function run_e2e_entries(entries, label)
  local cypress = get_cypress_path_windows()
  if not cypress then return end

  local seen_spec, specs, seen_tag, tags = {}, {}, {}, {}
  for _, e in ipairs(entries) do
    local spec = 'e2e/' .. e.rel
    if not seen_spec[spec] then seen_spec[spec] = true; table.insert(specs, spec) end
    if e.test_id ~= '?' and not seen_tag[e.test_id] then
      seen_tag[e.test_id] = true
      table.insert(tags, '@' .. e.test_id)
    end
  end
  if #tags == 0 then
    vim.notify('Kein Szenario mit Test-Ticket-Tag -- nichts zu starten', vim.log.levels.WARN)
    return
  end

  local tag_expr = table.concat(tags, ' or ')
  local cmd = string.format(
    'powershell.exe -Command "Set-Location \'%s\'; npx cypress run --spec \'%s\' --env tags=\'%s\' --browser chrome"',
    cypress, table.concat(specs, ','), tag_expr)

  vim.notify(string.format('[DCSRE] E2E %s: %d Szenario(en) in %d Spec(s)', label, #tags, #specs),
    vim.log.levels.INFO, { timeout = 6000 })

  local Terminal = require('toggleterm.terminal').Terminal
  Terminal:new({
    cmd = cmd,
    id = 33,
    direction = 'horizontal',
    close_on_exit = false,
  }):toggle()
end

local function dirty_e2e(run_all)
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Dirty E2E only for DCSRE', vim.log.levels.WARN)
    return
  end
  local tickets = branch_tickets()
  if #tickets == 0 then
    vim.notify('Keine DCSRE-Nummer in Branchname oder Commit-Betreffs gefunden', vim.log.levels.WARN)
    return
  end

  local entries, n_files, untagged = e2e_scenarios_for(tickets)
  if not entries then return end

  if #entries == 0 then
    -- "Story nicht getaggt" ist etwas anderes als "keine Tests" -- das muss man sehen,
    -- sonst sucht man den Fehler an der falschen Stelle (Fall DCSRE-258).
    vim.notify(string.format(
      'Keine E2E-Szenarien fuer %s.\nKeine .feature-Datei traegt diese Nummer auf Feature-Ebene --\ndie Story ist (noch) nicht getaggt, nicht "ungetestet".',
      table.concat(tickets, ', ')), vim.log.levels.WARN, { timeout = 10000 })
    return
  end

  local label = table.concat(tickets, ', ')
  if #untagged > 0 then
    vim.notify('Ohne Treffer (nicht getaggt): ' .. table.concat(untagged, ', '),
      vim.log.levels.INFO, { timeout = 6000 })
  end

  if run_all then
    run_e2e_entries(entries, label .. ' ALLE')
  else
    pick_and_run_tests(
      string.format('E2E %s — %d Szenarien in %d Spec(s) | Tab=mehrere, Enter=starten',
        label, #entries, n_files),
      entries,
      function(sel) run_e2e_entries(sel, label) end,
      function(e)
        return {
          value = e,
          display = string.format('%-12s %s    (%s)', e.test_id, e.name, e.rel),
          ordinal = e.test_id .. ' ' .. e.name .. ' ' .. e.rel,
        }
      end)
  end
end

vim.keymap.set('n', '<leader>sDte', function() dirty_e2e(false) end,
  { desc = '[S]earch [D]irty [T]ests [e]2e | Picker: Szenarien der Branch-Story (Tab=mehrere)' })
vim.keymap.set('n', '<leader>sDtE', function() dirty_e2e(true) end,
  { desc = '[S]earch [D]irty [T]ests [E]2E ALL | alle Szenarien der Branch-Story sofort starten' })

-- ---------------------------------------------------------------------------
-- Ticket-E2E: sDtt / sDtT — NUR die Szenarien, die die Commits eines Tickets geaendert haben
--
-- sDte/sDtE gehen ueber den Story-Tag auf Feature-Ebene und treffen damit ganze
-- Sammel-Dateien. Hier ist die Bruecke die Commit-Serie (wie sDH):
--
--   DCSRE-nnn  ->  alle Commits mit der Nummer im eigenen Stand  ->  deren .feature-Dateien
--             ->  git blame: welche Zeilen stammen heute noch aus diesen Commits
--             ->  das Szenario (inkl. Tags + Beispiele), in dem die Zeile steht
--
-- Leere Eingabe = Tickets des Branches; dann zaehlen auch uncommittete Aenderungen
-- an .feature-Dateien mit. Geaenderter Hintergrund = alle Szenarien der Datei.
-- Geaenderte Steps/Seitenobjekte/Mocks lassen sich keinem Szenario zuordnen -- sie
-- werden nur gezaehlt und gemeldet.

-- Gemeinsamer Parser (sDtt/sDtT und sDtEe/sDtEE): .feature-Zeilen -> Bloecke
-- (Kopf, Hintergrund, Szenarien -- jeweils ab der ersten Tag-Zeile davor) + Tags der Feature-Ebene.
local function feature_blocks(lines)
  local blocks, tag_start, feature_tags = {}, nil, {}
  for i, raw in ipairs(lines) do
    local line = raw:gsub('^[ \t]+', ''):gsub('[\r ]+$', '')
    if line:match('^@') then
      tag_start = tag_start or i
    elseif line:match('^Szenario') or line:match('^Scenario') then
      table.insert(blocks, { kind = 'scenario', start = tag_start or i, line = i,
        name = line:gsub('^[%a%s]+:%s*', ''),
        -- erster Tag ueber dem Szenario = Xray-Test-Ticket (wie e2e_scenarios_for)
        test_id = tag_start and table.concat(vim.list_slice(lines, tag_start, i - 1), ' '):match('@(DCSRE?%-%d+)') or '?' })
      tag_start = nil
    elseif line:match('^Hintergrund') or line:match('^Grundlage') or line:match('^Background') then
      table.insert(blocks, { kind = 'background', start = i })
      tag_start = nil
    elseif line:match('^Funktionalit') or line:match('^Feature:') or line:match('^Regel') or line:match('^Rule:') then
      if tag_start and (line:match('^Funktionalit') or line:match('^Feature:')) then
        for t in table.concat(vim.list_slice(lines, tag_start, i - 1), ' '):gmatch('@(DCSRE?%-%d+)') do
          table.insert(feature_tags, t)
        end
      end
      table.insert(blocks, { kind = 'header', start = tag_start or i })
      tag_start = nil
    elseif line ~= '' and not line:match('^#') then
      tag_start = nil
    end
  end
  for k, b in ipairs(blocks) do
    b.stop = blocks[k + 1] and blocks[k + 1].start - 1 or #lines
  end
  return blocks, feature_tags
end

-- Szenarien, in deren Block eine markierte Zeile liegt. why[lnum] = Herkunftstext.
-- Leer- und Kommentarzeilen zaehlen nicht: eine eingefuegte Leerzeile zwischen zwei
-- Szenarien wuerde sonst das VORHERIGE (unveraenderte) Szenario mit erfassen.
-- Geaenderter Hintergrund = alle Szenarien der Datei.
local function scenarios_hit(abs, e2e_rel, lines, why)
  local blocks = feature_blocks(lines)
  local background_hit
  for _, b in ipairs(blocks) do
    for i = b.start, b.stop do
      local t = vim.trim(lines[i] or '')
      if why[i] and t ~= '' and not t:match('^#') then b.why = why[i]; break end
    end
    if b.kind == 'background' and b.why then background_hit = b.why end
  end
  local out = {}
  for _, b in ipairs(blocks) do
    if b.kind == 'scenario' and (b.why or background_hit) then
      table.insert(out, {
        test_id = b.test_id, name = b.name, rel = e2e_rel, file = abs, line = b.line,
        why = b.why or ('Hintergrund ' .. background_hit),
      })
    end
  end
  return out
end

local function ticket_e2e_scenarios(tickets, with_uncommitted)
  local cwd = vim.fn.getcwd()
  local base = vim.g.project_git_base or 'origin/develop'
  local function git(args)
    local r = vim.system(vim.list_extend({ 'git', '-C', cwd, '-c', 'core.quotepath=false' }, args), { text = true }):wait()
    return r.code == 0 and (r.stdout or '') or nil
  end

  -- eine git-log-Abfrage, mehrere --grep sind ODER-verknuepft
  local grep = {}
  for _, t in ipairs(tickets) do
    table.insert(grep, '--grep=' .. t .. '([^0-9]|$)') -- DCSRE-12 trifft nicht DCSRE-120
  end
  local function log(range)
    return git(vim.list_extend(vim.list_extend(range, { '--no-merges', '-E', '-i', '--format=%H%x09%h' }), grep))
  end
  local out = log({ 'log', 'HEAD', base }) or log({ 'log', 'HEAD' })
  if not out then
    vim.notify('git log fehlgeschlagen', vim.log.levels.ERROR)
    return nil
  end

  local short_of, n_commits, outside = {}, 0, 0
  for line in out:gmatch('[^\n]+') do
    local sha, short = line:match('^(%x+)\t(%x+)$')
    if sha then
      if vim.system({ 'git', '-C', cwd, 'merge-base', '--is-ancestor', sha, 'HEAD' }):wait().code == 0 then
        short_of[sha] = short
        n_commits = n_commits + 1
      else
        outside = outside + 1
      end
    end
  end

  -- Dateien sammeln: .feature getrennt von sonstigen E2E-Dateien (Steps, Seitenobjekte, Mocks)
  local features, seen, other = {}, {}, {}
  local function add_file(rel)
    local low = rel:lower()
    if not low:find('cypress/', 1, true) or low:find('/screenshots/', 1, true) then return end
    if seen[rel] or vim.fn.filereadable(cwd .. '/' .. rel) == 0 then return end
    seen[rel] = true
    if low:match('%.feature$') then table.insert(features, rel) else table.insert(other, rel) end
  end
  for sha in pairs(short_of) do
    for rel in (git({ 'show', '--name-only', '--format=', sha }) or ''):gmatch('[^\n]+') do add_file(rel) end
  end
  local untracked = {}
  if with_uncommitted then
    for rel in (git({ 'diff', '--name-only', 'HEAD' }) or ''):gmatch('[^\n]+') do add_file(rel) end
    for rel in (git({ 'ls-files', '--others', '--exclude-standard' }) or ''):gmatch('[^\n]+') do
      untracked[rel] = true
      add_file(rel)
    end
  end

  local ZERO = string.rep('0', 40)
  local entries = {}
  for _, rel in ipairs(features) do
    local e2e_rel = rel:match('[Cc]ypress/e2e/(.+)$')
    local abs = vim.fn.fnamemodify(cwd .. '/' .. rel, ':p')
    local lines = vim.fn.readfile(abs)
    -- Zeile -> Herkunft ('a1b2c3d' oder 'uncommittet'), nur fuer Ticket- bzw. eigene Zeilen
    local why = {}
    if untracked[rel] then
      for i = 1, #lines do why[i] = 'neu' end
    else
      local blame = git({ 'blame', '--porcelain', '--', rel }) or ''
      for bl in blame:gmatch('[^\n]+') do
        local sha, final = bl:match('^(%x+) %d+ (%d+)')
        if sha and #sha == 40 then
          if short_of[sha] then
            why[tonumber(final)] = short_of[sha]
          elseif with_uncommitted and sha == ZERO then
            why[tonumber(final)] = 'uncommittet'
          end
        end
      end
    end

    if e2e_rel and next(why) then
      vim.list_extend(entries, scenarios_hit(abs, e2e_rel, lines, why))
    end
  end

  table.sort(entries, function(a, b)
    if a.rel ~= b.rel then return a.rel < b.rel end
    return a.line < b.line
  end)
  return entries, { commits = n_commits, outside = outside, features = #features, other = other }
end

local function ticket_e2e(run_all)
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Ticket-E2E only for DCSRE', vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = 'E2E fuer Ticket (z.B. 368 oder DCSRE-368, leer = Branch-Tickets + uncommittet): ' }, function(inp)
    if inp == nil then return end
    local tickets, with_uncommitted = {}, false
    for nr in inp:gmatch('(%d+)') do table.insert(tickets, 'DCSRE-' .. nr) end
    if #tickets == 0 then
      tickets, with_uncommitted = branch_tickets(), true
      if #tickets == 0 then
        vim.notify('Keine DCSRE-Nummer in Branchname oder Commit-Betreffs -- Nummer eingeben', vim.log.levels.WARN)
        return
      end
    end
    local label = table.concat(tickets, ', ')

    local entries, info = ticket_e2e_scenarios(tickets, with_uncommitted)
    if not entries then return end

    local notes = {}
    if info.outside > 0 then
      table.insert(notes, string.format('%d Commit(s) nur in der Base, nicht in deinem Stand', info.outside))
    end
    if #info.other > 0 then
      local names = {}
      for i = 1, math.min(#info.other, 6) do names[i] = vim.fn.fnamemodify(info.other[i], ':t') end
      table.insert(notes, string.format('Ausserdem %d geaenderte E2E-Datei(en) ohne Szenario-Zuordnung\n(Steps/Seitenobjekte/Mocks -- wirken evtl. auf weitere Szenarien):\n  %s%s',
        #info.other, table.concat(names, ', '), #info.other > 6 and ', ...' or ''))
    end

    if #entries == 0 then
      vim.notify(string.format('%s: %d Commit(s)%s, aber kein geaendertes Szenario in .feature-Dateien.%s',
        label, info.commits, with_uncommitted and ' + uncommittet' or '',
        #notes > 0 and ('\n' .. table.concat(notes, '\n')) or ''), vim.log.levels.WARN, { timeout = 12000 })
      return
    end
    if #notes > 0 then
      vim.notify(table.concat(notes, '\n'), vim.log.levels.INFO, { timeout = 10000 })
    end

    local untagged = 0
    for _, e in ipairs(entries) do
      if e.test_id == '?' then untagged = untagged + 1 end
    end
    if untagged > 0 then
      vim.notify(string.format('%d Szenario(s) ohne Test-Ticket-Tag -- per Tag nicht startbar (im Picker mit ? markiert)', untagged),
        vim.log.levels.WARN, { timeout = 8000 })
    end

    if run_all then
      run_e2e_entries(entries, label .. ' geaendert')
    else
      pick_and_run_tests(
        string.format('E2E geaendert durch %s — %d Szenario(en), %d Commit(s) | Tab=mehrere, Enter=starten',
          label, #entries, info.commits),
        entries,
        function(sel) run_e2e_entries(sel, label .. ' geaendert') end,
        function(e)
          return {
            value = e,
            display = string.format('%-12s %s    (%s)  [%s]', e.test_id, e.name, e.rel, e.why),
            ordinal = e.test_id .. ' ' .. e.name .. ' ' .. e.rel,
          }
        end)
    end
  end)
end

vim.keymap.set('n', '<leader>sDtt', function() ticket_e2e(false) end,
  { desc = '[S]earch [D]irty [T]ests [t]icket-E2E | Picker: nur Szenarien, die die Commits von DCSRE-nr geaendert haben' })
vim.keymap.set('n', '<leader>sDtT', function() ticket_e2e(true) end,
  { desc = '[S]earch [D]irty [T]ests [T]icket-E2E ALL | alle von DCSRE-nr geaenderten Szenarien sofort starten' })

-- ---------------------------------------------------------------------------
-- Dirty-E2E aus den DATEIEN: sDtEe (nur dirty) / sDtEE (dirty + Familie)
--
-- Wurzel sind die geaenderten Cypress-Dateien vs Merge-Base (committet + uncommittet +
-- neu), nicht der Branchname -- so klappt es auch bei Bugfix-Tickets, die nirgends
-- als Tag stehen.
--
--   direkt:   geaenderte Zeilen in .feature  ->  das Szenario drumherum
--   indirekt: geaenderte Steps/Seitenobjekte/Factories/Mocks  ->  wer importiert sie
--             (bis 3 Ebenen)  ->  Step-Ordner X/  ->  Szenarien aus X.feature
--   Familie:  Story-Tags (Feature-Ebene) aller betroffenen .feature  ->  alle Szenarien
--             der Dateien mit diesen Story-Tags (wie sDtE, aber Tickets aus den Dateien)
--
-- Ein Hilfsdatei-Diff zaehlt nur, wenn er bestehende Zeilen AENDERT (+ und -):
-- reines Hinzufuegen (neue Funktion) oder reines Entfernen aendert nichts fuer
-- bestehende Nutzer -- sonst wuerde z.B. ids.ts jedes Szenario mitziehen.

local function dirty_cypress_scenarios(with_family)
  local cwd = vim.fn.getcwd()
  local base = vim.g.project_git_base or 'origin/develop'
  local cypress_root = cwd .. '/Sources/Tests/Cypress'
  local function git(args)
    local r = vim.system(vim.list_extend({ 'git', '-C', cwd, '-c', 'core.quotepath=false' }, args), { text = true }):wait()
    return r.code == 0 and (r.stdout or '') or nil
  end
  local function e2e_rel_of(path)
    local r = path:gsub('\\', '/'):match('[Cc]ypress/e2e/(.+)$')
    return r
  end

  local mb = vim.trim(git({ 'merge-base', base, 'HEAD' }) or '')
  if mb == '' then
    vim.notify('Keine Merge-Base mit ' .. base, vim.log.levels.ERROR)
    return nil
  end

  local changed, seen, untracked = {}, {}, {}
  local function add(rel)
    local low = rel:lower()
    if not low:find('cypress/', 1, true) or low:find('/screenshots/', 1, true) then return end
    if seen[rel] or vim.fn.filereadable(cwd .. '/' .. rel) == 0 then return end
    seen[rel] = true
    table.insert(changed, rel)
  end
  for rel in (git({ 'diff', '--name-only', mb }) or ''):gmatch('[^\n]+') do add(rel) end
  for rel in (git({ 'ls-files', '--others', '--exclude-standard' }) or ''):gmatch('[^\n]+') do
    untracked[rel] = true
    add(rel)
  end

  local entries, keyset = {}, {}
  local function push(list)
    for _, e in ipairs(list) do
      local k = e.file:lower() .. ':' .. e.line
      if not keyset[k] then keyset[k] = true; table.insert(entries, e) end
    end
  end

  local touched_features = {} -- abs -> lines (direkt oder indirekt), fuer die Familie
  local helpers, ignored = {}, {}
  local n_direct = 0

  for _, rel in ipairs(changed) do
    local abs = vim.fn.fnamemodify(cwd .. '/' .. rel, ':p')
    if rel:lower():match('%.feature$') then
      local lines = vim.fn.readfile(abs)
      local why = {}
      if untracked[rel] then
        for i = 1, #lines do why[i] = 'neu' end
      else
        for s, c in (git({ 'diff', '-U0', mb, '--', rel }) or ''):gmatch('\n@@ %-[%d,]+ %+(%d+),?(%d*) @@') do
          s, c = tonumber(s), tonumber(c ~= '' and c or '1')
          if c == 0 then
            -- reine Loeschung: zaehlt fuer die Zeilen davor/danach
            why[s] = why[s] or 'geloescht'
            why[s + 1] = why[s + 1] or 'geloescht'
          else
            for i = s, s + c - 1 do why[i] = 'geaendert' end
          end
        end
      end
      local e2e_rel = e2e_rel_of(rel)
      if e2e_rel and next(why) then
        local hit = scenarios_hit(abs, e2e_rel, lines, why)
        n_direct = n_direct + #hit
        push(hit)
        touched_features[abs] = lines
      end
    elseif rel:lower():match('%.[jt]s$') then
      local numstat = git({ 'diff', '--numstat', mb, '--', rel }) or ''
      local a, d = numstat:match('^(%d+)%s+(%d+)')
      a, d = tonumber(a or 0), tonumber(d or 0)
      if untracked[rel] then
        table.insert(ignored, vim.fn.fnamemodify(rel, ':t') .. ' (neu)')
      elseif a > 0 and d > 0 then
        table.insert(helpers, abs)
      else
        table.insert(ignored, vim.fn.fnamemodify(rel, ':t') .. (a > 0 and ' (nur hinzugefuegt)' or ' (nur entfernt)'))
      end
    end
  end

  -- Indirekt: Import-Kette rueckwaerts (bis 3 Ebenen), Step-Ordner X/ -> X.feature
  local via = {} -- feature abs -> Hilfsdatei-Name
  local visited = {}
  local frontier = {}
  for _, h in ipairs(helpers) do
    visited[h:lower()] = true
    table.insert(frontier, { file = h, root = vim.fn.fnamemodify(h, ':t') })
  end
  for _ = 1, 3 do
    local next_frontier = {}
    for _, f in ipairs(frontier) do
      local feat = vim.fn.fnamemodify(f.file, ':h') .. '.feature'
      if vim.fn.filereadable(feat) == 1 then
        feat = vim.fn.fnamemodify(feat, ':p')
        via[feat] = via[feat] or f.root
      end
      local name = vim.fn.fnamemodify(f.file, ':t:r')
      local r = vim.system({ 'rg', '-l', '-g', '*.ts', '-g', '!**/screenshots/**',
        '-e', '/' .. vim.pesc(name):gsub('%%', '\\') .. '[\'"]', cypress_root }, { text = true }):wait()
      for user in (r.stdout or ''):gmatch('[^\r\n]+') do
        local key = vim.fn.fnamemodify(user, ':p'):lower()
        if not visited[key] then
          visited[key] = true
          table.insert(next_frontier, { file = vim.fn.fnamemodify(user, ':p'), root = f.root })
        end
      end
    end
    frontier = next_frontier
  end
  local n_indirect = 0
  for feat, root in pairs(via) do
    local e2e_rel = e2e_rel_of(feat)
    if e2e_rel then
      local lines = vim.fn.readfile(feat)
      local all = {}
      for i = 1, #lines do all[i] = 'indirekt: ' .. root end
      local before = #entries
      push(scenarios_hit(feat, e2e_rel, lines, all))
      n_indirect = n_indirect + (#entries - before)
      touched_features[feat] = touched_features[feat] or lines
    end
  end

  -- Familie: Story-Tags der betroffenen Dateien -> alle Szenarien der Dateien mit diesen Tags
  local family_tags, n_family = {}, 0
  if with_family then
    local tseen = {}
    for _, lines in pairs(touched_features) do
      local _, tags = feature_blocks(lines)
      for _, t in ipairs(tags) do
        if not tseen[t] then tseen[t] = true; table.insert(family_tags, t) end
      end
    end
    if #family_tags > 0 then
      local fam = e2e_scenarios_for(family_tags) or {}
      for _, e in ipairs(fam) do e.why = 'Familie' end
      local before = #entries
      push(fam)
      n_family = #entries - before
    end
  end

  table.sort(entries, function(a, b)
    if a.rel ~= b.rel then return a.rel < b.rel end
    return a.line < b.line
  end)
  return entries, {
    direct = n_direct, indirect = n_indirect, family = n_family, family_tags = family_tags,
    helpers = helpers, ignored = ignored, n_changed = #changed,
  }
end

local function dirty_cypress_e2e(with_family)
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Dirty E2E only for DCSRE', vim.log.levels.WARN)
    return
  end
  local entries, info = dirty_cypress_scenarios(with_family)
  if not entries then return end

  local helper_names = {}
  for _, h in ipairs(info.helpers) do table.insert(helper_names, vim.fn.fnamemodify(h, ':t')) end
  local msg = {
    string.format('%d geaenderte Cypress-Datei(en) vs Merge-Base', info.n_changed),
    string.format('  direkt geaendert: %d Szenario(en)', info.direct),
    string.format('  indirekt (ueber %s): %d', #helper_names > 0 and table.concat(helper_names, ', ') or '-', info.indirect),
  }
  if with_family then
    table.insert(msg, string.format('  Familie (%s): %d', #info.family_tags > 0 and table.concat(info.family_tags, ', ') or 'keine Story-Tags', info.family))
  end
  if #info.ignored > 0 then
    table.insert(msg, '  ohne Wirkung auf Bestehendes: ' .. table.concat(info.ignored, ', '))
  end
  vim.notify(table.concat(msg, '\n'), vim.log.levels.INFO, { timeout = 12000 })

  if #entries == 0 then
    vim.notify('Keine betroffenen E2E-Szenarien -- nichts zu starten', vim.log.levels.WARN)
    return
  end
  local untagged = 0
  for _, e in ipairs(entries) do
    if e.test_id == '?' then untagged = untagged + 1 end
  end
  if untagged > 0 then
    vim.notify(string.format('%d Szenario(s) ohne Test-Ticket-Tag -- per Tag nicht startbar', untagged), vim.log.levels.WARN)
  end
  run_e2e_entries(entries, with_family and 'dirty + Familie' or 'dirty')
end

vim.keymap.set('n', '<leader>sDtEe', function() dirty_cypress_e2e(false) end,
  { desc = '[S]earch [D]irty [T]ests [E]2E [e]xakt | geaenderte Szenarien + indirekt ueber geaenderte Steps/Pages/Factories/Mocks sofort starten' })
vim.keymap.set('n', '<leader>sDtEE', function() dirty_cypress_e2e(true) end,
  { desc = '[S]earch [D]irty [T]ests [E]2E [E] Familie | wie sDtEe + alle Szenarien der Story-Familie (Tags aus den betroffenen Dateien)' })

-- ---------------------------------------------------------------------------
-- <leader>xT — Integrationstest IM DEBUGGER starten (Breakpoints, Variablen ansehen)
--
-- Die Luecke, die das schliesst: DAP kann bisher nur ATTACHEN (xc: an den laufenden
-- WebHost oder per Prozess-Picker). Ein Test laeuft aber in einem eigenen, kurzlebigen
-- testhost-Prozess -- den kann man nicht vorher auswaehlen, weil es ihn noch nicht gibt.
--
-- Der Weg: VSTEST_HOST_DEBUG=1 laesst den testhost beim Start ANHALTEN und seine PID
-- ausgeben. Das Skript schreibt sie in eine Datei, Neovim pollt darauf und haengt
-- netcoredbg automatisch an -- kein PID-Abtippen, kein Rider noetig.
--
-- Wichtig: OHNE --no-build. Der Debugger braucht aktuelle Symbole (.pdb); mit einem
-- veralteten Build stehen Breakpoints auf den falschen Zeilen.
--
-- Bewusst kein Thread-Prompt wie bei rif/riE: beim Debuggen laeuft genau ein Test,
-- Parallelitaet wuerde die Sitzung nur unuebersichtlich machen (maxParallelThreads=1).
local function debug_integration_entries(entries)
  if #entries ~= 1 then
    vim.notify(string.format(
      'Debuggen geht nur mit GENAU EINEM Test (%d gewaehlt).\nMehrere Tests wuerden sich Breakpoints und Container teilen.', #entries),
      vim.log.levels.WARN, { timeout = 8000 })
    return
  end
  local entry = entries[1]
  local filter_str = build_fqn_filter(entries, false)

  local ok_dap, dap = pcall(require, 'dap')
  if not ok_dap then
    vim.notify('nvim-dap nicht verfuegbar', vim.log.levels.ERROR)
    return
  end

  -- Threads auf 1: beim Debuggen soll nichts parallel laufen.
  if not set_xunit_threads(1) then return end

  local temp = tests_temp()
  local pid_file = temp .. '\\it-debug-pid.txt'
  local test_dir = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local script_path = temp .. '\\debug-it.ps1'

  -- Die PID steht in einer Zeile wie "Process Id: 12345, Name: testhost".
  -- Tee-Object, damit die Ausgabe im Terminal SICHTBAR bleibt und trotzdem parsbar ist.
  local script = string.format([[$ErrorActionPreference = "Continue"
$pidFile = "%s"
if (Test-Path $pidFile) { Remove-Item $pidFile -Force }
$env:VSTEST_HOST_DEBUG = "1"
Write-Host "=== Debug-Lauf: warte auf testhost-PID ..." -ForegroundColor Cyan
dotnet test "%s" --filter "%s" --logger "console;verbosity=detailed" 2>&1 | ForEach-Object {
    $line = $_
    Write-Host $line
    # NUR EINMAL schreiben: vstest gibt die "Process Id"-Zeile mehrfach aus. Ein zweiter
    # Schreibvorgang waehrend Neovim schon attached kollidiert mit der laufenden Session.
    if (-not $script:pidWritten -and $line -match 'Process\s+Id:\s*(\d+)') {
        $script:pidWritten = $true
        Set-Content -Path $pidFile -Value $Matches[1] -Encoding ascii
        Write-Host ("=== PID " + $Matches[1] + " -> Neovim haengt den Debugger an ...") -ForegroundColor Green
    }
}
$env:VSTEST_HOST_DEBUG = $null
Write-Host ""
Write-Host "=== Debug-Lauf beendet." -ForegroundColor Cyan
]], pid_file, test_dir, filter_str)

  local f = io.open(script_path, 'w')
  if not f then
    vim.notify('Konnte Debug-Skript nicht schreiben: ' .. script_path, vim.log.levels.ERROR)
    return
  end
  f:write(script)
  f:close()

  vim.notify(string.format('[DEBUG] %s.%s\nBaut neu (fuer aktuelle .pdb) und startet -- Attach folgt automatisch.',
    entry.class, entry.method), vim.log.levels.INFO, { timeout = 8000 })

  local Terminal = require('toggleterm.terminal').Terminal
  Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 43,
    on_exit = function()
      set_xunit_threads(1)
    end,
  }):toggle()

  -- Auf die PID-Datei warten. 180s, weil der erste Lauf baut UND die Container
  -- (MSSQL, MinIO, Gotenberg) hochfaehrt -- das dauert laut Lane-Doku ~30s plus Build.
  local waited, step = 0, 500
  local timer = vim.loop.new_timer()
  timer:start(step, step, vim.schedule_wrap(function()
    waited = waited + step
    local pid
    if vim.fn.filereadable(pid_file) == 1 then
      local lines = vim.fn.readfile(pid_file)
      -- Klammern sind PFLICHT: gsub liefert zwei Werte (Ergebnis, Anzahl Ersetzungen).
      -- Ohne sie wird daraus tonumber("36980", 0) -- die 0 gilt als Zahlenbasis und
      -- wirft "bad argument #2 to 'tonumber' (base out of range)".
      local cleaned = ((lines[1] or ''):gsub('%s', ''))
      pid = tonumber(cleaned)
    end
    if pid then
      timer:stop()
      timer:close()
      -- Datei weg, damit ein spaeterer Lauf nicht die alte PID findet.
      pcall(vim.fn.delete, pid_file)

      local ok_run, err_run = pcall(dap.run, {
        type = 'coreclr',
        name = 'Debug Integration Test: ' .. entry.class .. '.' .. entry.method,
        request = 'attach',
        processId = pid,
      })
      if not ok_run then
        vim.notify('[DEBUG] Attach fehlgeschlagen: ' .. tostring(err_run), vim.log.levels.ERROR, { timeout = 10000 })
        return
      end

      -- DAP meldet Adapter-Fehler nur ins Log. Kurz nachfassen, ob wirklich eine
      -- Session steht -- sonst wartet man vor einem haengenden Terminal und weiss nicht,
      -- dass gar nichts passiert ist.
      vim.defer_fn(function()
        if dap.session() then
          vim.notify(string.format('[DEBUG] An testhost PID %d angehaengt.\n<leader>xc = weiter bis zum Breakpoint, <leader>xh = Wert ansehen.', pid),
            vim.log.levels.INFO, { timeout = 10000 })
        else
          vim.notify(string.format('[DEBUG] Keine Debug-Session trotz PID %d.\nDetails: %s\n(:DapShowLog oeffnet das Log)',
            pid, vim.fn.stdpath('cache') .. '/dap.log'), vim.log.levels.ERROR, { timeout = 15000 })
        end
      end, 3000)
    elseif waited >= 180000 then
      timer:stop()
      timer:close()
      vim.notify('[DEBUG] Keine testhost-PID nach 180s.\nLaeuft der Build noch? Terminal 43 zeigt die Ausgabe.',
        vim.log.levels.WARN, { timeout = 10000 })
    end
  end))
end

vim.keymap.set('n', '<leader>xT', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Nur fuer DCSRE', vim.log.levels.WARN)
    return
  end
  local test_root = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
  local prefix_fwd = (test_root:gsub('\\', '/')) .. '/'
  local files = vim.fn.globpath(test_root, '**/*.cs', false, true)
  local entries = scan_test_methods(files, prefix_fwd)
  if #entries == 0 then
    vim.notify('Keine [Fact]/[Theory]-Tests gefunden unter ' .. test_root, vim.log.levels.ERROR)
    return
  end
  pick_and_run_tests(
    string.format('DEBUG Integrationstest (%d) — Enter = im Debugger starten (nur EINER)', #entries),
    entries,
    function(sel) debug_integration_entries(sel) end)
end, { desc = 'Debug: Integration[T]est im Debugger starten (Picker -> Attach automatisch)' })

-- <leader>ris - Run Integration Search (all tests from last TRX, Telescope picker)
vim.keymap.set('n', '<leader>ris', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('Integration Tests only for DCSRE', vim.log.levels.WARN)
    return
  end

  local temp = tests_temp()
  if vim.fn.filereadable(temp .. '\\it-latest.trx') == 0 then
    vim.notify('No TRX results found. Run <leader>rim or <leader>rid first!', vim.log.levels.WARN)
    return
  end

  local all_results = parse_trx_results()
  if #all_results == 0 then
    vim.notify('No test results found in TRX.', vim.log.levels.WARN)
    return
  end

  telescope_test_picker('Integration Tests (' .. #all_results .. ') | Tab=select, Enter=re-run', all_results)
end, { desc = '[DEPRECATED -> rTS] [R]un [I]ntegration [S]earch | Telescope picker (liest it-latest.trx)' })

-- Run Backend Build (clean + build) - works for DCSRE and CENCOCD
vim.keymap.set('n', '<leader>rbb', function()
  local build_target
  if vim.g.project_name == 'DCSRE' then
    build_target = vim.g.project_backend_windows
  elseif vim.g.project_name == 'CENCOCD' then
    build_target = vim.g.project_docker_root_windows .. '\\CenCoCo.sln'
  else
    vim.notify('Backend Build: unknown project', vim.log.levels.WARN)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local cmd = 'dotnet clean "' .. build_target .. '" && dotnet build "' .. build_target .. '"'
  local build = Terminal:new({
    cmd = cmd,
    direction = 'horizontal',
    close_on_exit = false,
    count = 44,
  })
  build:toggle()
  vim.notify('[' .. vim.g.project_name .. '] Backend clean + build gestartet', vim.log.levels.INFO)
end, { desc = '[R]un [B]ackend [B]uild [C]lean | dotnet clean && dotnet build' })

-- Run ManualTestRunner (Docker profile) - assumes MockServer is already running in Docker
vim.keymap.set('n', '<leader>rmd', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('ManualTestRunner only for DCSRE', vim.log.levels.WARN)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local project = vim.g.project_backend_windows .. '\\VDEK.DCSP.DIC.MockServer.ManualTestRunner'
  local cmd = 'dotnet run --project "' .. project .. '" --launch-profile docker'
  local runner = Terminal:new({
    cmd = cmd,
    direction = 'horizontal',
    close_on_exit = false,
    count = 42,
  })
  runner:toggle()
  vim.notify('[DCSRE] ManualTestRunner (Docker) gestartet', vim.log.levels.INFO)
end, { desc = '[R]un [M]ock [D]ocker | dotnet run --project ManualTestRunner --launch-profile docker' })

-- Run ManualTestRunner (Local profile) - assumes MockServer is already running locally
vim.keymap.set('n', '<leader>rml', function()
  if vim.g.project_name ~= 'DCSRE' then
    vim.notify('ManualTestRunner only for DCSRE', vim.log.levels.WARN)
    return
  end
  local Terminal = require('toggleterm.terminal').Terminal
  local project = vim.g.project_backend_windows .. '\\VDEK.DCSP.DIC.MockServer.ManualTestRunner'
  local cmd = 'dotnet run --project "' .. project .. '" --launch-profile https'
  local runner = Terminal:new({
    cmd = cmd,
    direction = 'horizontal',
    close_on_exit = false,
    count = 43,
  })
  runner:toggle()
  vim.notify('[DCSRE] ManualTestRunner (Local) gestartet', vim.log.levels.INFO)
end, { desc = '[R]un [M]ock [L]ocal | dotnet run --project ManualTestRunner --launch-profile https' })

-- === Test-Stufen-System (rT*) — Project-aware (DCSRE + CenCoCo) ===
-- 5 Stufen pro Projekt mit TRX-Integration, Telescope-Picker und Retry
-- DCSRE:   BE Unit → FE Unit → Integration Mock (38T) → Integration DB (8T) → E2E Cypress
-- CenCoCo: Unit → Integration → IsolatedDocker → Blazor System → E2E Playwright
-- Alte ri*/re* bleiben als [DEPRECATED] Fallback.

-- Shared state
local rt_temp = tests_temp()
local rt_trx = rt_temp .. '\\rt-latest.trx'
vim.g.cencoco_headed = false

-- Write PowerShell script: dotnet test + TRX summary (rT* version)
-- stage: optional stage number (1-5) → copies TRX to rt-stage{N}.trx for sT*/fT* pickers
-- merge_stage: optional stage number → merges re-run results back into rt-stage{N}.trx (round-based)
local function write_rt_script(dotnet_cmd, stage, merge_stage)
  local script_path = rt_temp .. '\\run-rt.ps1'
  local stage_copy = ''
  if stage then
    stage_copy = string.format('\nif (Test-Path $trx) { Copy-Item $trx "%s\\rt-stage%d.trx" -Force }', rt_temp, stage)
  end
  local merge_back = ''
  if merge_stage then
    local stage_file = rt_temp .. '\\rt-stage' .. merge_stage .. '.trx'
    merge_back = string.format([[

# Merge re-run results back into stage TRX (round-based convergence)
$stageTrx = "%s"
if ((Test-Path $trx) -and (Test-Path $stageTrx)) {
    [xml]$stageXml = Get-Content $stageTrx
    [xml]$newXml = Get-Content $trx
    $merged = 0
    foreach ($newTest in $newXml.TestRun.Results.UnitTestResult) {
        $match = $stageXml.TestRun.Results.UnitTestResult | Where-Object { $_.testName -eq $newTest.testName }
        if ($match) {
            $match.outcome = $newTest.outcome
            $merged++
        }
    }
    $stageXml.Save($stageTrx)
    $nowGreen = @($newXml.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Passed' }).Count
    $stillRed = @($stageXml.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' }).Count
    Write-Host ""
    Write-Host ("  Merge: {0} Tests aktualisiert, {1} jetzt GRUEN, {2} noch FAILED in Stage {3}" -f $merged, $nowGreen, $stillRed, %d) -ForegroundColor Magenta
    Write-Host "  Hint: fT%d = verbleibende Failed anzeigen" -ForegroundColor DarkGray
}]], stage_file, merge_stage, merge_stage)
  end
  local script = string.format([[$ErrorActionPreference = "Continue"
$trx = "%s"
if (Test-Path $trx) { Remove-Item $trx -Force }
%s --logger "trx;LogFileName=$trx"%s%s
if (Test-Path $trx) {
    Write-Host ""
    Write-Host "===============================" -ForegroundColor Cyan
    [xml]$r = Get-Content $trx
    $all = $r.TestRun.Results.UnitTestResult
    $p = @($all | Where-Object { $_.outcome -eq 'Passed' })
    $f = @($all | Where-Object { $_.outcome -eq 'Failed' })
    $s = @($all | Where-Object { $_.outcome -eq 'NotExecuted' })
    $color = if ($f.Count -gt 0) { 'Red' } else { 'Green' }
    Write-Host ("  PASSED: {0}  FAILED: {1}  SKIPPED: {2}" -f $p.Count, $f.Count, $s.Count) -ForegroundColor $color
    if ($f.Count -gt 0) {
        Write-Host ""
        Write-Host "  FAILED TESTS:" -ForegroundColor Red
        foreach ($t in $f) {
            Write-Host ("  X " + $t.testName) -ForegroundColor Red
            if ($t.Output -and $t.Output.ErrorInfo -and $t.Output.ErrorInfo.Message) {
                $msg = $t.Output.ErrorInfo.Message
                if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + "..." }
                Write-Host ("    " + $msg) -ForegroundColor Yellow
            }
        }
    }
    Write-Host "===============================" -ForegroundColor Cyan
    Write-Host ("  TRX: " + $trx) -ForegroundColor Gray
    Write-Host "  Hint: rTF = Failed | rTS = All (Telescope) | rTR = Retry" -ForegroundColor DarkGray
} else {
    Write-Host "TRX not found - tests may not have run!" -ForegroundColor Red
}]], rt_trx, dotnet_cmd, stage_copy, merge_back)
  local file = io.open(script_path, 'w')
  if file then file:write(script); file:close() end
  return script_path
end

-- Run dotnet test stage with TRX output
local function run_rt_dotnet(label, dotnet_cmd, terminal_id, opts)
  opts = opts or {}

  -- Thread management (DCSRE only)
  if opts.threads and vim.g.project_name == 'DCSRE' then
    if not set_xunit_threads(opts.threads) then return end
    vim.notify('[DCSRE] threads=' .. opts.threads, vim.log.levels.INFO)
  end

  -- Headed mode (CenCoCo Playwright)
  if opts.headed and vim.g.cencoco_headed then
    dotnet_cmd = '$env:HEADED=\\"1\\"; ' .. dotnet_cmd
  end

  local script_path = write_rt_script(dotnet_cmd, opts.stage, opts.merge_stage)
  local on_exit_fn = nil
  if opts.threads and vim.g.project_name == 'DCSRE' then
    on_exit_fn = function()
      set_xunit_threads(1)
      vim.notify('[DCSRE] Reset threads=1', vim.log.levels.INFO)
    end
  end

  local Terminal = require('toggleterm.terminal').Terminal
  local term = Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = terminal_id,
    on_exit = on_exit_fn,
  })
  term:toggle()
  local headed_hint = (opts.headed and vim.g.cencoco_headed) and ' [HEADED]' or ''
  vim.notify('[' .. vim.g.project_name .. '] ' .. label .. headed_hint .. '...', vim.log.levels.INFO)
end

-- Run npm/cypress stage (no TRX)
local function run_rt_npm(label, npm_cmd, cwd, terminal_id)
  local Terminal = require('toggleterm.terminal').Terminal
  local term = Terminal:new({
    cmd = 'powershell.exe -NoProfile -Command "Set-Location \'' .. cwd .. '\'; ' .. npm_cmd .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = terminal_id,
  })
  term:toggle()
  vim.notify('[' .. vim.g.project_name .. '] ' .. label .. '...', vim.log.levels.INFO)
end

-- Parse TRX → Lua table of {outcome, name}
-- trx_path: optional, defaults to rt-latest.trx
local function parse_rt_trx(trx_path)
  trx_path = trx_path or rt_trx
  local parsed_file = rt_temp .. '\\rt-parsed.txt'
  vim.fn.system(
    'powershell.exe -NoProfile -Command "'
      .. "[xml]$r=Get-Content '"
      .. trx_path
      .. "'; $r.TestRun.Results.UnitTestResult | ForEach-Object { $_.outcome + '|' + $_.testName } | Out-File -Encoding UTF8 '"
      .. parsed_file
      .. "'\""
  )
  local lines = vim.fn.readfile(parsed_file)
  local results = {}
  for _, line in ipairs(lines) do
    local trimmed = line:match('^%s*(.-)%s*$')
    if trimmed and trimmed ~= '' then
      local outcome, name = trimmed:match('^(.-)|(.*)')
      if outcome and name then
        table.insert(results, { outcome = outcome, name = name })
      end
    end
  end
  return results
end

-- Get solution path for re-run from Telescope/Retry
local function get_rt_solution()
  if vim.g.project_name == 'DCSRE' then
    return vim.g.project_backend_windows .. '\\VDEK.DCSP.sln'
  elseif vim.g.project_name == 'CENCOCD' then
    return vim.g.project_root_windows .. '\\src\\CenCoCo.sln'
  end
  return nil
end

-- Telescope picker for rT* results (re-run selected on Enter)
-- opts.merge_stage: if set, merges re-run results back into rt-stage{N}.trx (round-based convergence)
local function telescope_rt_picker(title, test_list, opts)
  opts = opts or {}
  local sln = get_rt_solution()
  if not sln then return end

  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')

  pickers.new({}, {
    prompt_title = title,
    finder = finders.new_table({
      results = test_list,
      entry_maker = function(entry)
        local icon = entry.outcome == 'Passed' and 'V ' or entry.outcome == 'Failed' and 'X ' or '- '
        local short = entry.name:gsub('^.*IntegrationTests%.', ''):gsub('^.*%.Tests%.', ''):gsub('^.*%.SystemTests%.', ''):gsub('^.*%.E2ETests%.', '')
        return {
          value = entry.name,
          display = icon .. short,
          ordinal = short,
        }
      end,
    }),
    sorter = require('telescope.config').values.generic_sorter({}),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local picker = action_state.get_current_picker(prompt_bufnr)
        local selections = picker:get_multi_selection()
        if #selections == 0 then
          local entry = action_state.get_selected_entry()
          if entry then selections = { entry } end
        end
        actions.close(prompt_bufnr)
        if #selections == 0 then return end

        local filter_parts = {}
        for _, sel in ipairs(selections) do
          table.insert(filter_parts, 'FullyQualifiedName=' .. sel.value)
        end
        local filter = table.concat(filter_parts, '|')

        local dotnet_cmd = "dotnet test '" .. sln .. "' --filter \"" .. filter .. "\" --logger \"console;verbosity=detailed\""
        run_rt_dotnet('Re-run ' .. #selections .. ' test(s)', dotnet_cmd, 56, { merge_stage = opts.merge_stage })
      end)
      return true
    end,
  }):find()
end

-- === rT1-rT5: Project-aware Stage Keybindings ===

-- <leader>rT1 - Stufe 1: Unit Tests
vim.keymap.set('n', '<leader>rT1', function()
  if vim.g.project_name == 'DCSRE' then
    local sln = vim.g.project_backend_windows .. '\\VDEK.DCSP.sln'
    run_rt_dotnet('Stufe 1: BE Unit Tests',
      "dotnet test '" .. sln .. "' --filter \"(Category!=Database)&(Category!=Storage)&(Category!=Email)&(Category!=Docker)\" --no-build --logger \"console;verbosity=detailed\"",
      50)
  elseif vim.g.project_name == 'CENCOCD' then
    local sln = vim.g.project_root_windows .. '\\src\\CenCoCo.sln'
    run_rt_dotnet('Stufe 1: Unit Tests (Laserpointer)',
      "dotnet test '" .. sln .. "' --filter \"Category!=E2E&Category!=SystemTest&Category!=IsolatedDocker&Category!=IntegrationTests\" --logger \"console;verbosity=detailed\"",
      50, { stage = 1 })
  else
    vim.notify('rT* nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
  end
end, { desc = '[R]un [T]est Stufe [1] | DCSRE: BE Unit | CenCoCo: Unit (Laserpointer)' })

-- <leader>rT2 - Stufe 2: FE Unit (DCSRE) / Integration (CenCoCo)
vim.keymap.set('n', '<leader>rT2', function()
  if vim.g.project_name == 'DCSRE' then
    run_rt_npm('Stufe 2: FE Unit Tests (Jest)', 'npm run test:ci', vim.g.project_frontend, 51)
  elseif vim.g.project_name == 'CENCOCD' then
    local sln = vim.g.project_root_windows .. '\\src\\CenCoCo.sln'
    run_rt_dotnet('Stufe 2: Integration Tests (Scheinwerfer)',
      "dotnet test '" .. sln .. "' --filter \"Category=IntegrationTests\" --logger \"console;verbosity=detailed\"",
      51, { stage = 2 })
  else
    vim.notify('rT* nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
  end
end, { desc = '[R]un [T]est Stufe [2] | DCSRE: FE Unit (Jest) | CenCoCo: Integration (Scheinwerfer)' })

-- <leader>rT3 - Stufe 3: Integration Mock/38T (DCSRE) / IsolatedDocker (CenCoCo)
vim.keymap.set('n', '<leader>rT3', function()
  if vim.g.project_name == 'DCSRE' then
    local it = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
    run_rt_dotnet('Stufe 3: Integration Mock (DicMockServer)',
      "dotnet test '" .. it .. "' --no-build --no-restore --filter \"FullyQualifiedName~IntegrationTests&FullyQualifiedName~DicMockServer\" --logger \"console;verbosity=detailed\"",
      52, { threads = 38 })
  elseif vim.g.project_name == 'CENCOCD' then
    -- 2 Befehle: sln-Filter + separates Accounting-Projekt (nicht in sln!)
    local sln = vim.g.project_root_windows .. '\\src\\CenCoCo.sln'
    local accounting = vim.g.project_root_windows .. '\\tests\\CenCoCo.Accounting.SystemTests'
    local combined_cmd = "dotnet test '" .. sln .. "' --filter \"Category=IsolatedDocker\" --logger \"console;verbosity=detailed\""
      .. "; Write-Host '--- Accounting.SystemTests (nicht in sln) ---' -ForegroundColor Cyan"
      .. "; dotnet test '" .. accounting .. "' --logger \"console;verbosity=detailed\""
    run_rt_dotnet('Stufe 3: Isolated Docker (Taschenlampe)', combined_cmd, 52, { stage = 3 })
  else
    vim.notify('rT* nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
  end
end, { desc = '[R]un [T]est Stufe [3] | DCSRE: Integration Mock (38T) | CenCoCo: IsolatedDocker (+ Accounting)' })

-- <leader>rT4 - Stufe 4: Integration DB/8T (DCSRE) / Blazor System (CenCoCo)
vim.keymap.set('n', '<leader>rT4', function()
  if vim.g.project_name == 'DCSRE' then
    local it = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
    run_rt_dotnet('Stufe 4: Integration DB',
      "dotnet test '" .. it .. "' --no-build --no-restore --filter \"FullyQualifiedName~IntegrationTests&FullyQualifiedName!~DicMockServer\" --logger \"console;verbosity=detailed\"",
      53, { threads = 8 })
  elseif vim.g.project_name == 'CENCOCD' then
    run_rt_dotnet('Stufe 4: Blazor System Tests (Buehnenbeleuchtung)',
      "dotnet test '" .. vim.g.project_root_windows .. "\\tests\\CenCoCo.Blazor.SystemTests' --filter \"Category=SystemTest\" --logger \"console;verbosity=detailed\"",
      53, { headed = true, stage = 4 })
  else
    vim.notify('rT* nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
  end
end, { desc = '[R]un [T]est Stufe [4] | DCSRE: Integration DB (8T) | CenCoCo: Blazor System' })

-- <leader>rT5 - Stufe 5: E2E Gesamtsystem (DCSRE) / E2E Playwright (CenCoCo)
vim.keymap.set('n', '<leader>rT5', function()
  if vim.g.project_name == 'DCSRE' then
    local cypress = get_cypress_path_windows()
    if not cypress then
      vim.notify('Cypress path not found', vim.log.levels.ERROR)
      return
    end
    run_rt_npm('Stufe 5: E2E Gesamtsystemtest (Cypress)', 'npm run cypress:run:gesamtsystemtest', cypress, 54)
  elseif vim.g.project_name == 'CENCOCD' then
    run_rt_dotnet('Stufe 5: E2E Tests (Flutlicht)',
      "dotnet test '" .. vim.g.project_root_windows .. "\\tests\\CenCoCo.Blazor.E2ETests' --filter \"Category=E2E\" --logger \"console;verbosity=detailed\"",
      54, { headed = true, stage = 5 })
  else
    vim.notify('rT* nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
  end
end, { desc = '[R]un [T]est Stufe [5] | DCSRE: E2E Gesamtsystem (Cypress) | CenCoCo: E2E (Flutlicht)' })

-- === rTR/rTF/rTS: Retry, Failed Picker, Search (TRX-basiert) ===

-- <leader>rTR - Retry failed tests from rt-latest.trx (N rounds)
vim.keymap.set('n', '<leader>rTR', function()
  if vim.g.project_name ~= 'DCSRE' and vim.g.project_name ~= 'CENCOCD' then
    vim.notify('rTR nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
    return
  end
  if vim.fn.filereadable(rt_trx) == 0 then
    vim.notify('Kein TRX gefunden. Zuerst rT1-rT5 ausfuehren!', vim.log.levels.WARN)
    return
  end

  vim.ui.input({ prompt = 'Max Runden (default 3): ' }, function(input)
    if input == nil then return end
    local max_rounds = tonumber(input) or 3
    local sln = get_rt_solution()
    if not sln then return end

    local script_path = rt_temp .. '\\run-rt-retry.ps1'
    local script = string.format([[
$ErrorActionPreference = "Continue"
$trx       = "%s"
$sln       = "%s"
$maxRounds = %d
$prevFailed = 9999

Write-Host ""
Write-Host "=== RETRY-MODUS: bis zu $($maxRounds) Runden ===" -ForegroundColor Cyan

for ($round = 1; $round -le $maxRounds; $round++) {
    if (-not (Test-Path $trx)) {
        Write-Host "  [Round $($round)] Kein TRX - Abbruch." -ForegroundColor Red
        break
    }
    [xml]$r = Get-Content $trx
    $failed = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' })

    if ($failed.Count -eq 0) {
        Write-Host "  [Round $($round)] Alle Tests GRUEN!" -ForegroundColor Green
        break
    }
    if ($failed.Count -eq $prevFailed) {
        Write-Host "  [Round $($round)] Keine Verbesserung ($($failed.Count) fehlgeschlagen) - wirklich kaputt!" -ForegroundColor Red
        break
    }

    Write-Host ""
    Write-Host "  --- Round $($round): $($failed.Count) fehlgeschlagen - erneut starten ---" -ForegroundColor Yellow
    $prevFailed = $failed.Count
    $filterParts = $failed | ForEach-Object { "FullyQualifiedName=" + $_.testName }
    $filter = $filterParts -join "|"
    Remove-Item $trx -Force

    dotnet test $sln --filter $filter --logger "console;verbosity=detailed" --logger "trx;LogFileName=$trx" --verbosity detailed
}

Write-Host ""
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "  ERGEBNIS nach $($maxRounds) Runden:" -ForegroundColor Cyan
if (Test-Path $trx) {
    [xml]$r = Get-Content $trx
    $f = @($r.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -eq 'Failed' })
    if ($f.Count -eq 0) {
        Write-Host "  ALLE GRUEN - Tests waren flaky!" -ForegroundColor Green
    } else {
        Write-Host "  WIRKLICH KAPUTT ($($f.Count) Tests):" -ForegroundColor Red
        foreach ($t in $f) {
            Write-Host ("  X " + $t.testName) -ForegroundColor Red
            if ($t.Output -and $t.Output.ErrorInfo -and $t.Output.ErrorInfo.Message) {
                $msg = $t.Output.ErrorInfo.Message
                if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + "..." }
                Write-Host ("    " + $msg) -ForegroundColor Yellow
            }
        }
    }
}
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "  Hint: rTF = Failed anzeigen | rTS = Alle anzeigen" -ForegroundColor DarkGray
]], rt_trx, sln, max_rounds)

    local file = io.open(script_path, 'w')
    if file then file:write(script); file:close() end

    local Terminal = require('toggleterm.terminal').Terminal
    local term = Terminal:new({
      cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
      direction = 'horizontal',
      close_on_exit = false,
      count = 57,
    })
    term:toggle()
    vim.notify('[' .. vim.g.project_name .. '] Retry: bis zu ' .. max_rounds .. ' Runden...', vim.log.levels.INFO)
  end)
end, { desc = '[R]un [T]est [R]etry | Flaky-Filter: N Runden, nur noch-fehlgeschlagene (TRX)' })

-- <leader>rTF - Failed tests from rt-latest.trx (Telescope picker, Tab=multi, Enter=re-run)
vim.keymap.set('n', '<leader>rTF', function()
  if vim.fn.filereadable(rt_trx) == 0 then
    vim.notify('Kein TRX gefunden. Zuerst rT1-rT5 ausfuehren!', vim.log.levels.WARN)
    return
  end
  local all = parse_rt_trx()
  local failed = vim.tbl_filter(function(r) return r.outcome == 'Failed' end, all)
  if #failed == 0 then
    vim.notify('Keine fehlgeschlagenen Tests! Alle ' .. #all .. ' bestanden.', vim.log.levels.INFO)
    return
  end
  telescope_rt_picker('rT* Failed (' .. #failed .. ') | Tab=select, Enter=re-run', failed)
end, { desc = '[R]un [T]est [F]ailed | Telescope picker fuer fehlgeschlagene Tests (TRX)' })

-- <leader>rTS - Search all tests from rt-latest.trx (Telescope picker)
vim.keymap.set('n', '<leader>rTS', function()
  if vim.fn.filereadable(rt_trx) == 0 then
    vim.notify('Kein TRX gefunden. Zuerst rT1-rT5 ausfuehren!', vim.log.levels.WARN)
    return
  end
  local all = parse_rt_trx()
  if #all == 0 then
    vim.notify('Keine Testergebnisse im TRX.', vim.log.levels.WARN)
    return
  end
  telescope_rt_picker('rT* Tests (' .. #all .. ') | Tab=select, Enter=re-run', all)
end, { desc = '[R]un [T]est [S]earch | Telescope picker fuer alle Tests (TRX)' })

-- === sT1-5 / fT1-5: Per-Stage Telescope Pickers (CenCoCo) ===

-- Helper: stage TRX path
local function rt_stage_file(n)
  return rt_temp .. '\\rt-stage' .. n .. '.trx'
end

-- Stage names for CenCoCo
local rt_stage_names = {
  [1] = 'Unit (Laserpointer)',
  [2] = 'Integration (Scheinwerfer)',
  [3] = 'IsolatedDocker (Taschenlampe)',
  [4] = 'Blazor System (Buehne)',
  [5] = 'E2E (Flutlicht)',
}

-- <leader>sT1..5 - Search all tests from stage N (Telescope)
-- <leader>fT1..5 - Failed tests from stage N (Telescope)
for stage = 1, 5 do
  local sname = rt_stage_names[stage]

  -- sT{N}: Search all
  vim.keymap.set('n', '<leader>sT' .. stage, function()
    if vim.g.project_name ~= 'CENCOCD' then
      vim.notify('sT* aktuell nur fuer CenCoCo', vim.log.levels.WARN)
      return
    end
    local trx_path = rt_stage_file(stage)
    if vim.fn.filereadable(trx_path) == 0 then
      vim.notify('Keine TRX fuer Stufe ' .. stage .. '. Zuerst rT' .. stage .. ' ausfuehren!', vim.log.levels.WARN)
      return
    end
    local all = parse_rt_trx(trx_path)
    if #all == 0 then
      vim.notify('Keine Tests in Stufe ' .. stage .. ' TRX.', vim.log.levels.WARN)
      return
    end
    telescope_rt_picker('Stufe ' .. stage .. ': ' .. sname .. ' (' .. #all .. ') | Tab=select, Enter=re-run', all, { merge_stage = stage })
  end, { desc = '[S]earch [T]est Stufe [' .. stage .. '] | CenCoCo: ' .. sname })

  -- fT{N}: Failed only (round-based: re-run merges back, list shrinks each round)
  vim.keymap.set('n', '<leader>fT' .. stage, function()
    if vim.g.project_name ~= 'CENCOCD' then
      vim.notify('fT* aktuell nur fuer CenCoCo', vim.log.levels.WARN)
      return
    end
    local trx_path = rt_stage_file(stage)
    if vim.fn.filereadable(trx_path) == 0 then
      vim.notify('Keine TRX fuer Stufe ' .. stage .. '. Zuerst rT' .. stage .. ' ausfuehren!', vim.log.levels.WARN)
      return
    end
    local all = parse_rt_trx(trx_path)
    local failed = vim.tbl_filter(function(r) return r.outcome == 'Failed' end, all)
    if #failed == 0 then
      vim.notify('Stufe ' .. stage .. ': Alle ' .. #all .. ' Tests bestanden!', vim.log.levels.INFO)
      return
    end
    telescope_rt_picker('Stufe ' .. stage .. ' Failed (' .. #failed .. ') | Tab=select, Enter=re-run', failed, { merge_stage = stage })
  end, { desc = '[F]ailed [T]est Stufe [' .. stage .. '] | CenCoCo: ' .. sname })
end

-- <leader>rTA - Run Test All: Alle 5 Stufen sequentiell, CenCoCo mit auto-rTB zwischen 3→4
vim.keymap.set('n', '<leader>rTA', function()
  if vim.g.project_name ~= 'DCSRE' and vim.g.project_name ~= 'CENCOCD' then
    vim.notify('rTA nur fuer DCSRE/CenCoCo', vim.log.levels.WARN)
    return
  end

  local script_path = rt_temp .. '\\run-rt-all.ps1'
  local script

  if vim.g.project_name == 'CENCOCD' then
    local root = vim.g.project_root_windows
    local sln = root .. '\\src\\CenCoCo.sln'
    local accounting = root .. '\\tests\\CenCoCo.Accounting.SystemTests'
    local blazor_sys = root .. '\\tests\\CenCoCo.Blazor.SystemTests'
    local blazor_e2e = root .. '\\tests\\CenCoCo.Blazor.E2ETests'
    local compose = root .. '\\docker\\docker-compose.all.yml'

    script = string.format([[$ErrorActionPreference = "Continue"
$stageDir = "%s"
$results = @{}
$startTime = Get-Date

function Show-TrxSummary($n) {
    $f = "$stageDir\rt-stage$n.trx"
    if (Test-Path $f) {
        [xml]$r = Get-Content $f
        $a = $r.TestRun.Results.UnitTestResult
        $p = @($a | Where-Object { $_.outcome -eq 'Passed' }).Count
        $fl = @($a | Where-Object { $_.outcome -eq 'Failed' }).Count
        $s = @($a | Where-Object { $_.outcome -eq 'NotExecuted' }).Count
        $c = if ($fl -gt 0) { 'Red' } else { 'Green' }
        Write-Host ("  => PASSED={0}  FAILED={1}  SKIPPED={2}" -f $p, $fl, $s) -ForegroundColor $c
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  rTA: ALLE STUFEN (CenCoCo) + TRX" -ForegroundColor Cyan
Write-Host "  Start: $($startTime.ToString('HH:mm:ss'))" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan

# === STUFE 1: Unit Tests ===
Write-Host ""
Write-Host "=== STUFE 1: Unit Tests (Laserpointer) ===" -ForegroundColor Yellow
$s1 = "$stageDir\rt-stage1.trx"
if (Test-Path $s1) { Remove-Item $s1 -Force }
dotnet test '%s' --filter "Category!=E2E&Category!=SystemTest&Category!=IsolatedDocker&Category!=IntegrationTests" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s1"
$results['1_Unit'] = $LASTEXITCODE
Show-TrxSummary 1

# === STUFE 2: Integration Tests ===
Write-Host ""
Write-Host "=== STUFE 2: Integration Tests (Scheinwerfer) ===" -ForegroundColor Yellow
$s2 = "$stageDir\rt-stage2.trx"
if (Test-Path $s2) { Remove-Item $s2 -Force }
dotnet test '%s' --filter "Category=IntegrationTests" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s2"
$results['2_Integration'] = $LASTEXITCODE
Show-TrxSummary 2

# === STUFE 3: Isolated Docker ===
Write-Host ""
Write-Host "=== STUFE 3: Isolated Docker (Taschenlampe) ===" -ForegroundColor Yellow
$s3 = "$stageDir\rt-stage3.trx"
if (Test-Path $s3) { Remove-Item $s3 -Force }
dotnet test '%s' --filter "Category=IsolatedDocker" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s3"
$results['3a_IsolatedDocker'] = $LASTEXITCODE
Show-TrxSummary 3
Write-Host "--- Accounting.SystemTests (nicht in sln) ---" -ForegroundColor Cyan
dotnet test '%s' --logger "console;verbosity=detailed"
$results['3b_Accounting'] = $LASTEXITCODE

# === rTB: Docker Image Rebuild (auto, Precondition Stufe 4+5) ===
Write-Host ""
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "  rTB: Docker Image Rebuild (~4 Min)" -ForegroundColor Magenta
Write-Host "  Precondition fuer Stufe 4+5" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Magenta
docker compose -f '%s' --profile all down -v --remove-orphans
docker compose -f '%s' --profile all up -d --build
$results['rTB_Build'] = $LASTEXITCODE

if ($results['rTB_Build'] -ne 0) {
    Write-Host "  rTB FEHLGESCHLAGEN - Stufe 4+5 uebersprungen!" -ForegroundColor Red
} else {
    # === STUFE 4: Blazor System Tests ===
    Write-Host ""
    Write-Host "=== STUFE 4: Blazor System Tests (Buehnenbeleuchtung) ===" -ForegroundColor Yellow
    $s4 = "$stageDir\rt-stage4.trx"
    if (Test-Path $s4) { Remove-Item $s4 -Force }
    dotnet test '%s' --filter "Category=SystemTest" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s4"
    $results['4_BlazorSystem'] = $LASTEXITCODE
    Show-TrxSummary 4

    # === STUFE 5: E2E Tests ===
    Write-Host ""
    Write-Host "=== STUFE 5: E2E Tests (Flutlicht) ===" -ForegroundColor Yellow
    $s5 = "$stageDir\rt-stage5.trx"
    if (Test-Path $s5) { Remove-Item $s5 -Force }
    dotnet test '%s' --filter "Category=E2E" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s5"
    $results['5_E2E'] = $LASTEXITCODE
    Show-TrxSummary 5
}

# === ZUSAMMENFASSUNG ===
$endTime = Get-Date
$duration = $endTime - $startTime
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  ERGEBNIS: Alle Stufen" -ForegroundColor Cyan
Write-Host "  Dauer: $($duration.ToString('hh\:mm\:ss'))" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan
$allGreen = $true
foreach ($key in $results.Keys | Sort-Object) {
    $code = $results[$key]
    if ($code -eq 0) {
        Write-Host "  V $($key)" -ForegroundColor Green
    } else {
        Write-Host "  X $($key) (Exit $($code))" -ForegroundColor Red
        $allGreen = $false
    }
}
Write-Host ""
Write-Host "  --- TRX pro Stufe ---" -ForegroundColor Gray
for ($i = 1; $i -le 5; $i++) {
    $sf = "$stageDir\rt-stage$i.trx"
    if (Test-Path $sf) {
        [xml]$r = Get-Content $sf
        $a = $r.TestRun.Results.UnitTestResult
        $p = @($a | Where-Object { $_.outcome -eq 'Passed' }).Count
        $fl = @($a | Where-Object { $_.outcome -eq 'Failed' }).Count
        $c = if ($fl -gt 0) { 'Red' } else { 'Green' }
        Write-Host ("  Stufe {0}: P={1}  F={2}" -f $i, $p, $fl) -ForegroundColor $c
    }
}
Write-Host "========================================" -ForegroundColor Cyan
if ($allGreen) {
    Write-Host "  ALLE STUFEN GRUEN!" -ForegroundColor Green
} else {
    Write-Host "  FEHLER! Hint: fT1..5 = Failed pro Stufe" -ForegroundColor Red
}
Write-Host "  Hint: sT1..5 = Stufe ansehen | fT1..5 = Failed" -ForegroundColor DarkGray
]], rt_temp, sln, sln, sln, accounting, compose, compose, blazor_sys, blazor_e2e)

  elseif vim.g.project_name == 'DCSRE' then
    local sln = vim.g.project_backend_windows .. '\\VDEK.DCSP.sln'
    local it = vim.g.project_backend_windows .. '\\VDEK.DCSP.IntegrationTests'
    local xunit = it .. '\\xunit.runner.json'
    local cypress = get_cypress_path_windows() or ''
    local frontend = vim.g.project_frontend or ''

    script = string.format([[$ErrorActionPreference = "Continue"
$stageDir = "%s"
$results = @{}
$xunit = '%s'
$startTime = Get-Date

function Set-Threads($n) {
    $c = Get-Content $xunit -Raw
    $c = $c -replace '"maxParallelThreads": \d+', ('"maxParallelThreads": ' + $n)
    Set-Content $xunit $c
}

function Show-TrxSummary($n) {
    $f = "$stageDir\rt-stage$n.trx"
    if (Test-Path $f) {
        [xml]$r = Get-Content $f
        $a = $r.TestRun.Results.UnitTestResult
        $p = @($a | Where-Object { $_.outcome -eq 'Passed' }).Count
        $fl = @($a | Where-Object { $_.outcome -eq 'Failed' }).Count
        $s = @($a | Where-Object { $_.outcome -eq 'NotExecuted' }).Count
        $c = if ($fl -gt 0) { 'Red' } else { 'Green' }
        Write-Host ("  => PASSED={0}  FAILED={1}  SKIPPED={2}" -f $p, $fl, $s) -ForegroundColor $c
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  rTA: ALLE STUFEN (DCSRE) + TRX" -ForegroundColor Cyan
Write-Host "  Start: $($startTime.ToString('HH:mm:ss'))" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan

# === STUFE 1: BE Unit Tests ===
Write-Host ""
Write-Host "=== STUFE 1: BE Unit Tests ===" -ForegroundColor Yellow
$s1 = "$stageDir\rt-stage1.trx"
if (Test-Path $s1) { Remove-Item $s1 -Force }
dotnet test '%s' --filter "(Category!=Database)&(Category!=Storage)&(Category!=Email)&(Category!=Docker)" --no-build --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s1"
$results['1_BE_Unit'] = $LASTEXITCODE
Show-TrxSummary 1

# === STUFE 2: FE Unit Tests (Jest) ===
Write-Host ""
Write-Host "=== STUFE 2: FE Unit Tests (Jest) ===" -ForegroundColor Yellow
Push-Location '%s'
npm run test:ci
$results['2_FE_Unit'] = $LASTEXITCODE
Pop-Location

# === STUFE 3: Integration Mock (38 Threads) ===
Write-Host ""
Write-Host "=== STUFE 3: Integration Mock (DicMockServer, 38T) ===" -ForegroundColor Yellow
Set-Threads 38
$s3 = "$stageDir\rt-stage3.trx"
if (Test-Path $s3) { Remove-Item $s3 -Force }
dotnet test '%s' --no-build --no-restore --filter "FullyQualifiedName~IntegrationTests&FullyQualifiedName~DicMockServer" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s3"
$results['3_IntMock'] = $LASTEXITCODE
Show-TrxSummary 3

# === STUFE 4: Integration DB (8 Threads) ===
Write-Host ""
Write-Host "=== STUFE 4: Integration DB (8T) ===" -ForegroundColor Yellow
Set-Threads 8
$s4 = "$stageDir\rt-stage4.trx"
if (Test-Path $s4) { Remove-Item $s4 -Force }
dotnet test '%s' --no-build --no-restore --filter "FullyQualifiedName~IntegrationTests&FullyQualifiedName!~DicMockServer" --logger "console;verbosity=detailed" --logger "trx;LogFileName=$s4"
$results['4_IntDB'] = $LASTEXITCODE
Show-TrxSummary 4

# Thread reset
Set-Threads 1

# === STUFE 5: E2E Gesamtsystemtest (Cypress) ===
Write-Host ""
Write-Host "=== STUFE 5: E2E Gesamtsystemtest (Cypress) ===" -ForegroundColor Yellow
Push-Location '%s'
npm run cypress:run:gesamtsystemtest
$results['5_E2E'] = $LASTEXITCODE
Pop-Location

# === ZUSAMMENFASSUNG ===
$endTime = Get-Date
$duration = $endTime - $startTime
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  ERGEBNIS: Alle Stufen" -ForegroundColor Cyan
Write-Host "  Dauer: $($duration.ToString('hh\:mm\:ss'))" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan
$allGreen = $true
foreach ($key in $results.Keys | Sort-Object) {
    $code = $results[$key]
    if ($code -eq 0) {
        Write-Host "  V $($key)" -ForegroundColor Green
    } else {
        Write-Host "  X $($key) (Exit $($code))" -ForegroundColor Red
        $allGreen = $false
    }
}
Write-Host ""
Write-Host "  --- TRX pro Stufe ---" -ForegroundColor Gray
foreach ($i in 1,3,4) {
    $sf = "$stageDir\rt-stage$i.trx"
    if (Test-Path $sf) {
        [xml]$r = Get-Content $sf
        $a = $r.TestRun.Results.UnitTestResult
        $p = @($a | Where-Object { $_.outcome -eq 'Passed' }).Count
        $fl = @($a | Where-Object { $_.outcome -eq 'Failed' }).Count
        $c = if ($fl -gt 0) { 'Red' } else { 'Green' }
        Write-Host ("  Stufe {0}: P={1}  F={2}" -f $i, $p, $fl) -ForegroundColor $c
    }
}
Write-Host "========================================" -ForegroundColor Cyan
if ($allGreen) {
    Write-Host "  ALLE STUFEN GRUEN!" -ForegroundColor Green
} else {
    Write-Host "  FEHLER! Hint: sT1..5/fT1..5 fuer Details" -ForegroundColor Red
}
]], rt_temp, xunit, sln, frontend, it, it, cypress)
  end

  local file = io.open(script_path, 'w')
  if file then file:write(script); file:close() end

  local Terminal = require('toggleterm.terminal').Terminal
  local term = Terminal:new({
    cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' .. script_path .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 58,
    on_exit = function()
      if vim.g.project_name == 'DCSRE' then
        set_xunit_threads(1)
        vim.notify('[DCSRE] Reset threads=1', vim.log.levels.INFO)
      end
    end,
  })
  term:toggle()
  vim.notify('[' .. vim.g.project_name .. '] rTA: Alle Stufen sequentiell...', vim.log.levels.INFO)
end, { desc = '[R]un [T]est [A]ll | Alle 5 Stufen sequentiell (CenCoCo: auto-rTB vor Stufe 4)' })

-- === rTB/rTH: CenCoCo-specific Infrastructure ===

-- <leader>rTB - Docker Image Build (Pflicht vor Stufe 4+5 nach src/-Aenderungen)
vim.keymap.set('n', '<leader>rTB', function()
  if vim.g.project_name ~= 'CENCOCD' then
    vim.notify('rTB nur fuer CenCoCo', vim.log.levels.WARN)
    return
  end

  local compose_file = vim.g.project_root_windows .. '\\docker\\docker-compose.all.yml'
  local Terminal = require('toggleterm.terminal').Terminal
  local build = Terminal:new({
    cmd = 'powershell.exe -NoProfile -Command "'
      .. "Write-Host '=== Docker Image Rebuild (Stufe 4+5 Precondition) ===' -ForegroundColor Cyan; "
      .. "Write-Host 'Dauer: ~4 Minuten (restore + build + publish + wasm-opt)' -ForegroundColor Yellow; "
      .. "docker compose -f '" .. compose_file .. "' --profile all down -v --remove-orphans; "
      .. "docker compose -f '" .. compose_file .. "' --profile all up -d --build; "
      .. "if ($?) { Write-Host '=== Image Rebuild FERTIG ===' -ForegroundColor Green } "
      .. "else { Write-Host '=== Image Rebuild FEHLGESCHLAGEN ===' -ForegroundColor Red }"
      .. '"',
    direction = 'horizontal',
    close_on_exit = false,
    count = 55,
  })
  build:toggle()
  vim.notify('[CENCOCD] Docker Image Rebuild (~4 Min)...', vim.log.levels.INFO)
end, { desc = '[R]un [T]est [B]uild | CenCoCo Docker Image rebuild (Pflicht vor Stufe 4+5)' })

-- <leader>rTH - Toggle Headed-Modus (Browser sichtbar bei Stufe 4/5)
vim.keymap.set('n', '<leader>rTH', function()
  if vim.g.project_name ~= 'CENCOCD' then
    vim.notify('rTH nur fuer CenCoCo', vim.log.levels.WARN)
    return
  end
  vim.g.cencoco_headed = not vim.g.cencoco_headed
  local state = vim.g.cencoco_headed and 'AN' or 'AUS'
  local color = vim.g.cencoco_headed and vim.log.levels.WARN or vim.log.levels.INFO
  vim.notify('[CENCOCD] Headed-Modus: ' .. state .. ' (Browser sichtbar bei rT4/rT5)', color)
end, { desc = '[R]un [T]est [H]eaded | Toggle Playwright Headed-Modus (Browser sichtbar)' })

-- Quickfix: Show only warnings in quickfix list
vim.keymap.set('n', '<leader>qw', function()
  vim.diagnostic.setqflist({ severity = vim.diagnostic.severity.WARN })
  vim.cmd('copen')
end, { desc = '[Q]uickfix [W]arnings only' })
