basedir="$(cd $(dirname $0); pwd)"
source "$basedir/paths.zsh"

copy() {
  echo cp "$1" "$2"
  cp "$1" "$2"
}

copy "$(terminalSettingsPath)" "$(terminalSettingsBackupPath)"
copy "$(terminalSettingsPath)" "$(terminalSettingsBackupPath)"
copy "$(vscodeSettingsPath)" "$(vscodeSettingsBackupPath)"
copy "$(vscodeKeybindingsPath)" "$(vscodeKeybindingsBackupPath)"
copy "$(vscodeTasksPath)" "$(vscodeTasksBackupPath)"
