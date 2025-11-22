# My Dotfiles

Based on https://www.atlassian.com/git/tutorials/dotfiles.

## Setup

```shell
alias dots='git --git-dir=$HOME/.dots/ --work-tree=$HOME'
git clone --bare https://github.com/teskje/dots.git $HOME/.dots
dots config --local status.showUntrackedFiles no
dots checkout
```
