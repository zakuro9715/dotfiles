alias l="ls"
alias grep="rg"
alias gp="grep"
alias mkdir="mkdir -p"
alias bat="batcat"

alias rm="rm -r"
alias cp="cp -R"
alias diff="delta"
alias less="less -R"

alias bnudle="bundle"
alias be="bundle exec"
alias ber="bundle exec rails"
alias berc="bundle exec rails c"
alias bers="bundle exec rails s"

alias dc="docker-compose"
alias docker-dive="dive"

alias npm="npm --color=always"

alias cd1="cd .."
alias cd2="cd ../.."
alias cd3="cd ../../.."

alias c="git c"
alias s="git s"
alias g="git"
alias d="git d"
alias ba="git ba"
alias ad="git ad"
alias add="git add"
alias wt="worktree"
alias w="worktree"
alias h="z"
alias vv="z --config=$(find-repo v-zconfig)/z.yaml"
alias t="z test"
alias m="tmux"
alias mk="tmux kill-session"

alias t:ja="trans -b :ja"
alias t:en="trans -b :en"

if is_wsl
then
  alias clip-paste="powershell.exe 'Get-Clipboard'"
  alias clip="clip.exe"
  alias open="powershell.exe /c start"
  function explorer() {
    /mnt/c/Windows/explorer.exe $(wslpath -w "$@")
  }
  alias explorer.exe="explorer"
fi

alias nuxi="pnpx nuxi@latest"
alias skilld="pnpx skilld"
alias skills="pnpx skillds"
alias skd="skilld"
alias sks="skills"

alias cdx="codex"
alias cop="copilot"
alias cop-usage="gh api copilot_internal/user | jq .quota_snapshots.premium_interactions"

alias zed="/mnt/c/Users/z/AppData/Local/Programs/Zed/Zed.exe"
