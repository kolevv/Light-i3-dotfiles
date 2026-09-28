#!/usr/bin/env bash
pkill -x polybar
while pgrep -x polybar >/dev/null; do sleep 0.2; done

for m in $(polybar --list-monitors | cut -d: -f1); do
  MONITOR=$m polybar --reload main 2>&1 | tee /tmp/polybar-$m.log &
done
