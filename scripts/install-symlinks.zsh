basedir="$(dirname $(dirname $0))"
source "$basedir/home/zsh/utils.zsh"

create-symlink() {
  local target=$1
  local link=$2
  local issudo=$3

  if [[ -e $link ]]
  then
    log-info "Removing $link"
    if [[ -n $issudo ]]
    then
      sudo rm -r "$link"
    else
      rm -r "$link"
    fi
  fi

  log-info "Creating $link"
  if [[ -n $issudo ]]
  then
    sudo ln -sf "$target" "$link"
  else
    ln -sf "$target" "$link"
  fi
}

create-symlinks-in-dir() {
  local dir=$1
  local prefix=$2
  local issudo=$3

  if [[ ! -d $dir ]]
  then
    mkdir -p "$dir"
  fi

  for f in $dir/*
  do
    local link="$prefix${f##*/}"
    local target="$(cd $(dirname $f) && pwd)/$(basename $f)"
    if [[ -f "$target/.partial" ]]
    then
      create-symlinks-in-dir "$target" "$link/" "$issudo"
      continue
    fi

    create-symlink $target $link "$issudo"
  done
}

create-symlinks-in-dir "$basedir/home" "$HOME/."
create-symlinks-in-dir "$basedir/config" "$HOME/.config/"
create-symlinks-in-dir "$basedir/etc" "/etc/" "sudo"

create-symlink "$(pwd)/home-scripts" "$HOME/scripts"

if is_wsl
then
  # TODO: powershell.exe Start-Process -Verb runas -FilePath powershell.exe install-symlinks.ps1
fi
