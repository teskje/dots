-- Reload buffers as soon as something else (e.g. an agent) changes their files on disk.
-- Neovim 0.13 watches files for 'autoread' itself; older versions use the backport.
if vim.fn.has('nvim-0.13') == 0 then
  require('config.autoread_backport').enable()
end

-- 'autoread' reloads buffers without unsaved edits silently. For the rest Neovim shows a
-- blocking prompt, which a file watcher can raise mid-typing, where an `l` answers "Load File".
-- Notify instead.
vim.api.nvim_create_autocmd('FileChangedShell', {
  group = vim.api.nvim_create_augroup('config.autoread', { clear = true }),
  callback = function(ev)
    local reason = vim.v.fcs_reason
    if reason ~= 'conflict' and reason ~= 'deleted' then
      return
    end
    local name = vim.fn.fnamemodify(ev.file, ':~:.')
    local msg = reason == 'deleted' and ('%s was deleted on disk'):format(name)
      or ('%s changed on disk, but the buffer has unsaved edits. '
        .. ':DiffOrig to compare them, :e! to load the disk version, :w to overwrite'):format(name)
    -- FileChangedShell may not switch buffers or windows, which the notifier does.
    vim.schedule(function()
      vim.notify(msg, vim.log.levels.WARN)
    end)
  end,
})

-- Compare the buffer with the file on disk (:h :DiffOrig).
vim.api.nvim_create_user_command(
  'DiffOrig',
  'vert new | set buftype=nofile | read ++edit # | 0d_ | diffthis | wincmd p | diffthis',
  {}
)
