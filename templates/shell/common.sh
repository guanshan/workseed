# Workseed managed common shell configuration.
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac
export PATH
FNM_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/fnm
PNPM_HOME=${XDG_DATA_HOME:-$HOME/.local/share}/pnpm
case ":$PATH:" in *":$FNM_DIR:"*) ;; *) PATH="$FNM_DIR:$PATH" ;; esac
case ":$PATH:" in *":$PNPM_HOME/bin:"*) ;; *) PATH="$PNPM_HOME/bin:$PATH" ;; esac
export FNM_DIR PNPM_HOME PATH
if [ -n "${BASH_VERSION:-}" ]; then
    WORKSEED_SHELL=bash
elif [ -n "${ZSH_VERSION:-}" ]; then
    WORKSEED_SHELL=zsh
else
    WORKSEED_SHELL=${SHELL##*/}
fi
WORKSEED_SHELL_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell
case "$WORKSEED_SHELL" in
    bash) [ -f "$WORKSEED_SHELL_DIR/bash.sh" ] && . "$WORKSEED_SHELL_DIR/bash.sh" ;;
    zsh) [ -f "$WORKSEED_SHELL_DIR/zsh.sh" ] && . "$WORKSEED_SHELL_DIR/zsh.sh" ;;
esac
if command -v fnm >/dev/null 2>&1; then eval "$(fnm env --use-on-cd --shell "$WORKSEED_SHELL")"; fi
if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init "$WORKSEED_SHELL")"; fi
if command -v direnv >/dev/null 2>&1; then eval "$(direnv hook "$WORKSEED_SHELL")"; fi
[ -f "$WORKSEED_SHELL_DIR/interactive.sh" ] && . "$WORKSEED_SHELL_DIR/interactive.sh"
alias ll >/dev/null 2>&1 || alias ll='ls -lah'
alias la >/dev/null 2>&1 || alias la='ls -A'
alias lt >/dev/null 2>&1 || alias lt='ls -lahtr'
