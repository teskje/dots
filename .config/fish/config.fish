set fish_greeting ""

set -gx EDITOR nvim

if status is-interactive
    starship init fish | source
end

# fix vi mode binding ctrl-r to redo
bind -M insert \cr history-pager
bind -M default \cr history-pager
