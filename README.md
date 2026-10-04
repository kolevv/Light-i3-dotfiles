# Light-i3-dotfiles

i3 desktop config. Forked from [Miraakz9/Light-i3-dotfiles](https://github.com/Miraakz9/Light-i3-dotfiles)
and reworked: vim-correct navigation, generated cheat sheet, PipeWire volume,
logind brightness, multi-distro bootstrap.

## Fresh machine

```bash
sudo apt install -y git stow        # or: pacman -S git stow / dnf install git stow
git clone git@github.com:kolevv/Light-i3-dotfiles.git ~/Light-i3-dotfiles
cd ~/Light-i3-dotfiles
./scripts/bootstrap.sh
```

Then log into an i3 session and set a wallpaper with `nitrogen`.

`bootstrap.sh` detects apt/pacman/dnf, installs from the manifest, handles the
two things a package list can't express (below), and symlinks the configs.

| flag | |
|---|---|
| *(none)* | packages + symlinks |
| `--no-deploy` | packages only |
| `--deploy-only` | symlinks only |

## How it works

Each top-level directory is a [GNU Stow](https://www.gnu.org/software/stow/)
package whose contents mirror `$HOME`:

```
i3/.config/i3/config     ->  ~/.config/i3/config
bin/.local/bin/cpu-temp  ->  ~/.local/bin/cpu-temp
```

`stow -t ~ i3` points `~/.config/i3` at this repo's `i3/.config/i3`. Configs are
edited in place through the symlink, so `git status` shows your changes with
nothing to copy back.

| package | |
|---|---|
| `i3` | wm config, `lock.sh` |
| `polybar` | bar, multi-monitor `launch.sh` |
| `rofi` | launcher, powermenu, cheat sheet |
| `picom` | `picom-safe.conf` (default), `picom.conf` (needs picom 12+) |
| `alacritty` | terminal |
| `fastfetch` | fetch config |
| `bin` | `brightness-safe`, `cpu-temp`, `picom-toggle`, `redshift-toggle` |
| `gtk` | dark GTK2/3/4 theme for app windows |

Add one: create `<name>/<path relative to $HOME>/`, add it to `STOW_PKGS` in
`scripts/bootstrap.sh`, run `stow -t ~ <name>`. Remove one: `stow -t ~ -D <name>`.

## Packages

`packages/desktop.tsv` maps each package to its apt/pacman/dnf name plus why
it's there. Curated by hand — `apt-mark showmanual` returns ~2000 entries on
Mint and is worthless as a manifest.

Two cases it can't express, both automated in `bootstrap.sh`:

- **i3lock-color**, not `i3lock`. `lock.sh` uses `--clock`, `--ring-color` and
  friends; distro `i3lock` lacks them, so it installs cleanly and then the lock
  screen comes up blank. Built from source on Debian-likes, packaged on Arch.
- **0xProto Nerd Font**, named by the i3, polybar, alacritty and rofi configs.
  Packaged nowhere outside the Arch AUR, so it's fetched from the nerd-fonts
  release.

## Keybindings

`Super+a`. Generated from the i3 config at runtime, so it can't go stale.
Document a binding with a comment above it:

```
# @cheat Windows | Fullscreen on/off
bindsym $mod+f fullscreen toggle
```

Description comes from the comment, key is read from the `bindsym`. A third `|`
field overrides the key text. `@cheatx Group | Description | Keys` covers things
that aren't i3 bindings at all — XKB layout switching, polybar clicks.

Navigation is vim-correct: `h` left, `j` down, `k` up, `l` right — in focus,
move and resize alike.

## Notes

- Volume uses `wpctl` with `-l 1.5`, capping boost at 150%. `pactl
  set-sink-volume +10%` has no ceiling and walks into distortion.
- Brightness goes through logind's `SetBrightness`: no root, no `video` group,
  no re-login.
- Sensors resolve by name, not hwmon number — those shift between boots.
- IBus needs `use-system-keyboard-layout true`, else it overwrites the `us,bg`
  layout groups with its own engine's and Win+Space stops switching.
- `picom.conf` (animations, rounded corners) needs picom 12+. Distro picom 10.x
  runs `picom-safe.conf`, which carries the same opacity rules in v10 syntax.
- GTK dark mode lives in the `gtk` package's `settings.ini` files, not in
  `gsettings`. There is no XSETTINGS daemon in this session, so nothing
  publishes the `gsettings` appearance keys to GTK apps — GTK3 instead reads
  `/etc/gtk-3.0/settings.ini`, which Mint ships pointing at `Yaru`, a theme it
  does not install, so GTK falls back to built-in Adwaita *light*. That is the
  whole reason app windows were white. Change the theme in
  `gtk/.config/gtk-{2,3,4}.0/`; a GUI theme switcher will appear to work and
  change nothing. libadwaita apps are the exception — they ask
  xdg-desktop-portal, which reads the `color-scheme` gsetting, so
  `bootstrap.sh` sets that too.
- Stowing `gtk` collides with the `~/.gtkrc-2.0` that Mint's control centre
  writes. Move it aside (`mv ~/.gtkrc-2.0{,.bak}`) and re-run; the repo copy
  keeps its wider-scrollbar tweak.

Rofi themes from [adi1090x/rofi](https://github.com/adi1090x/rofi). MIT.
