#!/usr/bin/env zsh

basedir="$(cd $(dirname $0)/..; pwd)"
source "$basedir/deps.zsh"

curl -fsSL https://github.com/skilld-dev/skilld/releases/latest/download/install.sh
curl -fsSL https://gh.io/copilot-install | bash
curl -fsSL https://vite.plus | bash
curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh
