source "$ZSH_HOME/git/worktree.zsh"

REPO_HISTORY="$HOME/.repo_history"
REPO_HISTORY_NUM=30

zakuro() {
  cd $ZAKURO
}

github() {
  cd $GITHUB
}

gitlab() {
  cd $GHQ_ROOT/gitlab.com

}

dotfiles() {
  cd $ZAKURO/dotfiles
}


list-repo() {
  # ghq list
  # | prepend number to sort
  # | update number of zakuro's repository
  # | sort
  # | remove prefix number
  ghq list -p \
    | sed 's/^/100 /g' \
    | sed -E 's#^(100) (.*/)(zakuro9715)(/.*)$#000 \2\3\4#g' \
    | sort \
    | sed -E 's/^.{4}//g'
}

find-repo() {
  local target="$(echo "$1" | sed 's/\/\+/\//g')"  # multi slash to single slash
  local repo="$(list-repo | fzf -0 -1 -q "'$target")"
  if [[ -n "$repo" ]]
  then
    echo "$repo"
    return 0
  fi
  echo "Not found" >&2
}

write-repo-history() {
  local repo="$1"
  echo "$repo" >> "$REPO_HISTORY"
  cat "$REPO_HISTORY" | tail -n "$REPO_HISTORY_NUM" | uniq > "$REPO_HISTORY.tmp"
  mv "$REPO_HISTORY.tmp" "$REPO_HISTORY"
  sed -i '/^$/d' "$REPO_HISTORY"
}

cd-set-title() {
  dir=$1
  cd $dir
  set-title

  write-repo-history "$dir"
}

cd-repo() {
  repo=$1
  worktree=$2
  dir=$(find-repo $repo)
  if [[ "$dir" == "" ]]
  then
    echo "Repository $repo not found" >&2
    return 1
  fi
  cd-set-title "$dir"
  if [[ -n "$worktree" ]]
  then
    gitr "$worktree"
  fi
}


get-cd-repo() {
  repo="$1"
  ghq get -u -p $repo
  dir=$(find-repo $repo)
  cd-set-title "$dir"
}

create-cd-repo() {
  repo="$1"
  dir="$GHQ_ROOT/github.com/zakuro9715"
  cd $dir
  gh repo create $repo -y
  cd-set-title "$repo"
}


repo-help() {
  echo "Usage: repo [command] [args...]"
  echo "repo                       select from history"
  echo "repo cd <repo> [worktree]  cd to repository"
  echo "repo get <repo>            Clone repotisory"
  echo "repo create <repo>         Create a new repository"
  echo "repo clear                 Clear the repository history"
}

repo() {
  case "${1:-}" in
    -h|--help) repo-help; return ;;
    get) shift; get-cd-repo "$@"; return ;;
    create) shift; create-cd-repo "$@"; return ;;
    clear) echo "" > "$REPO_HISTORY"; return ;;
    cd) shift ;;
  esac

  local repo="$1"
  if [[ -z "$repo" ]]; then
    echo "Select a repository from history"
    if ! repo="$(fzf -0 < "$REPO_HISTORY")"; then
      repo-help
      return 1
    fi
  fi

  cd-repo "$repo" "$2"
}
