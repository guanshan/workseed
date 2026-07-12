# Workseed managed Bash configuration.
HISTSIZE=10000
HISTFILESIZE=20000
HISTCONTROL=ignoredups:erasedups
shopt -s histappend
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/completions.bash" ] && . "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/completions.bash"
