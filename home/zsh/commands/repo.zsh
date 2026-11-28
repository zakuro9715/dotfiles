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


list-win-repo() {
  find /mnt/e/src -name .git | sed 's#/.git$##'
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

  echo "Not found on Linux" >&2
  echo "Searching on windows. Wait a minute." >&2
  list-win-repo | fzf -0 -1 -q "'$target"
}

cd-set-title-tmux() {
  dir=$1
  cd $dir
  set-title
  if [ -z "$TMUX" ]
  then
    tmux
  fi
}

cd-repo() {
  repo=$1
  dir=$(find-repo $repo)
  if [[ "$dir" == "" ]]
  then
    echo "Repository $repo not found" >&2
    return 1
  fi
  cd-set-title-tmux "$dir"
}


get-cd-repo() {
  repo="$1"
  ghq get -u -p $repo
  dir=$(find-repo $repo)
  cd-set-title-tmux "$dir"
}

create-cd-repo() {
  repo="$1"
  dir="$GHQ_ROOT/github.com/zakuro9715"
  cd $dir
  gh repo create $repo -y
  cd-set-title-tmux "$repo"
}

repo() {
  mode="cd"
  case "$1" in
    "cd"  ) shift ;;
    "get" )
      mode="get"
      shift ;;
    "create")
      mode="create"
      shift ;;
  esac

  if [[ -z "$1" ]];
  then
    echo "Usage: repo [get|cd] NAME" >&2
    return 1
  fi


  case "$mode" in
    "cd"     ) cd-repo "$1" ;;
    "get"    ) get-cd-repo "$1" ;;
    "create" ) create-cd-repo "$1" ;;
  esac
}
