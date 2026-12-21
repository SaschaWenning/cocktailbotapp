#!/usr/bin/env bash
set -Eeuo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/kiosk-input.sh"

[[ -f /etc/cocktailbot/kiosk.env ]] && source /etc/cocktailbot/kiosk.env
URL="${COCKTAILBOT_KIOSK_URL:-http://127.0.0.1:8080}"
DELAY="${COCKTAILBOT_KIOSK_DELAY_SECONDS:-30}"
PROFILE="${COCKTAILBOT_CHROMIUM_PROFILE:-$HOME/.config/cocktailbot-chromium}"
STOP_FILE="${COCKTAILBOT_KIOSK_STOP_FILE:-/var/lib/cocktailbot/kiosk.stop}"
FORCE_X11_1024X600="${COCKTAILBOT_FORCE_X11_1024X600:-0}"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/cocktailbot-kiosk-${UID}.lock"

exec 9>"$LOCK"
flock -n 9 || exit 0

# Ein neuer manueller Start oder Desktop-Autostart hebt einen vorherigen
# absichtlichen "App schließen"-Zustand auf.
rm -f "$STOP_FILE" 2>/dev/null || true

# Raspberry Pi 4 + GoodTFT LCD7C: Das Panel meldet 1024x600 nicht per EDID.
# Unter Raspberry Pi OS Trixie/rpd-x waehlt X11 deshalb sonst z. B. 1600x900.
# Diese Modeline wurde auf dem realen CocktailBot-Pi-4 mit LCD7C getestet.
force_x11_1024x600() {
  [[ "$FORCE_X11_1024X600" == "1" ]] || return 0
  [[ "$(cocktailbot_browser_platform)" == "x11" ]] || return 0
  [[ -n "${DISPLAY:-}" ]] || {
    echo "CocktailBot Display: X11-Custom-Mode angefordert, aber DISPLAY ist nicht gesetzt." >&2
    return 0
  }
  command -v xrandr >/dev/null 2>&1 || {
    echo "CocktailBot Display: xrandr fehlt; 1024x600 kann nicht gesetzt werden." >&2
    return 0
  }

  local output=""
  for _ in $(seq 1 30); do
    output="$(xrandr --query 2>/dev/null | awk '/ connected/{print $1; exit}')"
    [[ -n "$output" ]] && break
    sleep 1
  done

  if [[ -z "$output" ]]; then
    echo "CocktailBot Display: kein verbundenes X11-Display gefunden." >&2
    return 0
  fi

  local mode="1024x600_60.00"
  xrandr --newmode "$mode" 49.00 1024 1064 1168 1312 600 603 613 624 -hsync +vsync \
    >/dev/null 2>&1 || true
  xrandr --addmode "$output" "$mode" >/dev/null 2>&1 || true

  if xrandr --output "$output" --mode "$mode" --primary; then
    echo "CocktailBot Display: $output erfolgreich auf 1024x600@59.85 gesetzt."
  else
    echo "CocktailBot Display: 1024x600 konnte auf $output nicht gesetzt werden." >&2
  fi
}

force_x11_1024x600

# Optional boot delay. This is only a visual/startup delay and must never
# depend on WLAN or Internet connectivity.
sleep "$DELAY"

# CocktailBot is a local appliance. Wait for the local backend itself instead
# of assuming that network/WLAN is available. Do not start Chromium on an
# unavailable localhost service, because that can leave a blank kiosk page.
echo "CocktailBot Kiosk: waiting for local backend at $URL ..."
until curl -fsS --max-time 2 "$URL/api/status" >/dev/null 2>&1; do
  [[ -f "$STOP_FILE" ]] && exit 0
  sleep 1
done
echo "CocktailBot Kiosk: local backend ready."

if command -v chromium >/dev/null 2>&1; then
  BROWSER=chromium
elif command -v chromium-browser >/dev/null 2>&1; then
  BROWSER=chromium-browser
else
  echo "Chromium wurde nicht gefunden" >&2
  exit 1
fi

if [[ -n "${DISPLAY:-}" ]] && command -v xset >/dev/null 2>&1; then
  xset s off || true
  xset -dpms || true
  xset s noblank || true
fi

mkdir -p "$PROFILE"

# Old service workers must not intercept update checks. Ordinary HTTP/image and
# shader caches stay available; the backend revalidates static files by ETag.
clear_web_cache() {
  rm -rf -- "$PROFILE/Default/Service Worker" \
    2>/dev/null || true
}

clear_web_cache

BROWSER_PLATFORM="$(cocktailbot_browser_platform)"
BROWSER_PLATFORM_ARGS=()
case "$BROWSER_PLATFORM" in
  wayland|x11) BROWSER_PLATFORM_ARGS=("--ozone-platform=$BROWSER_PLATFORM") ;;
esac
echo "CocktailBot Touch: Chromium-Plattform $BROWSER_PLATFORM"

while [[ ! -f "$STOP_FILE" ]]; do
  CACHE_BUSTER="$(date +%s%N)"
  TOUCH_DEVICE_ARGS=()
  TOUCH_DEVICE_ID="$(cocktailbot_x11_touch_id)"
  if [[ -n "$TOUCH_DEVICE_ID" ]]; then
    TOUCH_DEVICE_ARGS=("--touch-devices=$TOUCH_DEVICE_ID")
    echo "CocktailBot Touch: X11 QDtech MPI7003 als Touchscreen, aktuelle ID $TOUCH_DEVICE_ID"
  fi
  "$BROWSER" \
    "${BROWSER_PLATFORM_ARGS[@]}" \
    "${TOUCH_DEVICE_ARGS[@]}" \
    --kiosk \
    --no-first-run \
    --no-default-browser-check \
    --noerrdialogs \
    --disable-infobars \
    --disable-session-crashed-bubble \
    --disable-translate \
    --disable-background-networking \
    --disable-component-update \
    --disable-sync \
    --disable-pinch \
    --disk-cache-size=67108864 \
    --overscroll-history-navigation=0 \
    --touch-events=enabled \
    --autoplay-policy=no-user-gesture-required \
    --user-data-dir="$PROFILE" \
    "$URL/?v=$CACHE_BUSTER&touch=1" || true

  [[ -f "$STOP_FILE" ]] && break
  clear_web_cache
  sleep 2
done
