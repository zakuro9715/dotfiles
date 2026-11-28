source "$HOME/.zsh/utils.zsh"
reload() {
  source ~/.zshrc
  tmux source ~/.tmux.conf
}

set-title() {
  title=$@
  if [[ -z "$title" ]];
  then
    title="$(basename $(pwd))"
  fi
  echo -ne "\033]0;${title}\a"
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

alias root='cd "$(git root)"'

use-short-prompt() {
  export SHORT_PROMPT='1'
}

use-long-prompt() {
  export SHORT_PROMPT=''
}

dus() {
  if [ $# -eq 0 ]
  then
    set -- *
  fi
  du -sh "$@" | sort -h
}
alias print-size="dus"

source "$HOME/.zsh/commands/repl.zsh"
source "$HOME/.zsh/commands/repo.zsh"
