#!/bin/sh

[ -n "${DOTFILES_AGENT_TITLE_TOKEN:-}" ] || exit 0

case "${1:-}" in
  start) status='実行中' ;;
  working) status='処理中' ;;
  waiting) status='入力待ち' ;;
  finish) status='' ;;
  *) exit 0 ;;
esac

case "$1" in
  working|waiting)
    [ "${2:-}" = "$DOTFILES_AGENT_TITLE_AGENT" ] || exit 0
    ;;
esac

if [ -n "${TMUX:-}" ] && [ -n "${TMUX_PANE:-}" ]; then
  case "$1" in
    start)
      tmux set-option -p -t "$TMUX_PANE" @dotfiles_shell_title "$DOTFILES_AGENT_TITLE_BASE" \; \
        set-option -p -t "$TMUX_PANE" @dotfiles_agent_token "$DOTFILES_AGENT_TITLE_TOKEN" \; \
        set-option -p -t "$TMUX_PANE" @dotfiles_agent_status "$DOTFILES_AGENT_TITLE_AGENT: $status"
      ;;
    *)
      token_matches="#{==:#{@dotfiles_agent_token},$DOTFILES_AGENT_TITLE_TOKEN}"
      if [ "$1" = finish ]; then
        update="set-option -pu -t $TMUX_PANE @dotfiles_agent_status ; set-option -pu -t $TMUX_PANE @dotfiles_agent_token"
      else
        update="set-option -p -t $TMUX_PANE @dotfiles_agent_status '$DOTFILES_AGENT_TITLE_AGENT: $status'"
      fi
      tmux if-shell -Ft "$TMUX_PANE" "$token_matches" "$update"
      ;;
  esac >/dev/null 2>&1 && exit 0
fi

if [ -c "${DOTFILES_AGENT_TITLE_TTY:-}" ]; then
  title=$DOTFILES_AGENT_TITLE_BASE
  if [ -n "$status" ]; then
    title="$title [$DOTFILES_AGENT_TITLE_AGENT: $status]"
  fi
  { printf '\033]0;%s\a' "$title" > "$DOTFILES_AGENT_TITLE_TTY"; } 2>/dev/null
fi

exit 0
