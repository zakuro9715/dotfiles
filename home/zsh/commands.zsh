reload() {
 source ~/.zshrc
  tmux source ~/.tmux.conf
}

set-title() {
  local title="$*"
  typeset -g DOTFILES_WINDOW_TITLE="${title:-${PWD:t}}"
  if [[ -n $TMUX && -n $TMUX_PANE ]] &&
    tmux set-option -p -t "$TMUX_PANE" @dotfiles_shell_title "$DOTFILES_WINDOW_TITLE" 2>/dev/null; then
    return 0
  fi
  printf '\033]0;%s\a' "$DOTFILES_WINDOW_TITLE"
}

install-symlinks() {
  dotfiles
  zsh ./scripts/install-symlinks.zsh
}
alias relink="install-symlinks"

upfind () {
  if [[ -e "$1" ]]
  then
    print "$1"
    return 0
  fi
  upfind "../$1"
}

upcd() {
  cd "$(upfind "$1")"
}

cat-rm() {
  cat "$@"
  if [[ -t 1 ]]
  then
    # If stdout is a terminal, no delete
    return
  fi
  rm "$@"
}

alias root='cd "$(git root)"'

use-short-prompt() {
  export SHORT_PROMPT='1'
}

use-long-prompt() {
  export SHORT_PROMPT=''
}

disk-usage() {
  if [ $# -eq 0 ]
  then
    set -- *
  fi
  du -sh "$@" | sort -h
}
alias print-size="disk-usage"

source "$HOME/.zsh/commands/repl.zsh"
source "$HOME/.zsh/commands/repo.zsh"
source "$HOME/.zsh/commands/agents.zsh"

deploy() {
  cp "$DOTFILES/project/$1" ./
}

deploy-codex() {
  deploy .codex
}

usage() {
  case "$1" in
    disk)         disk-usage ;;
    cop|copilot)  cop-usage ;;
    agy)          agy-usage ;;
    cdx|codex)    cdx-usage ;;
    agents|ai)       usage cop; usage agy; usage cdx;;
    *)            echo "Usage: usage <disk|agents|cop|agy|cdx>" ;;
  esac
}
