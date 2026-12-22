# Git worktree commands and their tmux sessions.

git-wt-dir() {
  local root
  root=$(git-root) || return
  print -r -- "$root/.worktrees/$1"
}

git-wt-branch-paths() {
  local field worktree_path
  git worktree list --porcelain -z | while IFS= read -r -d '' field
  do
    case "$field" in
      'worktree '*) worktree_path=${field#worktree } ;;
      'branch refs/heads/'*)
        printf '%s\0%s\0' "${field#branch refs/heads/}" "$worktree_path"
        ;;
    esac
  done
}

git-wt-search() {
  local root="$1" query="$2" branch worktree_path
  while IFS= read -r -d '' branch && IFS= read -r -d '' worktree_path
  do
    if [[ "$worktree_path" != "$root" ]]
    then
      print -r -- "$branch"
    fi
  done < <(git-wt-branch-paths) | fzf -0 -1 -q "$query"
}

git-wt-registered-path() {
  local target_branch="$1" branch worktree_path
  while IFS= read -r -d '' branch && IFS= read -r -d '' worktree_path
  do
    if [[ "$branch" == "$target_branch" ]]
    then
      print -r -- "$worktree_path"
      return
    fi
  done < <(git-wt-branch-paths)
  return 1
}

git-wt-add() {
  local branch="$1" dir
  git check-ref-format --branch "$branch" >/dev/null || return
  dir=$(git-wt-dir "$branch") || return
  if git show-ref --verify --quiet "refs/heads/$branch"
  then
    git worktree add -- "$dir" "$branch"
  else
    git worktree add -b "$branch" -- "$dir"
  fi
}

git-wt-delete() {
  local branch="$1"
  if [ -z "$branch" ]
  then
    branch="$(git branch --show-current)"
  fi
  git worktree remove "$branch" -f || return 1
  git branch -D "$branch" || return 1
}

git-wt-delete-all() {
  local listing field main_worktree main_branch default_branch branch_list branch
  local worktree_path answer
  local -a worktrees branches
  listing=$(git worktree list --porcelain -z) || return
  while IFS= read -r -d '' field
  do
    if [[ "$field" == 'worktree '* ]]
    then
      worktree_path=${field#worktree }
      if [[ -z "$main_worktree" ]]
      then
        main_worktree="$worktree_path"
      else
        worktrees+=("$worktree_path")
      fi
    elif [[ "$field" == 'branch refs/heads/'* && ${#worktrees} -eq 0 ]]
    then
      main_branch=${field#branch refs/heads/}
    fi
  done <<< "$listing"
  [[ -n "$main_worktree" ]] || return 1

  default_branch=$(git-default-branch) || return
  branch_list=$(git for-each-ref --format='%(refname:lstrip=2)' refs/heads/) || return
  for branch in "${(@f)branch_list}"
  do
    [[ -n "$branch" && "$branch" != "$default_branch" && "$branch" != "$main_branch" ]] || continue
    branches+=("$branch")
  done

  if (( ! ${#worktrees} && ! ${#branches} ))
  then
    print -r -- "Nothing to do"
    return 0
  fi
  for worktree_path in "${worktrees[@]}"
  do
    printf 'Remove worktree %q\n' "$worktree_path"
  done
  for branch in "${branches[@]}"
  do
    print -r -- "Delete local branch: $branch"
  done
  read -r 'answer?Delete these worktrees and local branches, including unmerged branches? (y/N): '
  [[ "$answer" == y ]] || return 1

  cd -- "$main_worktree" || return
  for worktree_path in "${worktrees[@]}"
  do
    git worktree remove $@ -- "$worktree_path" || return
  done
  if (( ${#branches} ))
  then
    git branch -D -- "${branches[@]}"
  fi
}

git-wt-open-session() {
  local root="$1" worktree_path="$2"
  local hash session_name session_id origin_session_id=''
  hash=$(print -rn -- "$worktree_path" | git hash-object --stdin) || return
  session_name="gitr-$hash"
  if [[ -n "$TMUX" ]]
  then
    origin_session_id=$(tmux display-message -p -t "$TMUX_PANE" '#{session_id}') || return
  fi

  if tmux has-session -t "=$session_name" 2>/dev/null
  then
    session_id=$(tmux display-message -p -t "$session_name:" '#{session_id}') || return
  else
    session_id=$(tmux new-session -d -P -F '#{session_id}' -s "$session_name" -c "$worktree_path") || return
    tmux set-option -t "$session_id" @gitr-worktree "$worktree_path" || return
  fi

  [[ "$origin_session_id" != "$session_id" ]] || return 0
  tmux set-option -t "$session_id" @gitr-origin "${origin_session_id:-outside}" || return
  if [[ -n "$TMUX" ]]
  then
    tmux switch-client -t "$session_id"
  else
    cd -- "$root" && tmux attach-session -t "$session_id"
  fi
}

gitr() {
  local root branch worktree_path search_status
  root=$(git-root) || return
  if [[ -n "$1" ]] && worktree_path=$(git-wt-registered-path "$1") && [[ "$worktree_path" != "$root" ]]
  then
    git-wt-open-session "$root" "$worktree_path"
    return
  fi

  branch=$(git-wt-search "$root" "$1") || {
    search_status=$?
    (( search_status == 1 )) || return "$search_status"
    branch="$1"
    vared -p "Create Worktree: " branch || return
    [[ -n "$branch" ]] || return 1
    git-wt-add "$branch" || return
  }

  worktree_path=$(git-wt-registered-path "$branch") || return
  git-wt-open-session "$root" "$worktree_path"
}

gitra() {
  git-wt-add "$1" && cd -- "$(git-wt-dir "$1")"
}

git-wt-close-session() {
  local root="$1" session_id="$2"
  local origin_session_id destination_session_id
  origin_session_id=$(tmux show-options -qv -t "$session_id" @gitr-origin) || return
  if [[ "$origin_session_id" != outside ]]
  then
    if [[ -n "$origin_session_id" && "$origin_session_id" != "$session_id" ]] && tmux has-session -t "$origin_session_id" 2>/dev/null
    then
      tmux new-window -t "$origin_session_id:" -c "$root" || return
      destination_session_id="$origin_session_id"
    else
      destination_session_id=$(tmux new-session -d -P -F '#{session_id}' -c "$root") || return
    fi
    tmux switch-client -t "$destination_session_id" || return
  fi
  tmux kill-session -t "$session_id"
}

gitrd() {
  local root worktree_path branch session_id managed_worktree
  if (( $# )) && [[ "$1" != -* ]]
  then
    branch="$1"
    shift
  fi
  if [[ -n "$TMUX" ]]
  then
    session_id=$(tmux display-message -p -t "$TMUX_PANE" '#{session_id}') || return
    managed_worktree=$(tmux show-options -qv -t "$session_id" @gitr-worktree) || return
  fi

  if [[ -n "$managed_worktree" && -d "$managed_worktree" ]]
  then
    cd -- "$managed_worktree" || return
  fi
  root=$(git-root) || return
  if [[ -z "$branch" ]]
  then
    branch=$(git branch --show-current) || return
  fi
  if [[ -z "$branch" ]] || ! worktree_path=$(git-wt-registered-path "$branch") || [[ "$worktree_path" == "$root" ]]
  then
    print -u2 -r -- "No linked worktree found for branch: $branch"
    return 1
  fi
  if [[ -n "$managed_worktree" && "$worktree_path" != "$managed_worktree" ]]
  then
    print -u2 -r -- "This session is for worktree: $managed_worktree"
    return 1
  fi

  cd -- "$root" || return
  git worktree remove "$@" -- "$worktree_path" || return
  if ! git branch -D -- "$branch"
  then
    print -u2 -r -- "Worktree removed. Branch kept: $branch"
    return 1
  fi
  [[ -n "$managed_worktree" ]] || return 0

  git-wt-close-session "$root" "$session_id"
}

gitrl() {
  git worktree list
}

gitrm() {
  local src_branch src_path dest_branch dest_path root
  root="$(git-root)"
  case $# in
    1)
      src_branch="$(git current-branch)"
      src_path="$(git rev-parse --show-toplevel)"
      dest_branch="$1"
      ;;
    2)
      src_branch="$1"
      src_path="$(git-wt-dir "$1")"
      dest_branch="$2"
      ;;
    *)
      print -u2 -r - "Usage: gitrm <branch> [<new-branch>]" >&2
      return 1
      ;;
  esac
  if [[ "$src" == "$root" ]]
  then
    print -u2 -r -- "The main worktree cannot be moved"
    return 1
  fi
  dest_path="$(git-wt-dir "$dest_branch")"

  git worktree move "$src_path" "$dest_path" || return 1
  git branch -m "$src_branch" "$dest_branch" || return 1
  cd "$dest_path"
}
