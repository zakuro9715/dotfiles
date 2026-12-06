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
