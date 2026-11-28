source "$HOME/.zsh/commands.zsh"

git-install-hooks() {
  ln -sf ~/.git_hooks/* "$(git root)/.git/hooks/"
}

git-custom-diff() {
  git diff "$@" -- ':!package-lock.json' ':!**/package-lock.json'
}

red='%C(204)'
green='%C(78)'
blue='%C(75)'
yellow='%C(222)'

#                        hash
pretty_log_format_base="${yellow}%h ${green}%cd ${blue}%<(10,trunc)%aN %Creset%<(20)%s ${red}%d"

git-pretty-log() {
  git -c color.ui="always" log \
    --date='format:%m/%d' \
    --pretty="tformat:$pretty_log_format_base"
}

git-root() {
  dirname "$(git rev-parse  --git-common-dir)"
}

git-clear() {
  remote="$1"
  if [[ "$remote" == "all" ]]
  then
    for v in $(git remote)
    do
      git-clear "$v"
    done
    return
  fi

  if [[ -z "$remote" ]]
  then
    branches=$(git branch)
  else
    branches=$(git branch --remote | grep "$remote/")
  fi
  branches=$(echo $branches | grep -v "$(git-default-branch)" | grep -v "HEAD" | grep -v '*' | sed 's/ //g')

  if [ -z "$branches" ]
  then
    echo "Nothing to do"
    return 0
  fi
  echo "Following branches will be deleted"
  echo "$branches" | sed 's/\(.*\)/- \1/g'
  printf "Are you sure? (y/N): "
  read c
  case "$c" in
    y)
      if [[ -z "$remote" ]]
      then
        git branch -D $(echo $branches)
      else
        git push -d $remote $(echo $branches | sed 's#origin/##g')
      fi
      return 0
      ;;
    *)
      echo 'Canceled'
      return 1
      ;;
  esac
}

git-default-branch() {
  if [ -n "$GIT_DEFAULT_BRANCH" ]
  then
    echo "$GIT_DEFAULT_BRANCH"
    return
  fi
  branches="$(git branch --format='%(refname:lstrip=2)')"
  defaults=('development' 'dev' 'main' 'master')
  for b in $defaults
  do
    if echo $branches | grep "^$b\$" > /dev/null
    then
      echo $b
      return
    fi
  done
  echo 'main'
}

git-wt-dir() {
  echo "$(git root)/.worktrees/$1"
}

git-wt-search() {
  git worktree list --porcelain \
    | awk '/^worktree / {sub(".*/", ""); print}' \
    | fzf -0 -1 -q "$1"
}

git-wt-add() {
  branch="$1"
  dir="$(git-wt-dir $branch)"
  git worktree add "$dir"
}

git-wt-delete() {
  branch="$1"
  if [ -z "$branch" ]
  then
    branch="$(git branch --show-current)"
  fi
  git worktree remove "$branch" || return 1
  git branch -D "$branch" || return 1
}

gitr() {
  input="$1"
  if branch="$(git-wt-search "$input")"
  then
    cd "$(git-wt-dir $branch)"
    return
  fi
  branch="$input"
  vared -p "Create Worktree: " branch
  git-wt-add "$branch"
  cd "$dir"
  if [ -z "$TMUX" ]
  then
    tmux
  fi
}

gitra() {
  git-wt-add "$1"
  cd "$(git-wt-dir $1)"
}

gitrd() {
  branch="$1"
  if [ -z "$branch" ]
  then
    branch="$(git branch --show-current)"
  fi
  branch="$(git-wt-search "$branch")"
  if [ -z "$branch" ]
  then
    echo "No worktree found for branch $branch"
    return 1
  fi

  if [ -n "$TMUX" ]
  then
    tmux kill-session
  fi

  cd "$(git-root)"
  git-wt-delete $branch
}

gitrl() {
  git worktree list
}

alias plom="git plom"
alias psof="git psof"
alias cob="git cob"
alias bad="git bad"

issue-dev() {
  number="$1"
  if [ -z "$number" ]
  then
    echo "issue number is required"
    return 1
  fi
  branch=$(git branch --show-current)
  gh issue develop $number --name "$branch"
}

issue() {
  if [[ "$1" =~ ^[0-9]+$ ]]
  then
    issue-dev "$1"
    return
  fi
  case "$1" in
    "dev")
      shift
      issue-dev "$@"
      return
      ;;
  esac

  gh issue $@
}

alias isue="issue"
alias ise="issue"
