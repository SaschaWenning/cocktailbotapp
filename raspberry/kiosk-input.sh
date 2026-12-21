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

