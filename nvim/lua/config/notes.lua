-- Logseq-compatible notes from nvim. The vault is plain markdown:
-- journals/YYYY_MM_DD.md and pages/<name>.md, with "/" in a page name stored
-- as "___". Tasks are TODO/DOING lines (LATER/NOW also read).
local M = {}

function M.dir()
  -- NOTES_DIR may be unset (nil): a nil inside a table literal would end
  -- ipairs early, so it's checked on its own.
  local candidates = {
    vim.env.NOTES_DIR or "",
    "/var/figure/notes",
    vim.fn.expand("~/Google Drive/My Drive/logseq"),
  }
  for _, d in ipairs(candidates) do
    if d ~= "" and vim.fn.isdirectory(d) == 1 then return d end
  end
  vim.notify("notes: no vault (set NOTES_DIR)", vim.log.levels.WARN)
end

local function open(path, seed)
  if vim.fn.filereadable(path) == 0 then
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    vim.fn.writefile({ seed }, path)
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
end

function M.journal()
  local d = M.dir(); if not d then return end
  open(d .. "/journals/" .. os.date("%Y_%m_%d") .. ".md", "- ")
  vim.cmd("normal! G$")
end

local function grep(pattern)
  local d = M.dir(); if not d then return end
  vim.fn["fzf#vim#grep"](
    "rg --column --line-number --no-heading --color=always --smart-case -- " .. vim.fn.shellescape(pattern),
    1, vim.fn["fzf#vim#with_preview"]({ dir = d }))
end

function M.todos() grep([[^\s*- (LATER|NOW|TODO|DOING) ]]) end
function M.search() grep("") end

function M.page(name)
  local d = M.dir(); if not d then return end
  if name and name ~= "" then
    return open(d .. "/pages/" .. name:gsub("/", "___") .. ".md", "- ")
  end
  vim.fn["fzf#vim#files"](d .. "/pages", vim.fn["fzf#vim#with_preview"]())
end

function M.setup()
  local map = vim.keymap.set
  map("n", "<leader>nj", M.journal, { desc = "notes: today's journal" })
  map("n", "<leader>nt", M.todos, { desc = "notes: open todos" })
  map("n", "<leader>ns", M.search, { desc = "notes: search" })
  map("n", "<leader>np", function() M.page() end, { desc = "notes: open a page" })
  vim.api.nvim_create_user_command("NotePage", function(o) M.page(o.args) end, { nargs = "?" })

  -- In vault files, behave like Logseq: real tabs (Logseq nests by tabs, the
  -- global expandtab would write spaces), Enter / o continue the "- " bullet,
  -- Tab / Shift-Tab in insert mode indent / outdent the line (>> << in normal).
  vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
    pattern = { "*/logseq/journals/*.md", "*/logseq/pages/*.md", "*/notes/journals/*.md", "*/notes/pages/*.md" },
    callback = function(ev)
      local o = vim.bo[ev.buf]
      o.expandtab, o.tabstop, o.shiftwidth, o.softtabstop = false, 4, 0, 0
      o.comments = "b:-"
      o.formatoptions = o.formatoptions:gsub("[ro]", "") .. "ro"
      map("i", "<Tab>", "<C-t>", { buffer = ev.buf, desc = "notes: indent bullet" })
      map("i", "<S-Tab>", "<C-d>", { buffer = ev.buf, desc = "notes: outdent bullet" })
    end,
  })
end

return M
