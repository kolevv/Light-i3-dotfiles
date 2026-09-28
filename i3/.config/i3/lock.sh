#!/usr/bin/env bash
set -euo pipefail

CFG="$HOME/.config/nitrogen/bg-saved.cfg"
CACHE="$HOME/.cache/i3lock"
mkdir -p "$CACHE"

# first monitor's wallpaper from nitrogen
WALL=$(grep -m1 '^file=' "$CFG" | cut -d= -f2-)
RES=$(xdpyinfo | awk '/dimensions/{print $2}')

# regenerate only when wallpaper path/mtime or resolution changes
KEY=$(printf '%s %s %s' "$WALL" "$(stat -c %Y "$WALL")" "$RES" | md5sum | cut -c1-12)
IMG="$CACHE/$KEY.png"

if [[ ! -f $IMG ]]; then
  rm -f "$CACHE"/*.png
  convert "$WALL" -resize "${RES}^" -gravity center -extent "$RES" \
    -blur 0x8 -fill black -colorize 25% "$IMG"
fi

i3lock -i "$IMG" \
  --clock --indicator \
  --time-str="%H:%M" --date-str="%a, %d %b" \
  --time-color=ffffffff --date-color=ffffffcc \
  --time-size=48 --date-size=16 \
  --radius=110 --ring-width=8 \
  --inside-color=00000066 --ring-color=ffffff44 \
  --line-uses-inside \
  --keyhl-color=7aa2f7ff --bshl-color=f7768eff \
  --separator-color=00000000 \
  --insidever-color=00000066 --ringver-color=7aa2f7ff \
  --insidewrong-color=00000066 --ringwrong-color=f7768eff \
  --verif-text="" --wrong-text="nope" --noinput-text="" \
  --ignore-empty-password \
  "$@"
