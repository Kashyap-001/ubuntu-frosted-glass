#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# ubuntu-frosted-glass: a clean frosted-glass look for Ubuntu 26.04 (GNOME 50).
# Installs everything from its official source and applies the settings. Your current settings are
# backed up first; ./uninstall.sh puts them back. Safe to run again.
#
# Usage: ./install.sh [--dry-run] [--no-apt] [--no-albert] [--no-firefox] [--no-patch]
#   --dry-run     show what would happen, change nothing
#   --no-apt      skip everything that needs sudo (fonts, cursor, Albert)
#   --no-albert   skip the Albert launcher (Super+Space search)
#   --no-firefox  skip the Firefox GNOME style
#   --no-patch    skip the Copyous top-bar dropdown patch
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
DRY=0 APT=1 ALBERT=1 FIREFOX=1 PATCH=1
for a in "$@"; do
    case $a in
        --dry-run) DRY=1 ;; --no-apt) APT=0 ;; --no-albert) ALBERT=0 ;;
        --no-firefox) FIREFOX=0 ;; --no-patch) PATCH=0 ;;
        -h|--help) sed -n 3,12p "$0"; exit 0 ;;
        *) echo "Unknown option: $a (see --help)"; exit 1 ;;
    esac
done

say()  { printf '\n\033[1;34m== %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*"; }
run()  { echo "+ $*"; [ "$DRY" = 1 ] || "$@"; }

EXTS=(blur-my-shell@aunetx just-perfection-desktop@just-perfection copyous@boerdereinar.dev)
DCONF_PATHS=(/org/gnome/desktop/interface/ /org/gnome/desktop/background/ /org/gnome/desktop/screensaver/
             /org/gnome/desktop/wm/keybindings/ /org/gnome/settings-daemon/plugins/media-keys/
             /org/gnome/shell/extensions/blur-my-shell/ /org/gnome/shell/extensions/just-perfection/
             /org/gnome/shell/extensions/copyous/ /org/gnome/shell/extensions/dash-to-dock/
             /org/gnome/shell/keybindings/)
STATE=$HOME/.local/share/ubuntu-frosted-glass

# ---------------------------------------------------------------- checks
. /etc/os-release
GNOME_MAJOR=$(gnome-shell --version 2>/dev/null | grep -o '[0-9]\+' | head -1 || true)
if [ "${ID:-}" != ubuntu ] || [ "${GNOME_MAJOR:-0}" -lt 48 ]; then
    warn "Made for Ubuntu 26.04 with GNOME 50 (found: ${PRETTY_NAME:-?}, GNOME ${GNOME_MAJOR:-none})."
    read -r -p "Continue anyway? [y/N] " ok; [ "$ok" = y ] || exit 1
fi
[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || { echo "Run this from your desktop session (a terminal on the desktop)."; exit 1; }

# ---------------------------------------------------------------- 1. backup
say "1/9 Backing up your current settings"
BK=$STATE/backup-$(date +%Y%m%d-%H%M%S)
run mkdir -p "$BK"
for p in "${DCONF_PATHS[@]}"; do
    f="$BK/$(echo "$p" | tr '/' '_').dconf"
    echo "+ dconf dump $p > $f"; [ "$DRY" = 1 ] || dconf dump "$p" > "$f"
done
echo "+ save enabled extensions"; [ "$DRY" = 1 ] || gsettings get org.gnome.shell enabled-extensions > "$BK/enabled-extensions"
# Uninstall restores the backup from before the FIRST install: a re-run would back up the glass look itself.
[ "$DRY" = 1 ] || [ -e "$STATE/latest-backup" ] || ln -sfn "$BK" "$STATE/latest-backup"

# ---------------------------------------------------------------- 2. packages (sudo)
if [ "$APT" = 1 ]; then
    say "2/9 Packages: IBM Plex font, Bibata cursor, tools (asks for your password)"
    run sudo apt-get update
    run sudo apt-get install -y fonts-ibm-plex bibata-cursor-theme git curl gpg patch
    if [ "$ALBERT" = 1 ] && ! command -v albert >/dev/null; then
        # Albert's official repository (openSUSE build service); key fingerprint pinned.
        REPO="https://download.opensuse.org/repositories/home:/manuelschneid3r/xUbuntu_${VERSION_ID}"
        FPR=A4B83CD05FDF5C5178482D4A1488EB46E192A257
        if curl -fsI "$REPO/Release.key" >/dev/null; then
            tmp=$(mktemp -d); curl -fsSL "$REPO/Release.key" -o "$tmp/key"
            got=$(gpg --show-keys --with-colons "$tmp/key" | awk -F: '/^fpr/{print $10; exit}')
            if [ "$got" = "$FPR" ]; then
                echo "+ add Albert repository (key $FPR)"
                if [ "$DRY" = 0 ]; then
                    gpg --dearmor < "$tmp/key" | sudo tee /usr/share/keyrings/albert-archive-keyring.gpg >/dev/null
                    echo "deb [signed-by=/usr/share/keyrings/albert-archive-keyring.gpg] $REPO/ /" \
                        | sudo tee /etc/apt/sources.list.d/albert.list >/dev/null
                fi
                run sudo apt-get update
                run sudo apt-get install -y albert
            else
                warn "Albert's key is not the expected one ($got): Albert skipped."
            fi
        else
            warn "Albert has no build for Ubuntu $VERSION_ID yet: Albert skipped."
        fi
    fi
else
    say "2/9 Packages skipped (--no-apt)"
fi

# ---------------------------------------------------------------- 3. extensions
say "3/9 GNOME extensions (click Install in each dialog)"
for e in "${EXTS[@]}"; do
    if gnome-extensions info "$e" >/dev/null 2>&1; then
        run gnome-extensions enable "$e"
    else
        echo "+ install $e from extensions.gnome.org"
        if [ "$DRY" = 0 ]; then
            # Ask GNOME Shell itself: it answers once you clicked Install and the extension runs.
            out=$(gdbus call --session --timeout 300 --dest org.gnome.Shell --object-path /org/gnome/Shell \
                --method org.gnome.Shell.Extensions.InstallRemoteExtension "$e" 2>&1) || true
            case $out in
                *cancelled*) ;;
                *) for _ in $(seq 60); do gnome-extensions info "$e" >/dev/null 2>&1 && break; sleep 1; done ;;
            esac
            gnome-extensions info "$e" >/dev/null 2>&1 || warn "$e was not installed (${out:-no answer})."
        fi
    fi
done

# ---------------------------------------------------------------- 4. icons
say "4/9 Colloid icons (user-level, ~90 MB)"
SRC=$HOME/.local/src/Colloid-icon-theme
if [ -d "$SRC/.git" ]; then run git -C "$SRC" pull --ff-only
else run git clone --depth 1 https://github.com/vinceliuice/Colloid-icon-theme.git "$SRC"; fi
[ "$DRY" = 1 ] || (cd "$SRC" && ./install.sh -t default -s default >/dev/null)
echo "+ add Adwaita as fallback icons (Colloid falls back to KDE's breeze, absent on Ubuntu)"
[ "$DRY" = 1 ] || for d in "$HOME"/.local/share/icons/Colloid*; do
    sed -i 's/^Inherits=hicolor,breeze$/Inherits=hicolor,Adwaita,breeze/' "$d/index.theme"
done

# ---------------------------------------------------------------- 5. settings
say "5/9 Look: blue accent, dark Yaru, Colloid icons, Bibata cursor, IBM Plex, frosted glass, compact dock"
load() { echo "+ dconf load $1 < $2"; [ "$DRY" = 1 ] || dconf load "$1" < "$HERE/config/dconf/$2"; }
load /org/gnome/desktop/interface/ interface.dconf
load /org/gnome/shell/extensions/blur-my-shell/ blur-my-shell.dconf
load /org/gnome/shell/extensions/just-perfection/ just-perfection.dconf
load /org/gnome/shell/extensions/copyous/ copyous.dconf
load /org/gnome/shell/extensions/dash-to-dock/ dash-to-dock.dconf
echo "+ free Super+V for the clipboard (GNOME's notification list keeps Super+M)"
[ "$DRY" = 1 ] || gsettings set org.gnome.shell.keybindings toggle-message-tray "['<Super>m']"

# ---------------------------------------------------------------- 6. copyous patch
if [ "$PATCH" = 1 ]; then
    say "6/9 Copyous: the top-bar button drops the list down (Win+V keeps the popup)"
    EXT=$HOME/.local/share/gnome-shell/extensions/copyous@boerdereinar.dev
    if [ -d "$EXT" ] && patch -d "$EXT" -p1 --forward --dry-run -s < "$HERE/patches/copyous-panel-dropdown.patch" >/dev/null 2>&1; then
        run patch -d "$EXT" -p1 --forward -s -i "$HERE/patches/copyous-panel-dropdown.patch"
    else
        echo "  skipped: already applied, Copyous missing, or a Copyous version this patch does not fit"
    fi
fi

# ---------------------------------------------------------------- 7. icon watcher
say "7/9 Icon watcher: keeps Colloid icons when you switch light/dark (Ubuntu resets them to Yaru)"
BIN=$HOME/.local/bin/icon-theme-follow; got=0
# 1) Ready-made Rust binary from this repo's v1.1.0 release, refused unless its SHA-256 matches.
REL=https://github.com/Kashyap-001/ubuntu-frosted-glass/releases/download/v1.1.0/icon-theme-follow-x86_64-linux
SHA=26fb4ce7062314b9d3b033e0571c86c3a26680c88b53dc5319c8845154e8d71e
if [ "$(uname -m)" = x86_64 ]; then
    echo "+ download the Rust watcher (290 KB) from the v1.1.0 release and check its SHA-256"
    if [ "$DRY" = 1 ]; then got=1
    else
        tmp=$(mktemp "$STATE/watcher.XXXXXX")
        if curl -fsSL "$REL" -o "$tmp" && echo "$SHA  $tmp" | sha256sum -c --status \
            && chmod +x "$tmp" && "$tmp" --version >/dev/null 2>&1; then
            install -Dm755 "$tmp" "$BIN"; got=1
        else
            warn "Ready-made watcher not usable here (download, checksum or start failed): trying the next way."
        fi
        rm -f "$tmp"
    fi
fi
# 2) Build it, if Rust is installed. Build output stays in ~/.cache, out of this folder.
if [ "$got" = 0 ] && command -v cargo >/dev/null; then
    export CARGO_TARGET_DIR=$HOME/.cache/ubuntu-frosted-glass/target
    M=$HERE/icon-theme-follow/Cargo.toml
    if run cargo build --release --locked --manifest-path "$M" || run cargo build --release --manifest-path "$M"; then
        run install -Dm755 "$CARGO_TARGET_DIR/release/icon-theme-follow" "$BIN"; got=1
    else
        warn "Building the watcher failed (it needs: sudo apt install libglib2.0-dev pkg-config)."
    fi
fi
# 3) Shell version: same job, more memory.
if [ "$got" = 0 ]; then
    echo "  using the shell version (works the same, ~15 MB)."
    run install -Dm755 "$HERE/scripts/icon-theme-follow.sh" "$BIN"
fi
run install -Dm644 "$HERE/systemd/icon-theme-follow.service" "$HOME/.config/systemd/user/icon-theme-follow.service"
run systemctl --user daemon-reload
run systemctl --user enable icon-theme-follow.service
run systemctl --user restart icon-theme-follow.service

# ---------------------------------------------------------------- 8. albert
if [ "$ALBERT" = 1 ] && command -v albert >/dev/null; then
    say "8/9 Albert: Charcoal Glass theme, plugins, Super+Space, start at login"
    run install -Dm644 "$HERE/config/albert/themes/Charcoal Glass.ini" \
        "$HOME/.local/share/albert/widgetsboxmodel/themes/Charcoal Glass.ini"
    [ -f "$HOME/.config/albert/config" ] && run cp "$HOME/.config/albert/config" "$BK/albert-config"
    run install -Dm644 "$HERE/config/albert/config" "$HOME/.config/albert/config"
    run install -Dm644 /usr/share/applications/albert.desktop "$HOME/.config/autostart/albert.desktop"
    # Wayland: Albert cannot grab keys itself, so GNOME runs `albert toggle` on Super+Space.
    sources=$(gsettings get org.gnome.desktop.input-sources sources)
    if [ "$(grep -o "('" <<< "$sources" | wc -l)" -le 1 ]; then
        run gsettings set org.gnome.desktop.wm.keybindings switch-input-source "['XF86Keyboard']"
        key='<Super>space'
    else
        key='<Alt>space'; warn "You have several keyboard layouts (Super+Space switches them): Albert uses Alt+Space."
    fi
    MK=org.gnome.settings-daemon.plugins.media-keys
    KP=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ufg-albert/
    list=$(gsettings get $MK custom-keybindings)
    paths=$(python3 -c "import ast,sys; print('\n'.join(ast.literal_eval(sys.argv[1].replace('@as ',''))))" "$list")
    # Reuse an existing "albert toggle" shortcut instead of adding a second one with the same keys.
    while read -r k; do
        [ -n "$k" ] || continue
        if [ "$(gsettings get "$MK.custom-keybinding:$k" command)" = "'albert toggle'" ]; then
            KP=$k; echo "  reusing your existing Albert shortcut ($k)"; break
        fi
    done <<< "$paths"
    run gsettings set "$MK.custom-keybinding:$KP" name 'Albert'
    run gsettings set "$MK.custom-keybinding:$KP" command 'albert toggle'
    run gsettings set "$MK.custom-keybinding:$KP" binding "$key"
    if ! grep -qxF "$KP" <<< "$paths"; then
        new=$(python3 -c "import ast,sys; l=ast.literal_eval(sys.argv[1].replace('@as ','')); l.append(sys.argv[2]); print(l)" "$list" "$KP")
        run gsettings set $MK custom-keybindings "$new"
    fi
    pgrep -u "$(id -u)" -x albert >/dev/null && run albert quit || true   # this user's Albert only
    [ "$DRY" = 1 ] || (setsid albert --platform xcb >/dev/null 2>&1 < /dev/null &)
else
    say "8/9 Albert skipped"
fi

# ---------------------------------------------------------------- 9. wallpapers + firefox
say "9/9 Wallpaper slideshow and Firefox style"
pics() { find "$1" -maxdepth 1 \( -type f -o -type l \) \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null; }
if [ -n "$(pics "$HOME/Pictures/Wallpapers")" ]; then
    run "$HERE/scripts/make-slideshow" "$HOME/Pictures/Wallpapers" 30
else
    # No pictures of your own: rotate Ubuntu's built-in wallpapers (free licence, already installed),
    # skipping the light and grey ones so they suit the dark glass.
    SYS=$STATE/ubuntu-wallpapers
    echo "+ no pictures in ~/Pictures/Wallpapers: slideshow of Ubuntu's own wallpapers (links in $SYS)"
    if [ "$DRY" = 0 ]; then
        rm -rf "$SYS"; mkdir -p "$SYS"
        while read -r f; do ln -s "$f" "$SYS/"; done < <(pics /usr/share/backgrounds | grep -viE 'light|grey|gray' || true)
        if [ -n "$(pics "$SYS")" ]; then "$HERE/scripts/make-slideshow" "$SYS" 30
        else echo "  no Ubuntu wallpapers found: wallpaper unchanged"; fi
    fi
fi
if [ "$FIREFOX" = 1 ]; then
    prof=""
    # Firefox snap (Ubuntu's default) keeps its profiles under ~/snap.
    for base in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox" "$HOME/snap/firefox/common/.mozilla/firefox"; do
        ini="$base/installs.ini"; [ -f "$ini" ] || ini="$base/profiles.ini"
        [ -f "$ini" ] || continue
        rel=$(grep -m1 '^Default=' "$ini" | cut -d= -f2-)
        [ -n "$rel" ] && [ -d "$base/$rel" ] && { prof="$base/$rel"; break; }
    done
    if [ -z "$prof" ]; then
        echo "  no Firefox profile found: skipped"
    else
        chrome="$prof/chrome"
        if [ -d "$chrome/firefox-gnome-theme/.git" ]; then run git -C "$chrome/firefox-gnome-theme" pull --ff-only
        else run git clone --depth 1 https://github.com/rafaelmardojai/firefox-gnome-theme.git "$chrome/firefox-gnome-theme"; fi
        for css in userChrome userContent; do
            if [ ! -f "$chrome/$css.css" ]; then
                echo "+ create $chrome/$css.css"
                [ "$DRY" = 1 ] || echo "@import \"firefox-gnome-theme/$css.css\";" > "$chrome/$css.css"
            elif ! grep -q firefox-gnome-theme "$chrome/$css.css"; then
                warn "$chrome/$css.css already has your own styles: add  @import \"firefox-gnome-theme/$css.css\";  as its first line."
            fi
        done
        if ! grep -q 'legacyUserProfileCustomizations.stylesheets", true' "$prof/user.js" 2>/dev/null; then
            echo "+ add the theme's 5 settings to $prof/user.js"
            [ "$DRY" = 1 ] || { echo '// ubuntu-frosted-glass: firefox-gnome-theme settings'; cat "$HERE/config/firefox/user.js"; } >> "$prof/user.js"
        fi
    fi
fi

say "Done"
echo "Backup of this run: $BK"
echo "Undo everything: ./uninstall.sh (puts back your settings from before the first install)"
echo "Log out and back in once, so every extension and the Copyous patch load fresh."
