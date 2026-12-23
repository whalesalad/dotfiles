# Persistent local shells must follow the current graphical session.
# No eval, no token import, and no changes to remote/forwarded-agent sessions.
[[ $OSTYPE == linux* && -o interactive ]] || return 0

_dotfiles_desktop_agent() {
  local runtime=${XDG_RUNTIME_DIR:-/run/user/$UID}
  [[ $1 == "$runtime/gcr/ssh" || $1 == "$runtime/ssh-agent.socket" ||
     ( $1 == "$runtime/wezterm/agent."?* && ${1:h} == "$runtime/wezterm" ) ]]
}

dotfiles_refresh_desktop_session() {
  emulate -L zsh
  [[ -z ${SSH_CONNECTION:-}${SSH_TTY:-} ]] || return 0
  (( $+commands[systemctl] )) || return 0
  local line key value old_agent=${SSH_AUTH_SOCK:-}
  # A persistent prompt can span logins. Check before execution, but coalesce bursts.
  if [[ -n ${_dotfiles_desktop_checked:-} ]] &&
     (( SECONDS >= _dotfiles_desktop_checked && SECONDS - _dotfiles_desktop_checked < 5 )); then
    return 0
  fi
  typeset -g _dotfiles_desktop_checked=$SECONDS
  while IFS= read -r line; do
    [[ $line == *=* ]] || continue
    key=${line%%=*}
    value=${line#*=}
    case $key in
      DISPLAY|WAYLAND_DISPLAY|XAUTHORITY|XDG_CURRENT_DESKTOP|XDG_SESSION_DESKTOP|XDG_SESSION_TYPE|DESKTOP_SESSION)
        typeset -gx -- "$key=$value"
        ;;
      SSH_AUTH_SOCK)
        # Refresh only known local desktop-agent routes, not arbitrary agents.
        if [[ -S $value ]] && _dotfiles_desktop_agent "$value" &&
           { [[ -z $old_agent ]] || _dotfiles_desktop_agent "$old_agent"; }; then
          typeset -gx -- "SSH_AUTH_SOCK=$value"
        fi
        ;;
    esac
  done < <(command systemctl --user show-environment 2>/dev/null)
  return 0
}

autoload -Uz add-zsh-hook
unset _dotfiles_desktop_checked
add-zsh-hook preexec dotfiles_refresh_desktop_session
dotfiles_refresh_desktop_session
