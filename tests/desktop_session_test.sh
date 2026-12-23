#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/wezterm"
python3 - "$tmp" <<'PY'
import socket, sys
for name in ("ssh-agent.socket", "wezterm/agent.test", "unknown"):
    with socket.socket(socket.AF_UNIX) as sock:
        sock.bind(sys.argv[1] + "/" + name)
PY
cat > "$tmp/systemctl" <<'MOCK'
#!/bin/sh
echo called >> "$XDG_RUNTIME_DIR/calls"
printf '%s\n' DISPLAY=:9 "SSH_AUTH_SOCK=$candidate" SSH_ASKPASS=other TEST_PRIVATE=other
MOCK
chmod +x "$tmp/systemctl"
env -i PATH="$tmp:$PATH" XDG_RUNTIME_DIR="$tmp" zsh -fic '
  set -eu
  export candidate=$XDG_RUNTIME_DIR/ssh-agent.socket
  source zsh/desktop-session.zsh
  [[ $DISPLAY == :9 && $SSH_AUTH_SOCK == $candidate ]]
  [[ -z ${SSH_ASKPASS-}${TEST_PRIVATE-} ]]
  dotfiles_refresh_desktop_session
  [[ $(<"$XDG_RUNTIME_DIR/calls") == called ]]
  refresh() { unset _dotfiles_desktop_checked; dotfiles_refresh_desktop_session; }
  candidate=$XDG_RUNTIME_DIR/unknown
  refresh
  [[ $SSH_AUTH_SOCK == $XDG_RUNTIME_DIR/ssh-agent.socket ]]
  candidate=$XDG_RUNTIME_DIR/wezterm/agent.test
  refresh
  [[ $SSH_AUTH_SOCK == $candidate ]]
  SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/unknown
  refresh
  [[ $SSH_AUTH_SOCK == $XDG_RUNTIME_DIR/unknown ]]
  SSH_CONNECTION=remote DISPLAY=:1
  refresh
  [[ $DISPLAY == :1 ]]
'
echo "Desktop session tests passed."
