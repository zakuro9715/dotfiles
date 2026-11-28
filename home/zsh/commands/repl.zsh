is_rails() {
  [ -e "Gemfile" ] && cat Gemfile | grep rails > /dev/null
}

is_django() {
  [ -e "manage.py" ] && cat manage.py | grep Django > /dev/null
}

is_node() {
  [ -e package.json ]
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
