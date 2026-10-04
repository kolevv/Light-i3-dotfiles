#!/usr/bin/env bash
# Reproduce this i3 desktop on a fresh machine.
#
#   ./scripts/bootstrap.sh            # packages + special cases + deploy configs
#   ./scripts/bootstrap.sh --no-deploy   # skip the stow step
#   ./scripts/bootstrap.sh --deploy-only # only stow the configs
#
# Supports apt (Debian/Ubuntu/Mint), pacman (Arch) and dnf (Fedora).

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="$REPO/packages/desktop.tsv"
STOW_PKGS=(alacritty bin fastfetch gtk i3 picom polybar rofi)

info(){ printf '\033[0;34m[..]\033[0m %s\n' "$1"; }
ok(){   printf '\033[0;32m[ok]\033[0m %s\n' "$1"; }
warn(){ printf '\033[1;33m[!!]\033[0m %s\n' "$1"; }

DEPLOY=1; PKGS=1
for a in "$@"; do
    case "$a" in
        --no-deploy)   DEPLOY=0 ;;
        --deploy-only) PKGS=0 ;;
        *) echo "unknown flag: $a"; exit 2 ;;
    esac
done

# ── Detect the package manager ────────────────────────────────────────────
if   command -v apt-get >/dev/null; then MGR=apt;    COL=2
elif command -v pacman  >/dev/null; then MGR=pacman; COL=3
elif command -v dnf     >/dev/null; then MGR=dnf;    COL=4
else echo "No supported package manager (apt/pacman/dnf)."; exit 1
fi
info "Package manager: $MGR"

install_pkgs(){
    local names=("$@")
    case "$MGR" in
        apt)    sudo apt-get update && sudo apt-get install -y "${names[@]}" ;;
        pacman) sudo pacman -Syu --needed --noconfirm "${names[@]}" ;;
        dnf)    sudo dnf install -y "${names[@]}" ;;
    esac
}

if [[ "$PKGS" == 1 ]]; then
    # Read column $COL, skipping comments and "-" (handled as special cases).
    mapfile -t WANT < <(awk -F'\t' -v c="$COL" '!/^#/ && NF>=4 && $c != "-" {print $c}' "$MANIFEST")
    info "Installing ${#WANT[@]} packages..."
    # Install one at a time so a single bad name on a new distro release does
    # not abort the whole run (apt exits 100 on any unknown package).
    FAILED=()
    for p in "${WANT[@]}"; do install_pkgs "$p" >/dev/null 2>&1 || FAILED+=("$p"); done
    ok "Packages installed."
    ((${#FAILED[@]})) && warn "Could not install: ${FAILED[*]}"

    # ── SPECIAL CASES ─────────────────────────────────────────────────────
    # 1. i3lock-color. i3/.config/i3/lock.sh uses --clock, --ring-color,
    #    --keyhl-color etc. Plain i3lock (what apt/dnf ship as "i3lock") does
    #    NOT support these: the lock screen would come up blank. Arch has it in
    #    the AUR as i3lock-color; elsewhere we build from source.
    if i3lock --version 2>&1 | grep -q '\.c\.'; then
        ok "i3lock-color already present."
    else
        warn "Building i3lock-color from source (plain i3lock lacks lock.sh's flags)..."
        if [[ "$MGR" == apt ]]; then
            sudo apt-get install -y autoconf gcc make pkg-config libpam0g-dev \
                libcairo2-dev libfontconfig1-dev libxcb-composite0-dev libev-dev \
                libx11-xcb-dev libxcb-xkb-dev libxcb-xinerama0-dev libxcb-randr0-dev \
                libxcb-image0-dev libxcb-util-dev libxcb-xrm-dev libxkbcommon-dev \
                libxkbcommon-x11-dev libjpeg-dev git
        fi
        tmp="$(mktemp -d)"
        git clone --depth 1 https://github.com/Raymo111/i3lock-color "$tmp/i3lock-color"
        ( cd "$tmp/i3lock-color" && ./install-i3lock-color.sh )
        rm -rf "$tmp"
        ok "i3lock-color installed."
    fi

    # 2. 0xProto Nerd Font. No distro packages it outside the Arch AUR, and the
    #    i3, polybar, alacritty and rofi configs all name it explicitly.
    if fc-list | grep -qi '0xproto'; then
        ok "0xProto Nerd Font already present."
    else
        info "Downloading 0xProto Nerd Font..."
        mkdir -p "$HOME/.local/share/fonts"
        tmp="$(mktemp -d)"
        curl -fsSL -o "$tmp/0xProto.zip" \
            https://github.com/ryanoasis/nerd-fonts/releases/latest/download/0xProto.zip
        unzip -oq "$tmp/0xProto.zip" -d "$HOME/.local/share/fonts"
        rm -rf "$tmp"
        fc-cache -f >/dev/null
        ok "0xProto Nerd Font installed."
    fi

    # 3. Non-file state: hide the IBus "EN" tray indicator, which duplicates
    #    polybar's own keyboard-layout module.
    if command -v gsettings >/dev/null; then
        # Hide the "EN" tray indicator; polybar already shows the layout.
        gsettings set org.freedesktop.ibus.panel show-icon-on-systray false 2>/dev/null \
            && ok "IBus tray icon hidden." || true
        # Stop IBus stamping its engine's layout over the X one. With this
        # false (the default), activating the engine collapses the configured
        # "us,bg" groups back to plain "us", and Win+Space silently stops
        # switching layouts because there is only one group left.
        gsettings set org.freedesktop.ibus.general use-system-keyboard-layout true 2>/dev/null \
            && ok "IBus set to respect the system keyboard layout." || true

        # 4. Dark mode for GTK4/libadwaita apps. The gtk/ stow package covers
        #    GTK2 and GTK3 with plain config files, but libadwaita apps ignore
        #    the theme name and ask xdg-desktop-portal whether dark is
        #    preferred; the portal answers from this gsetting. The gtk-theme
        #    and icon-theme keys are set to match only so a GUI theme switcher
        #    does not later show a value that disagrees with settings.ini.
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null \
            && ok "Dark colour scheme set for libadwaita apps." || true
        gsettings set org.gnome.desktop.interface gtk-theme 'Mint-Y-Dark-Aqua' 2>/dev/null || true
        gsettings set org.gnome.desktop.interface icon-theme 'Mint-Y-Aqua' 2>/dev/null || true
    fi
fi

# ── Deploy configs with stow ──────────────────────────────────────────────
if [[ "$DEPLOY" == 1 ]]; then
    command -v stow >/dev/null || { echo "stow is not installed."; exit 1; }
    info "Stowing: ${STOW_PKGS[*]}"
    cd "$REPO"
    for p in "${STOW_PKGS[@]}"; do
        # --adopt would pull existing files INTO the repo; we want the repo to
        # win, so refuse rather than silently clobber either side.
        if stow -t "$HOME" -R "$p" 2>/dev/null; then
            ok "stowed $p"
        else
            warn "conflict stowing '$p' -- move the existing real file aside, e.g.:"
            warn "    mv ~/.config/$p ~/.config/$p.bak   then re-run"
        fi
    done
    chmod +x "$HOME/.local/bin/"* 2>/dev/null || true
fi

cat <<'EOT'

Done. Remaining manual steps:
  - Set your wallpaper:  nitrogen --set-zoom-fill wallpapers/<file>   (or use the GUI)
  - Log into an i3 session.
  - picom animations (picom.conf) need picom 12+. Distro picom 10.x runs
    picom-safe.conf, which is what the i3 config loads by default.
EOT
