local map = vim.keymap.set


-- Telescope
local tb = require("telescope.builtin")
pcall(require("telescope").load_extension, "jj")

-- jj repos use the jj pickers, everything else falls back to git
local function vcs(jj_picker, git_picker)
  return function()
    if vim.fs.root(vim.uv.cwd(), ".jj") then
      vim.cmd("Telescope jj " .. jj_picker)
    else
      tb[git_picker]()
    end
  end
end

-- 
map("n", "<C-p>", vcs("files", "git_files"), { desc = "Files (jj/git)" })
map("n", "<leader>fc", vcs("diff", "git_status"), { desc = "Changed files (jj/git)" })

map("n", "<leader>ff", tb.find_files, { desc = "Find files" })
map("n", "<leader>fg", function()
  tb.live_grep({ glob_pattern = { "!flake.lock" } })
end, { desc = "Live grep" })
map("n", "<leader>fb", tb.buffers, { desc = "Buffers" })
map("n", "<leader>fh", tb.help_tags, { desc = "Help tags" })

-- Quality of life
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save" })
map("n", "[d", vim.diagnostic.goto_prev, { desc = "Prev diagnostic" })
map("n", "]d", vim.diagnostic.goto_next, { desc = "Next diagnostic" })

-- Git (gitsigns)
local gs = require("gitsigns")
map("n", "]c", function() gs.nav_hunk("next") end, { desc = "Next hunk" })
map("n", "[c", function() gs.nav_hunk("prev") end, { desc = "Prev hunk" })
map("n", "do", function()
  if vim.wo.diff then vim.cmd.normal({ "do", bang = true }) else gs.preview_hunk() end
end, { desc = "Preview hunk" })
map("n", "dp", function()
  if vim.wo.diff then vim.cmd.normal({ "dp", bang = true }) else gs.reset_hunk() end
end, { desc = "Reset hunk" })
map("n", "dO", gs.stage_hunk, { desc = "Stage/unstage hunk" })

-- Zed import (claude)
-- From Zed
map("n", "<leader>fr", tb.oldfiles, { desc = "Recent files" })
map("n", "<leader>d", tb.diagnostics, { desc = "Diagnostics" })
map("n", "<leader>o", function()
  tb.buffers({ initial_mode = "normal", sort_mru = true, ignore_current_buffer = true })
end, { desc = "Switch buffer" })
map("n", "<leader>b", function() gs.blame() end, { desc = "Git blame" })
map("n", "<leader>lf", function() vim.lsp.buf.format({ async = true }) end, { desc = "Format" })
map("n", "<leader>e", "<cmd>Lexplore<CR>", { desc = "File explorer" })
map("n", "<leader>c", "<cmd>bprevious | bdelete #<CR>", { desc = "Close buffer" })
map("n", "++", "<cmd>write<CR>", { desc = "Save" })

-- Comments use the built-in gc operator, so remap = true is required
map("n", "<leader>/", "gcc", { remap = true, desc = "Toggle comment" })
map("x", "<leader>/", "gc", { remap = true, desc = "Toggle comment" })
map("n", "gb", "gcc", { remap = true, desc = "Toggle comment" })
map("x", "gb", "gc", { remap = true, desc = "Toggle comment" })

-- Move selected lines
map("x", "J", ":m '>+1<CR>gv=gv", { desc = "Move lines down" })
map("x", "K", ":m '<-2<CR>gv=gv", { desc = "Move lines up" })

-- Buffers and windows
map("n", "<Tab>", "<cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<S-Tab>", "<cmd>bprevious<CR>", { desc = "Prev buffer" })
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- JJ Helpers
local jj = require("jj-helpers")
map("n", "<leader>js", function() jj.float({ "st" }) end, { desc = "jj status" })
map("n", "<leader>jl", function() jj.float({ "log", "-n", "15" }) end, { desc = "jj log" })
map("n", "<leader>jd", jj.describe, { desc = "jj describe (one line)" })
map("n", "<leader>jD", function() jj.float({ "describe" }, { interactive = true }) end, { desc = "jj describe (editor)" })
