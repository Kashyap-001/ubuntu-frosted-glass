#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# ubuntu-frosted-glass: undo the install. Restores the settings saved by ./install.sh, switches the three
# extensions off, removes the icon watcher and Albert's autostart. Packages and icon files are kept
# (commands to remove them are printed at the end).
#
# Usage: ./uninstall.sh [BACKUP_FOLDER]   (default: the backup from before the first install)
set -euo pipefail

STATE=$HOME/.local/share/ubuntu-frosted-glass
BK=${1:-$STATE/latest-backup}
[ -d "$BK" ] || { echo "No backup found at $BK (was ./install.sh run on this account?)."; exit 1; }
BK=$(readlink -f "$BK")
echo "Restoring settings from $BK"

# Stop the watcher first, or it would put Colloid back while the old settings return.
echo "+ remove the icon watcher"
systemctl --user disable --now icon-theme-follow.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/icon-theme-follow.service" "$HOME/.local/bin/icon-theme-follow"
systemctl --user daemon-reload

for f in "$BK"/_*.dconf; do
    path=$(basename "$f" .dconf | tr '_' '/')
    echo "+ restore $path"
    dconf reset -f "$path"          # drop what the install wrote, then put the old values back
    dconf load "$path" < "$f"
done
if [ -f "$BK/enabled-extensions" ]; then
    echo "+ restore enabled extensions"
    gsettings set org.gnome.shell enabled-extensions "$(cat "$BK/enabled-extensions")"
fi
for e in blur-my-shell@aunetx just-perfection-desktop@just-perfection copyous@boerdereinar.dev; do
    grep -q "$e" "$BK/enabled-extensions" 2>/dev/null || gnome-extensions disable "$e" 2>/dev/null || true
done


echo "+ stop Albert starting at login"
rm -f "$HOME/.config/autostart/albert.desktop"
[ -f "$BK/albert-config" ] && cp "$BK/albert-config" "$HOME/.config/albert/config"
rm -f "$STATE/latest-backup"   # the next install backs up the settings you have then

echo
echo "Done. Log out and back in once."
echo "Still installed, remove if you like:"
echo "  icons:     rm -rf ~/.local/share/icons/Colloid*"
echo "  packages:  sudo apt purge albert fonts-ibm-plex bibata-cursor-theme"
echo "             sudo rm /etc/apt/sources.list.d/albert.list /usr/share/keyrings/albert-archive-keyring.gpg"
echo "  Firefox:   delete the 'chrome' folder in your Firefox profile and the firefox-gnome-theme lines in its user.js"
