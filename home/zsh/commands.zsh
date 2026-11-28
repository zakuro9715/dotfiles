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

_shellcheck() {
  if type shellcheck > /dev/null
  then
    $bin $@
  else
    echo 'shellcheck not found' >&2
  fi
}

shellcheck-sh() {
  _shellcheck -s sh $@
}

shellcheck-bash() {
  _shellcheck -s bash $@
}

is_rails() {
  [ -e "Gemfile" ] && cat Gemfile | grep rails > /dev/null
}

is_django() {
  [ -e "manage.py" ] && cat manage.py | grep Django > /dev/null
}

is_node() {
  [ -e package.json ]
}

serve() {
  if is_rails
  then
    bundle exec rails s
  elif is_django
  then
    python manage.py runserver
  elif is_node
  then
    npm run serve
  fi

  echo "Failed to server detection"
}

open-localhost() {
  port=$([[ -n "$1" ]] && echo "$1" || echo '8000')
  open "http://localhost:$port"
}

alias openlh="open-localhost"

cd-n() {
  SHELL_INIT="cd $@" $SHELL
}

dus() {
  if [ $# -eq 0 ]
  then
    set -- *
  fi
  du -sh "$@" | sort -h
}
alias print-size="dus"

v-wrapper() {
  if truthy "$VMASTER"
  then
    $VREPO/vmaster "$@"
  else
    $VREPO/v "$@"
  fi
}

repl() {
  if [ "$#" -lt 1 ] || [ "${1:0:1}" = '-' ]
  then
    if [ -f "go.mod" ]
    then
      lang="go"
    elif [ -f "Cargo.toml" ]
    then
      lang="rust"
    elif [ -f "v.mod" ]
    then
      lang="v"
    else
      echo "Cannot detect language" >&2
      return 1
    fi
  else
    lang="$1"
    shift
  fi

  case "$lang" in
    go  ) gore $@;;
    rust) evcxr $@;;
    v   ) v repl $@;;
    *   )
      echo "No repl for $lang" >&2
      return 1;;
  esac
}

source "$HOME/.zsh/commands/repo.zsh"
