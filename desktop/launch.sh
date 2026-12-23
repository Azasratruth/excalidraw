#!/usr/bin/env bash
# The start menu entry runs this. It serves the production build on localhost and opens it in its own Chrome window.
# Chrome runs on a separate profile, so it exits when that window closes, and the server stops with it.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# The browser stores drawings per address. Change the port or the profile and they stop showing up.
port=21820
url="http://127.0.0.1:$port/"
profile="${XDG_DATA_HOME:-$HOME/.local/share}/excalidraw-desktop"

up() { curl -s --max-time 2 "$url" | grep -q "<title>.*Excalidraw"; }

[[ -f "$repo/excalidraw-app/build/index.html" ]] || { echo "No build yet. Run bash desktop/setup.sh first." >&2; exit 1; }

# A second click finds the server running and only opens another window.
if ! up; then
  node "$repo/node_modules/http-server/bin/http-server" "$repo/excalidraw-app/build" \
    -a 127.0.0.1 -p "$port" -c-1 -d false -s &
  server=$!
  trap 'kill "$server" 2>/dev/null || true' EXIT
  for _ in {1..100}; do
    up && break
    kill -0 "$server" 2>/dev/null || { echo "The server stopped. Is port $port taken?" >&2; exit 1; }
    sleep 0.1
  done
fi

google-chrome-stable --app="$url" --user-data-dir="$profile" \
  --no-first-run --no-default-browser-check --disable-background-mode --password-store=basic
