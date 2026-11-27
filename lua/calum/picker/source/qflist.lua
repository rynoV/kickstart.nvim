--- Snacks' built-in qflist finder only shows entries with `valid == 1`. The
--- entries that `nvim.difftool` creates for directory diffs have `valid == 0`
--- (they only have a filename, with the file pair in `user_data`), so the
--- picker shows nothing for them. This finder keeps those entries too, and
--- confirms with `:cc` so difftool's BufWinEnter handler sets up the diff.
local M = {}

---@type snacks.picker.finder
function M.qflist(_, ctx)
  local list = vim.fn.getqflist { all = true }
  local ret = {} ---@type snacks.picker.finder.Item[]

  for idx, item in ipairs(list.items or {}) do
    local diff = type(item.user_data) == 'table' and item.user_data.diff and item.user_data or nil
    if item.valid == 1 or diff then
      local file = diff and diff.right or (item.bufnr > 0 and vim.api.nvim_buf_get_name(item.bufnr)) or nil
      ret[#ret + 1] = {
        idx = idx,
        file = file,
        pos = item.lnum > 0 and { item.lnum, math.max(item.col - 1, 0) } or nil,
        -- Like snacks' built-in qf finder: the file formatter shows `line`,
        -- and `text` is what the filter matches against
        text = (file or '') .. ' ' .. (item.text or ''),
        line = item.text,
        item = item,
      }
    end
  end

  return ctx.filter:filter(ret)
end

---@type snacks.picker.Action.spec
function M.confirm(picker, item)
  picker:close()
  if item then
    vim.cmd('cc ' .. item.idx)
  end
end

return M
