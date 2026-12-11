-- filetreeasy-vdiff3-adapter — filetreeasy plugin opening vdiff3 sessions.
--
-- In the file tree:
--   - a conflicted file shows a [Resolve] button, opening the vdiff3 merge
--     of the file (vdiff3.git.merge_conflict);
--   - the git status icon (filetreeasy.plugins.git) is clickable: conflict →
--     merge, staged or renamed → :Gitvdiff --cached -- <path>, other changes
--     → :Gitvdiff HEAD -- <path>;
--   - the compare key opens a popup asking for the path to compare the node
--     under the cursor with (file or directory), then opens the vdiff3 diff.
--
-- The plugin goes after filetreeasy.plugins.git in the plugins list of
-- filetreeasy, which provides the statuses.

local M = {}

M.config = {
  keys = {
    -- Compare the node under the cursor with a path: a key, a list of keys,
    -- or false.
    compare = "=",
  },
}

M.default_colors = {
  vdiff3_resolve = { fg = "#f7768e", bold = true },
}

local function notify(msg, level)
  vim.notify("[filetreeasy-vdiff3] " .. msg, level or vim.log.levels.INFO)
end

local function vdiff3_git() return require("vdiff3.git") end

-- Repository of path and the path relative to it, or nil.
local function repo_of(path)
  local g = vdiff3_git()
  local repo = g.root(path)
  if not repo then return nil end
  return repo, g.relative(repo, path)
end

-- Merge of the conflicted file path.
function M.resolve(path)
  vdiff3_git().merge_conflict(path)
end

-- Diff of the changes of path according to its git status (see the top of
-- this file).
function M.git_diff(path, status)
  if status == "conflict" then return M.resolve(path) end
  if status == "untracked" or status == "ignored" then
    return notify(vim.fn.fnamemodify(path, ":t") .. " is " .. status, vim.log.levels.WARN)
  end
  local repo, rel = repo_of(path)
  if not repo then return notify("not in a git repository", vim.log.levels.ERROR) end
  local args = (status == "staged" or status == "renamed") and { "--cached" } or { "HEAD" }
  vim.list_extend(args, { "--", rel ~= "" and rel or "." })
  vdiff3_git().difftool(args, { repo = repo })
end

-- ── compare popup ─────────────────────────────────────────────────────────────

-- Absolute path of text, a relative path being taken from dir.
local function resolve(text, dir)
  local util = require("filetreeasy.util")
  text = vim.fs.normalize(text)
  if text:sub(1, 1) ~= "/" then text = util.join(dir, text) end
  return util.norm(text)
end

-- Popup asking for the path to compare path with (relative to the directory
-- of path), then vdiff3 diff of path (left) and that path (right).
function M.compare(path)
  local util = require("filetreeasy.util")
  local uv = vim.uv or vim.loop
  local dir = util.parent(path)
  local st = uv.fs_stat(path)
  local is_dir = st ~= nil and st.type == "directory"

  local function check(lines)
    local rows, count = {}, 0
    for i, line in ipairs(lines) do
      local text = vim.trim(line)
      local r = {}
      rows[i] = r
      if text ~= "" then
        count = count + 1
        local other = resolve(text, dir)
        local ost = uv.fs_stat(other)
        if count > 1 then
          r.error = "One path only"
        elseif other == path then
          r.error = "Same path"
        elseif not ost then
          r.error = "Missing"
        elseif (ost.type == "directory") ~= is_dir then
          r.error = is_dir and "Not a directory" or "Not a file"
        else
          r.note = "compare with " .. other
          r.op = { path = other }
        end
      end
    end
    return rows
  end

  local function run(ops)
    local op = ops[1]
    if not op then return "Nothing to compare" end
    vim.schedule(function()
      require("vdiff3").diff({ ["local"] = path, remote = op.path })
    end)
    return "Compare " .. path .. " with " .. op.path
  end

  require("filetreeasy.path_popup").open({
    title = "Compare " .. vim.fn.fnamemodify(path, ":t") .. " with",
    lines = { path },
    check = check,
    run   = run,
  })
end

-- ── filetreeasy plugin ────────────────────────────────────────────────────────

local function has_area(ctx, name)
  for _, a in ipairs(ctx.areas or {}) do
    if a == name then return true end
  end
  return false
end

-- Node under the cursor of view having a path, or nil.
local function node_at_cursor(view)
  if not vim.api.nvim_win_is_valid(view.window) then return nil end
  local e = view._line_map[vim.api.nvim_win_get_cursor(view.window)[1]]
  return e and e.node.path and e.node or nil
end

local function keys_of(k)
  if not k then return {} end
  return type(k) == "table" and k or { k }
end

function M.init(view)
  local fte = view._filetreeasy

  table.insert(fte.label_fns, function(node, label)
    if node.is_dir or node._git_status ~= "conflict" then return label end
    return label .. " <a:vdiff3_resolve><c:vdiff3_resolve>[Resolve]</c></a>"
  end)

  local ph = fte.plugin_handlers
  ph.click = ph.click or {}
  table.insert(ph.click, function(node, _, ctx)
    if has_area(ctx, "vdiff3_resolve") then
      M.resolve(node.path)
      return true
    end
    if has_area(ctx, "git_status") and node._git_status then
      M.git_diff(node.path, node._git_status)
      return true
    end
  end)

  for _, key in ipairs(keys_of(M.config.keys.compare)) do
    vim.keymap.set("n", key, function()
      local node = node_at_cursor(view)
      if node then M.compare(node.path) end
    end, { buffer = view.buffer, nowait = true, silent = true, desc = "filetreeasy: compare with a path (vdiff3)" })
  end
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

return M
