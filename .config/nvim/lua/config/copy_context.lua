-- <leader>y copies the selected lines (or the current line) with their location, for pasting into
-- an agent prompt or Slack:
--
--   path/to/file.rs:120-134
--   ```
--   <lines>
--   ```
--
-- No language after the opening fence: Slack shows it as a stray first line, and agents can tell
-- the language from the path.

--- `path:lines` for the current buffer, relative to the working directory. Diffview shows old
--- revisions in buffers named diffview://<root>/.<vcs>/<commit>/<path>; label those with the commit.
local function location(first, last)
  local lines = first == last and tostring(first) or ('%d-%d'):format(first, last)
  local name = vim.api.nvim_buf_get_name(0)
  local commit, path = name:match('^diffview://.-/%.%a+/(%x+)/(.+)$')
  if commit then
    return ('%s:%s (at %s)'):format(path, lines, commit)
  end
  if name == '' then
    return 'lines ' .. lines
  end
  return ('%s:%s'):format(vim.fn.fnamemodify(name, ':~:.'), lines)
end

local function copy_context()
  local first, last = vim.fn.line('.'), vim.fn.line('.')
  if vim.fn.mode():match('^[vV\22]') then
    first, last = vim.fn.line('v'), vim.fn.line('.')
    if first > last then
      first, last = last, first
    end
    vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
  end
  local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)

  -- Outlast any fence inside the copied lines, e.g. when copying markdown.
  local fence = '```'
  for _, line in ipairs(lines) do
    local run = line:match('^%s*(`+)')
    if run and #run >= #fence then
      fence = ('`'):rep(#run + 1)
    end
  end

  local loc = location(first, last)
  vim.fn.setreg('+', table.concat({ loc, fence, table.concat(lines, '\n'), fence }, '\n'))
  vim.notify('Copied ' .. loc)
end

vim.keymap.set({ 'n', 'x' }, '<leader>y', copy_context, { desc = 'Copy lines with path:lines' })
