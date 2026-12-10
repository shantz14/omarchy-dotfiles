#!/bin/bash
# Focus mode: blocks distracting sites (/etc/hosts) and kills distracting apps.
# Usage: focus-mode.sh [toggle|on|off|status|resume]
CONF=~/.config/focus-mode
STATE=${XDG_STATE_HOME:-$HOME/.local/state}/focus-mode
PIDFILE=$STATE/watcher.pid
mkdir -p "$STATE"

is_on() { grep -q '^# >>> focus-mode >>>$' /etc/hosts; }
apps() { grep -v '^\s*#' "$CONF/apps" | grep -v '^\s*$'; }

kill_apps() { apps | while read -r a; do pkill -x "$a"; done; }

start_watcher() {
  stop_watcher
  ( while :; do kill_apps; sleep 3; done ) >/dev/null 2>&1 &
  echo $! >"$PIDFILE"
}

stop_watcher() {
  [[ -f $PIDFILE ]] && kill "$(cat "$PIDFILE")" 2>/dev/null
  rm -f "$PIDFILE"
}

on() {
  sudo -n /usr/local/bin/focus-hosts on <"$CONF/sites" || {
    notify-send -u critical "Focus mode" "Helper missing: run sudo ~/.config/focus-mode/install.sh"; exit 1; }
  start_watcher
  notify-send "󰽥  Focus mode on" "Distracting sites and apps are blocked"
}

off() {
  sudo -n /usr/local/bin/focus-hosts off
  stop_watcher
  notify-send "󰽥  Focus mode off" "Sites and apps unblocked"
}

case ${1:-toggle} in
  on) on ;;
  off) off ;;
  status) is_on && echo on || echo off ;;
  resume) is_on && start_watcher ;;   # after login, keep killing apps if still on
  toggle) if is_on; then off; else on; fi ;;
esac
