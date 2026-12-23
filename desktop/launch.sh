#!/usr/bin/env bash
# The start menu entry runs this. It rebuilds Excalidraw if the code changed since the last build, serves the build on
# localhost and opens it in its own Chrome window. Chrome runs on a separate profile, so it exits when that window
# closes, and the server stops with it.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# The browser stores drawings per address. Change the port or the profile and they stop showing up.
port=21820
url="http://127.0.0.1:$port/"
profile="${XDG_DATA_HOME:-$HOME/.local/share}/excalidraw-desktop"
build="$repo/excalidraw-app/build"
stamp="$build/.source"

up() { curl -s --max-time 2 "$url" | grep -q "<title>.*Excalidraw"; }

# Shows a desktop notification and prints its id. Passing an id replaces that notification.
notify() {
  busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications \
    Notify "susssasa{sv}i" Excalidraw "${3:-0}" "$repo/public/android-chrome-192x192.png" "$1" "$2" 0 0 60000 \
    2>/dev/null | cut -d" " -f2 || true
}
dismiss() {
  busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications \
    CloseNotification u "${1:-0}" >/dev/null 2>&1 || true
}

# A hash of the commit, uncommitted edits and new files.
source_hash() {
  cd "$repo"
  {
    git rev-parse HEAD
    git diff --no-ext-diff --binary HEAD
    git ls-files -zo --exclude-standard | xargs -0r sha256sum
  } | sha256sum
}

# The scope caps the build at 4 GB of RAM. The stamp goes in last, so a build that stopped halfway runs again.
run_build() {
  local hash
  hash="$(source_hash)"
  systemd-run --user --scope --quiet -p MemoryMax=4G -p MemorySwapMax=0 bash -euc '
    cd "$1"
    # pnpm can wait 15 seconds or more on the network even with nothing to install, so it only runs for a new lockfile.
    cmp -s pnpm-lock.yaml node_modules/.pnpm/lock.yaml || CI=true pnpm install --frozen-lockfile
    cd excalidraw-app
    VITE_APP_DISABLE_SENTRY=true ./node_modules/.bin/vite build --config ../desktop/vite.config.mts
    node ../scripts/build-version.js
  ' build "$repo" && echo "$hash" > "$stamp"
}

# A second click finds the server running and only opens another window.
if ! up; then
  mkdir -p "$profile"
  exec 9> "$profile/build.lock"
  # A click during a build does nothing. The first click opens the app when the build is done.
  flock -n 9 || exit 0
  if [[ "$(source_hash)" != "$(cat "$stamp" 2>/dev/null)" ]]; then
    note="$(notify "Building Excalidraw" "The code changed. It opens in about 20 seconds.")"
    if run_build 9>&-; then
      dismiss "$note"
    elif [[ -f "$build/index.html" ]]; then
      notify "Excalidraw build failed" "Opening the last working build. See journalctl --user for the error." "$note" >/dev/null
    else
      notify "Excalidraw build failed" "There is no earlier build to open. See journalctl --user for the error." "$note" >/dev/null
      exit 1
    fi
  fi

  node "$repo/node_modules/http-server/bin/http-server" "$build" -a 127.0.0.1 -p "$port" -c-1 -d false -s 9>&- &
  server=$!
  trap 'kill "$server" 2>/dev/null || true' EXIT
  for _ in {1..100}; do
    up && break
    kill -0 "$server" 2>/dev/null || { echo "The server stopped. Is port $port taken?" >&2; exit 1; }
    sleep 0.1
  done
  exec 9>&-
fi

google-chrome-stable --app="$url" --user-data-dir="$profile" \
  --no-first-run --no-default-browser-check --disable-background-mode --password-store=basic
