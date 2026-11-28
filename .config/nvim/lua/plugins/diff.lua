-- Refresh the diff view's file list when an agent changes an open file. The buffers themselves
-- reload via config/autoread; without this, the jj adapter only refreshes the file list on
-- focus, save, or `R`.
vim.api.nvim_create_autocmd('FileChangedShellPost', {
  group = vim.api.nvim_create_augroup('config.diff', { clear = true }),
  callback = function()
    if package.loaded['diffview'] then
      require('diffview').emit('refresh_files')
    end
  end,
})

return {
  {
    'dlyongemallo/diffview-plus.nvim',
    main = 'diffview',
    cmd = { 'DiffviewOpen', 'DiffviewToggle', 'DiffviewFileHistory', 'DiffviewClose' },
    keys = {
      -- open working copy vs its parent (@-), or close when in a diff tab
      { '<leader>v', '<cmd>DiffviewToggle<cr>' },
    },
    opts = function()
      local actions = require('diffview.actions')
      local function keymaps()
        return {
          -- toggle split / unified
          { 'n', '<leader>t', actions.cycle_layout },
          -- keep <leader>b for the buffer picker
          { 'n', '<leader>b', false },
        }
      end
      return {
        -- also use jj in colocated repos
        preferred_adapter = 'jj',
        view = {
          default = { layout = 'diff1_inline' },
          cycle_layouts = { default = { 'diff1_inline', 'diff2_horizontal' } },
          -- fold unchanged lines like the split view does
          inline = { style = 'unified', fold_unchanged = true },
        },
        -- next to the new side, so moving between them skips the old side
        file_panel = { win_config = { position = 'right' } },
        keymaps = {
          view = keymaps(),
          file_panel = keymaps(),
        },
      }
    end,
    config = function(_, opts)
      local diffview = require('diffview')
      diffview.setup(opts)

      -- Diffview refreshes synchronously on BufWritePost. Oil fires BufWritePost from inside
      -- its BufWriteCmd, so the refresh runs oil's pending confirmation prompt while the write
      -- is still in progress, and Neovim then moves the cursor back to the oil window without
      -- window events. The prompt stays open but never gets keys. Refresh one tick later.
      for _, au in ipairs(vim.api.nvim_get_autocmds({ group = 'diffview_nvim', event = 'BufWritePost' })) do
        vim.api.nvim_del_autocmd(au.id)
      end
      vim.api.nvim_create_autocmd('BufWritePost', {
        group = 'diffview_nvim',
        callback = function()
          vim.schedule(function()
            diffview.emit('buf_write_post')
          end)
        end,
      })
    end,
  },
}
