#!/bin/sh
# Puts Age of Anything in the Steam Deck's Desktop mode menu (#296), from wherever this folder was unpacked: a launcher with
# the game's icon, which "Add to Steam" takes into Game mode. Each run's output goes to last_run.log here. Run it once,
# again only if the folder moves. Your own mods go in mods_private/<id>/ beside it.
set -e
dir="$(cd "$(dirname "$0")" && pwd)"
apps="$HOME/.local/share/applications"
mkdir -p "$apps"
cat > "$apps/age-of-anything.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Age of Anything
Exec=sh -c '"$dir/run.sh" > "$dir/last_run.log" 2>&1'
Icon=$dir/icon.png
Categories=Game;StrategyGame;
EOF
chmod +x "$apps/age-of-anything.desktop"
mkdir -p "$dir/mods_private"
echo "Age of Anything is in the menu (Games). To play it in Game mode: right-click it there, Add to Steam."
