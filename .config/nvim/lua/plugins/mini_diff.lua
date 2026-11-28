-- Change markers in the sign column, compared with the parent of the jj working copy (@-). Unlike
-- gitsigns, this works in jj workspaces without a .git directory. Plain git repos fall back to
-- mini.diff's git source, which compares with the index.

local function update(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local root = vim.fs.root(name, '.jj')
  local file = vim.fs.relpath(root, name):gsub('["\\]', '\\%0')
  -- --ignore-working-copy: don't snapshot, which would race with agents writing files.
  local cmd = { 'jj', '--ignore-working-copy', 'file', 'show', '-r', 'latest(@-)', 'root-file:"' .. file .. '"' }
  vim.system(cmd, { cwd = root, text = true }, vim.schedule_wrap(function(out)
    -- Files not in @- (new, untracked or ignored) get no markers, like with gitsigns. Skip buffers
    -- that mini.diff disabled meanwhile, e.g. a directory buffer that oil took over.
    if vim.api.nvim_buf_is_valid(buf) and MiniDiff.get_buf_data(buf) then
      MiniDiff.set_ref_text(buf, out.code == 0 and out.stdout or nil)
    end
  end))
end

local jj_source = {
  name = 'jj',
  attach = function(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    if name == '' or vim.bo[buf].buftype ~= '' or vim.fn.isdirectory(name) == 1 or not vim.fs.root(name, '.jj') then
      return false
    end
    update(buf)
  end,
}

-- @- changes with jj operations (squash, new, ...); pick that up when entering a buffer or Neovim.
vim.api.nvim_create_autocmd({ 'BufEnter', 'FocusGained' }, {
  group = vim.api.nvim_create_augroup('config.mini_diff', { clear = true }),
  callback = function(ev)
    local data = package.loaded['mini.diff'] and MiniDiff.get_buf_data(ev.buf)
    if data and data.summary and data.summary.source_name == 'jj' then
      update(ev.buf)
    end
  end,
})

return {
  {
    'nvim-mini/mini.diff',
    main = 'mini.diff',
    opts = function()
      return {
        view = { style = 'sign', signs = { add = '┃', change = '┃', delete = '_' } },
        source = { jj_source, require('mini.diff').gen_source.git() },
        -- [h ]h [H ]H jump between hunks, gH resets the hunks in a motion or selection (gHgh for
        -- the one under the cursor). Applying (staging) hunks has no jj equivalent.
        mappings = { apply = '' },
      }
    end,
  },
}
