# Workseed managed Zsh configuration.
HISTSIZE=10000
SAVEHIST=20000
setopt APPEND_HISTORY INC_APPEND_HISTORY HIST_IGNORE_DUPS HIST_EXPIRE_DUPS_FIRST
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/completions.zsh" ] && . "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/completions.zsh"
