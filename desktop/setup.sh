#!/usr/bin/env bash
# Adds Excalidraw to the start menu. Run it once, and again if you move the repo. desktop/launch.sh does the building.
#   bash desktop/setup.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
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
