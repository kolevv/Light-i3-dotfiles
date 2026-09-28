#!/usr/bin/env bash
# Human-readable i3 cheat sheet.
#
# The i3 config is the single source of truth. Annotate a binding by putting a
# line directly above it:
#     # @cheat Group | What it does [| Key text override]
#     bindsym $mod+f fullscreen toggle
# The key is derived from the bindsym itself, so it can never drift.
#
# For things that are NOT i3 bindings (XKB layout switching, polybar clicks,
# terminal shortcuts) use a standalone line, which needs its own key text:
#     # @cheatx Group | What it does | Key text

I3_CONFIG="$HOME/.config/i3/config"

sheet=$(python3 - "$I3_CONFIG" <<'PY'
import re, sys, html

cfg = open(sys.argv[1], encoding="utf-8").read().split("\n")

PRETTY = {
    "$mod": "Super", "Mod4": "Super", "Mod1": "Alt", "Control": "Ctrl",
    "Return": "Enter", "Escape": "Esc", "Print": "PrtSc", "space": "Space",
    "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "minus": "-", "plus": "+",
    "XF86AudioRaiseVolume": "Volume Up", "XF86AudioLowerVolume": "Volume Down",
    "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic Mute",
    "XF86MonBrightnessUp": "Brightness Up", "XF86MonBrightnessDown": "Brightness Down",
}

def humanise(spec):
    return " + ".join(PRETTY.get(p, p) for p in spec.split("+"))

ORDER = ["Applications", "Focus", "Windows", "Layout", "Resize",
         "Workspaces", "Appearance", "Keyboard", "Terminal", "System", "i3"]
groups = {}

for i, line in enumerate(cfg):
    s = line.strip()
    if s.startswith("# @cheatx "):
        parts = [x.strip() for x in s[len("# @cheatx "):].split("|")]
        if len(parts) >= 3:
            groups.setdefault(parts[0], []).append((parts[2], parts[1]))
    elif s.startswith("# @cheat "):
        parts = [x.strip() for x in s[len("# @cheat "):].split("|")]
        if len(parts) < 2:
            continue
        grp, desc = parts[0], parts[1]
        if len(parts) >= 3:                       # explicit key text
            key = parts[2]
        else:                                     # derive from the next bindsym
            key = ""
            for nxt in cfg[i+1:i+4]:
                m = re.match(r'\s*bindsym\s+(?:--\S+\s+)*(\S+)', nxt)
                if m:
                    key = humanise(m.group(1)); break
            if not key:
                continue
        groups.setdefault(grp, []).append((key, desc))

KEYW = 28
out = []
for grp in ORDER + [g for g in groups if g not in ORDER]:
    if grp not in groups:
        continue
    out.append('<span weight="bold">  %s</span>' % html.escape(grp.upper()))
    for key, desc in groups[grp]:
        pad = " " * max(1, KEYW - len(key))
        out.append('    <span weight="bold">%s</span>%s<span alpha="75%%">%s</span>'
                   % (html.escape(key), pad, html.escape(desc)))
    out.append(" ")
print("\n".join(out))
PY
)

if [[ -z "$sheet" ]]; then
    notify-send "i3 Cheat Sheet" "No @cheat annotations found in $I3_CONFIG"
    exit 1
fi

rofi -dmenu -i -p "cheat sheet" -no-custom -markup-rows \
    -theme "$HOME/.config/rofi/shortcuts/cheatsheet.rasi" <<< "$sheet" >/dev/null
