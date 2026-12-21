#!/usr/bin/env bash
# Use native Wayland touch instead of routing Chromium through XWayland.
# Called inside the graphical session; an SSH session cannot detect this reliably.
cocktailbot_browser_platform() {
  if [[ "${XDG_SESSION_TYPE:-}" == "x11" && -n "${DISPLAY:-}" ]]; then
    printf '%s\n' x11
  elif [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    printf '%s\n' wayland
  elif [[ -n "${DISPLAY:-}" ]]; then
    printf '%s\n' x11
  else
    printf '%s\n' auto
  fi
}

# XInput IDs are assigned anew at login. Never hard-code id=6 or interpret
# every slave pointer (including real mice and HDMI devices) as a touchscreen.
cocktailbot_x11_touch_id() {
  [[ "$(cocktailbot_browser_platform)" == x11 ]] || return 0
  command -v xinput >/dev/null 2>&1 || return 0
  local device_id
  device_id="$(xinput list --id-only 'QDtech MPI7003' 2>/dev/null)" || return 0
  [[ "$device_id" =~ ^[0-9]+$ ]] && printf '%s\n' "$device_id"
  return 0
}
