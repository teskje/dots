vim.keymap.set('n', '<leader>w', '<C-w>')

-- delete the default `gr*` maps, so the custom `gr` doesn't wait for timeout
for _, lhs in ipairs({ 'grn', 'gra', 'grr', 'gri', 'grt', 'grx' }) do
  pcall(vim.keymap.del, 'n', lhs)
end
