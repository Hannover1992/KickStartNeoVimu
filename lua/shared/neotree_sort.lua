-- neo-tree: Projekte nach Schichten statt alphabetisch, je Schicht eine Farbe und eine Ueberschrift.
-- Oben der Kern, dann die Schichten von innen nach aussen in der Reihenfolge, in der ein Request
-- durchlaeuft. Jedes Testprojekt steht direkt unter seinem Projekt (Domain, Domain.UnitTests, ...).
--
-- Projekt = Ordner mit Punkt im Namen (VDEK.DCSP.Domain). Seine Schicht bestimmt das erste bekannte
-- Namensglied: VDEK.DCSP.Setup.TestData -> setup, VDEK.DCSP.DIC.MockServer -> dic.
-- Unterordner ohne Punkt (Controllers, Providers ...) werden nur sortiert, nicht eingefaerbt.
-- Gilt fuer alle neo-tree-Ansichten (filesystem, buffers, git_status). Einbinden: M.opts().
local M = {}

M.LAYERS = {
  { name = 'Kern',                  color = '#e0af68' },
  { name = 'Anwendung',             color = '#9ece6a' },
  { name = 'Eingang',               color = '#7aa2f7' },
  { name = 'Persistenz',            color = '#bb9af7' },
  { name = 'Schema & Testdaten',    color = '#ff9e64' },
  { name = 'Hosts',                 color = '#7dcfff' },
  { name = 'Anbindungen',           color = '#2ac3de' },
  { name = 'Querschnitt',           color = '#a9b1d6' },
  { name = 'Tests & Infrastruktur', color = '#737aa2' },
}
local REST = #M.LAYERS + 1

-- Namensglied eines Projekts -> Schicht
local PROJECT = {
  domain = 1,
  application = 2,
  webapi = 3,
  data = 4,
  setup = 5,
  webhost = 6, servicehost = 6, briefdruckhost = 6,
  dic = 7,
  common = 8,
  integrationtests = 9, test = 9,
}
-- Unterordner ohne Punkt: nur Reihenfolge innerhalb eines Projekts
local PLAIN = { domain = 1, application = 2, webapi = 3, controllers = 3, data = 4, providers = 4, docker = 9 }

local TEST_SUFFIX = { '%.unittests$', '%.tests$' }

local function last_part(p) return (p or ''):match('[^/\\]+$') or '' end

-- Schicht eines Ordnernamens; is_project = gehoert zu den 9 Schichten (bekommt Farbe/Ueberschrift)
local function layer_of(name)
  local lower = name:lower()
  if lower:find('.', 1, true) then
    for seg in lower:gmatch('[^%.]+') do
      if PROJECT[seg] then return PROJECT[seg], true end
    end
    return REST, false
  end
  if lower == 'docker' then return 9, true end
  return PLAIN[lower] or REST, false
end

-- Projektname ohne Test-Endung: Domain.UnitTests sortiert direkt hinter Domain
local function family(name)
  local lower = name:lower()
  for _, pat in ipairs(TEST_SUFFIX) do
    local stripped, n = lower:gsub(pat, '')
    if n > 0 then return stripped, 1 end
  end
  return lower, 0
end

function M.sort(a, b)
  if a.type ~= b.type then return a.type < b.type end
  if a.type == 'directory' then
    local na, nb = last_part(a.path), last_part(b.path)
    local la, lb = layer_of(na), layer_of(nb)
    if la ~= lb then return la < lb end
    local fa, ta = family(na)
    local fb, tb = family(nb)
    if fa ~= fb then return fa < fb end
    if ta ~= tb then return ta < tb end
  end
  return (a.path or ''):lower() < (b.path or ''):lower()
end

-- Schicht eines angezeigten Knotens. In der buffers-Ansicht sind leere Ordner zusammengefasst
-- ("VDEK.DCSP.Application\Services") -- dann zaehlt das erste Glied.
local function node_layer(node)
  if node.type ~= 'directory' then return nil end
  local first = (node.name or ''):match('^[^/\\]+') or ''
  local layer, is_project = layer_of(first)
  return is_project and layer or nil
end

function M.highlights()
  for i, l in ipairs(M.LAYERS) do
    vim.api.nvim_set_hl(0, 'NeoTreeLayer' .. i, { fg = l.color, bold = i <= 4, default = true })
  end
end

-- name-Komponente der jeweiligen Ansicht, Projektordner in der Farbe ihrer Schicht
local function name_component(source)
  return function(config, node, state)
    local r = require('neo-tree.sources.' .. source .. '.components').name(config, node, state)
    local layer = node:get_depth() > 1 and node_layer(node)
    if layer and type(r) == 'table' and r.text then r.highlight = 'NeoTreeLayer' .. layer end
    return r
  end
end

-- Ueberschrift als virtuelle Zeile ueber dem ersten Projekt jeder Schicht (keine echten Knoten:
-- Cursor, Enter, Umbenennen usw. bleiben unberuehrt)
local ns = vim.api.nvim_create_namespace('neotree_layers')

local function headings(state)
  local buf, tree = state.bufnr, state.tree
  if not (buf and tree and vim.api.nvim_buf_is_valid(buf)) then return end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local last = {} -- [parent_id] = Schicht des vorigen Projekts unter diesem Elternknoten
  for lnum = 1, vim.api.nvim_buf_line_count(buf) do
    local ok, node = pcall(tree.get_node, tree, lnum)
    local layer = ok and node and node_layer(node)
    if layer then
      local parent = node:get_parent_id() or ''
      if last[parent] ~= layer then
        last[parent] = layer
        local indent = string.rep(' ', math.max(node:get_depth() - 1, 0) * 2)
        pcall(vim.api.nvim_buf_set_extmark, buf, ns, lnum - 1, 0, {
          virt_lines = { { { indent .. '── ' .. layer .. ' ' .. M.LAYERS[layer].name .. ' ', 'NeoTreeLayer' .. layer } } },
          virt_lines_above = true,
        })
      end
    end
  end
end

-- after_render kommt nur beim Neuladen aus der Quelle. Ein blosses Neuzeichnen (renderer.redraw, z.B.
-- nach sDkt) feuert es nicht -- dann rutschten die alten Ueberschriften ans Ende. Darum zusaetzlich
-- jede Zeilenaenderung im neo-tree-Buffer: einmal je Durchlauf neu setzen.
local states, pending = {}, {}

local function on_render(state)
  local buf = state.bufnr
  if not buf or not vim.api.nvim_buf_is_valid(buf) then return end
  headings(state)
  local attached = states[buf] ~= nil
  states[buf] = state
  if attached then return end
  vim.api.nvim_buf_attach(buf, false, {
    on_lines = function()
      if pending[buf] then return end
      pending[buf] = true
      vim.schedule(function()
        pending[buf] = nil
        if states[buf] then headings(states[buf]) end
      end)
    end,
    on_detach = function() states[buf], pending[buf] = nil, nil end,
  })
end

-- Alles, was in jeden neo-tree-Setup gehoert (setup() setzt Nicht-Angegebenes auf Standard zurueck)
function M.opts()
  M.highlights()
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = vim.api.nvim_create_augroup('NeoTreeLayers', { clear = true }),
    callback = M.highlights,
  })
  return {
    sort_function = M.sort,
    event_handlers = { { event = 'after_render', handler = on_render } },
    filesystem = { components = { name = name_component('filesystem') } },
    buffers = { components = { name = name_component('buffers') } },
    git_status = { components = { name = name_component('git_status') } },
  }
end

return M
