-- lua/jj-helpers.lua
local M = {}

local function jj_root()
  local name = vim.api.nvim_buf_get_name(0)
  local start = name ~= "" and vim.fs.dirname(name) or vim.uv.cwd()
  return vim.fs.root(start, ".jj")
end

function M.float(args, opts)
  opts = opts or {}
  local root = jj_root()
  if not root then
    return vim.notify("Not in a jj repo", vim.log.levels.WARN)
  end

  local origin_buf = vim.api.nvim_get_current_buf()
  local buf = vim.api.nvim_create_buf(false, true)
  local w, h = math.floor(vim.o.columns * 0.8), math.floor(vim.o.lines * 0.4)
  local win = vim.api.nvim_open_win(buf, opts.interactive == true, {
    relative = "editor", style = "minimal", border = "rounded",
    width = w, height = h,
    col = math.floor((vim.o.columns - w) / 2),
    row = math.floor((vim.o.lines - h) / 2),
  })

  local group = vim.api.nvim_create_augroup("jj_float_" .. buf, { clear = true })
  local function close()
    pcall(vim.api.nvim_del_augroup_by_id, group)
    if not opts.interactive then
      pcall(vim.keymap.del, "n", "<Esc>", { buffer = origin_buf })
    end
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end

  vim.keymap.set("n", "q", close, { buffer = buf, desc = "Close" })

  if opts.interactive then
    -- describe in $EDITOR: a real terminal, focused, closes itself when the editor exits
    vim.api.nvim_win_call(win, function()
      vim.fn.jobstart(vim.list_extend({ "jj", "--no-pager" }, args), { term = true, cwd = root })
    end)
    vim.cmd.startinsert()
    vim.api.nvim_create_autocmd("TermClose", {
      group = group, buffer = buf,
      callback = function() vim.schedule(close) end,
    })
    return
  end

  -- status/log: run jj, then draw its colored output into a terminal buffer
  local chan = vim.api.nvim_open_term(buf, {})
  vim.system(
    vim.list_extend({ "jj", "--no-pager", "--color", "always" }, args),
    { cwd = root, text = true },
    vim.schedule_wrap(function(res)
      local out = (res.stdout or "") .. (res.stderr or "")
      pcall(vim.api.nvim_chan_send, chan, (out:gsub("\r?\n", "\r\n")))
    end)
  )

  -- hover-style: <Esc> in the original buffer, or any movement, dismisses it
  vim.keymap.set("n", "<Esc>", close, { buffer = origin_buf, desc = "Close jj float" })
  vim.schedule(function()
    if not vim.api.nvim_win_is_valid(win) then return end
    vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
      group = group, buffer = origin_buf, callback = close,
    })
  end)
end

function M.describe()
  local root = jj_root()
  if not root then return vim.notify("Not in a jj repo", vim.log.levels.WARN) end
  local cur = vim.system(
    { "jj", "log", "-r", "@", "--no-graph", "--ignore-working-copy", "-T", "description" },
    { cwd = root, text = true }
  ):wait().stdout or ""
  cur = vim.trim(cur)
  if cur:find("\n") then
    return vim.notify("Multi-line description, use <leader>jD to edit it", vim.log.levels.WARN)
  end
  vim.ui.input({ prompt = "jj describe: ", default = cur }, function(msg)
    if not msg or msg == "" then return end
    local res = vim.system({ "jj", "describe", "-m", msg }, { cwd = root, text = true }):wait()
    if res.code == 0 then
      vim.notify("described: " .. msg)
    else
      vim.notify(res.stderr, vim.log.levels.ERROR)
    end
  end)
end

return M
