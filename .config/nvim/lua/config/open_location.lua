-- <leader>o jumps to the file locations in the clipboard, e.g. `crates/foo/src/lib.rs:120-134`
-- copied from an agent's output. Picks up path:line, path:line:col, path:line-line and
-- path#Lline-Lline anywhere in the text; only paths that exist count. A single location opens with
-- its lines selected, several open in the quickfix list.

--- The file for `path`, relative to the working directory or else its repo root.
local function resolve(path)
  path = vim.fs.normalize(path)
  local root = vim.fs.root(vim.fn.getcwd(), { '.jj', '.git' })
  for _, candidate in ipairs({ path, root and vim.fs.joinpath(root, path) }) do
    if vim.fn.filereadable(candidate) == 1 then
      return candidate
    end
  end
end

--- Jumps to quickfix entry `idx`, selecting its lines if it spans several.
local function jump(idx)
  local item = vim.fn.getqflist()[idx]
  vim.cmd('silent ' .. idx .. 'cc')
  vim.cmd('normal! zvzz')
  if item.end_lnum > item.lnum then
    vim.cmd(('normal! V%djo'):format(item.end_lnum - item.lnum))
  end
end

local function open_location()
  local items, seen = {}, {}
  local pattern = '([%w%._/~%-]+)[:#]L?(%d+):?(%d*)%-?L?(%d*)'
  for path, line, col, last in vim.fn.getreg('+'):gmatch(pattern) do
    local file = resolve(path)
    if file and not seen[file .. ':' .. line] then
      seen[file .. ':' .. line] = true
      local lnum = tonumber(line)
      table.insert(items, {
        filename = file,
        lnum = lnum,
        end_lnum = tonumber(last),
        col = tonumber(col) or 0,
        text = vim.trim(vim.fn.readfile(file, '', lnum)[lnum] or ''),
      })
    end
  end
  if #items == 0 then
    return vim.notify('No file:line locations in the clipboard', vim.log.levels.WARN)
  end

  vim.fn.setqflist({}, ' ', { title = 'Clipboard locations', items = items })
  -- The diffview file list doesn't allow switching buffers.
  if vim.wo.winfixbuf then
    vim.cmd.wincmd('p')
  end
  if #items == 1 then
    jump(1)
  else
    vim.cmd.copen()
  end
end

vim.keymap.set('n', '<leader>o', open_location, { desc = 'Open file:line locations from the clipboard' })

-- <CR> in the quickfix list also selects the entry's lines when it spans several.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('config.open_location', { clear = true }),
  pattern = 'qf',
  callback = function(ev)
    if vim.fn.win_gettype() == 'quickfix' then
      vim.keymap.set('n', '<CR>', function()
        jump(vim.fn.line('.'))
      end, { buffer = ev.buf })
    end
  end,
})
