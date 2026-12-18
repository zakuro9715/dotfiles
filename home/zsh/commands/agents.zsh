_agent-title-run() {
  local agent=$1 executable=$2
  shift 2

  if [[ ! -o interactive || ! -t 0 || ! -t 1 || $ZSH_SUBSHELL != 0 ]]; then
    command "$executable" "$@"
    return $?
  fi

  local -x DOTFILES_AGENT_TITLE_AGENT=$agent
  local -x DOTFILES_AGENT_TITLE_BASE=${DOTFILES_WINDOW_TITLE:-${PWD:t}}
  local -x DOTFILES_AGENT_TITLE_TTY=$TTY
  local -x DOTFILES_AGENT_TITLE_TOKEN=$$-$RANDOM-$RANDOM
  local updater="$HOME/.zsh/commands/agent-title.sh"
  sh "$updater" start
  {
    command "$executable" "$@"
  } always {
    sh "$updater" finish
  }
}

agy() {
  _agent-title-run agy agy "$@"
}

codex() {
  _agent-title-run cdx codex "$@"
}

copilot() {
  _agent-title-run copilot copilot "$@"
}

agent-title-install-hooks() {
  local updater='sh "$HOME/.zsh/commands/agent-title.sh"'
  local agent file input temporary
  local result=0

  for agent in agy cdx copilot; do
    case "$agent" in
      agy) file="$HOME/.gemini/config/hooks.json" ;;
      cdx) file="${CODEX_HOME:-$HOME/.codex}/hooks.json" ;;
      copilot) file="${COPILOT_HOME:-$HOME/.copilot}/hooks/dotfiles-agent-title.json" ;;
    esac
    file=${file:A}
    input=$file
    [[ -e "$file" ]] || input=/dev/null

    if ! command mkdir -p -- "${file:h}" ||
      ! temporary=$(mktemp "${file:h}/.agent-title.XXXXXXXX"); then
      result=1
      continue
    fi

    if command jq -es --arg agent "$agent" --arg updater "$updater" '
      def hook($state): {type: "command", command: ([$updater, $state, $agent] | join(" "))};
      def append($entry): if index($entry) then . else . + [$entry] end;
      if length == 0 then {}
      elif length == 1 and (.[0] | type) == "object" then .[0]
      else error("Expected one hook configuration object")
      end
      | if $agent == "agy" then
          .["dotfiles-agent-title"] = {
            PreInvocation: [hook("working")],
            Stop: [hook("waiting")]
          }
        elif $agent == "cdx" then
          .hooks.SessionStart |= ((. // []) | append({hooks: [hook("waiting")]}))
          | .hooks.UserPromptSubmit |= ((. // []) | append({hooks: [hook("working")]}))
          | .hooks.Stop |= ((. // []) | append({hooks: [hook("waiting")]}))
          | .hooks.Interrupt |= ((. // []) | append({hooks: [hook("waiting")]}))
        else
          .version = 1
          | .hooks.sessionStart |= ((. // []) | append(hook("waiting")))
          | .hooks.userPromptSubmitted |= ((. // []) | append(hook("working")))
          | .hooks.agentStop |= ((. // []) | append(hook("waiting")))
        end
    ' "$input" > "$temporary" && command mv -f -- "$temporary" "$file"; then
      print -r -- "$file"
    else
      command rm -f -- "$temporary"
      result=1
    fi
  done
  return $result
}

cdx-usage() {
  local response server_pid

  coproc command codex app-server --listen stdio://
  server_pid=$!
  {
    print -rp -- '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"cdx-usage","version":"1.0.0"}}}' || return 1
    if ! read -r -t 10 -p response; then
      print -u2 -- 'cdx-usage: Codex の初期化応答を取得できませんでした'
      return 1
    fi
    jq -e 'select(.id == 1) | if .error then .error.message | error else .result end' \
      <<< "$response" > /dev/null || return 1

    print -lrp -- '{"method":"initialized"}' '{"id":2,"method":"account/rateLimits/read"}' || return 1
    while read -r -t 30 -p response; do
      if jq -e '.id == 2' <<< "$response" > /dev/null; then
        jq -er '
          def duration:
            if . == null then "集計期間不明"
            elif . % 1440 == 0 then "\(. / 1440)日"
            elif . % 60 == 0 then "\(. / 60)時間"
            else "\(.)分"
            end;

          def window:
            "  \(.windowDurationMins | duration)  使用済み \(.usedPercent)%" +
            (if .resetsAt then "  リセット \(.resetsAt | strflocaltime("%Y-%m-%d %H:%M"))" else "" end);

          if .error then .error.message | error else .result end
          | (.rateLimitsByLimitId // {} | [.[] | objects]) as $limits
          | (if $limits | length > 0 then $limits else [.rateLimits | objects] end)
          | if length == 0 then "Codex の利用上限情報はありません"
            else .[] |
              (.limitName // .limitId // "Codex"),
              ((.primary, .secondary) | objects | window),
              (.credits | objects |
                if .unlimited then "  クレジット残高 無制限"
                elif .balance != null then "  クレジット残高 \(.balance)"
                else empty
                end)
            end
        ' <<< "$response"
        return $?
      fi
    done

    print -u2 -- 'cdx-usage: Codex の利用状況を取得できませんでした'
    return 1
  } always {
    kill "$server_pid" 2>/dev/null
    wait "$server_pid" 2>/dev/null
  }
}

cop-usage() {
  gh api copilot_internal/user | jq .quota_snapshots.premium_interactions
}

agy-usage() {
  command agy usage --output-format text
}
