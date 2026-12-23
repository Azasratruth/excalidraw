#!/usr/bin/env bash
# Builds Excalidraw for production and adds it to the start menu. Run it again after pulling changes:
#   bash desktop/setup.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"

pnpm install --frozen-lockfile
(cd excalidraw-app && VITE_APP_DISABLE_SENTRY=true pnpm exec vite build --config ../desktop/vite.config.mts)
pnpm build:version

apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$apps"
# Chrome names the window after its address. The same name here gives the taskbar the right icon.
cat > "$apps/chrome-127.0.0.1__-Default.desktop" <<ENTRY
[Desktop Entry]
Type=Application
Name=Excalidraw
Comment=Whiteboard for hand-drawn diagrams
Exec=bash "$repo/desktop/launch.sh"
Icon=$repo/public/android-chrome-512x512.png
StartupWMClass=chrome-127.0.0.1__-Default
Terminal=false
Categories=Graphics;
ENTRY
echo "Start menu entry: $apps/chrome-127.0.0.1__-Default.desktop"
