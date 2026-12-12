#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Keeps the Colloid icons in both light and dark mode (2026-12-12).
# Ubuntu's Dark Style button (gnome-shell ui/status/darkMode.js) and Settings -> Appearance reset the icon
# theme to Yaru-*. This waits for GNOME to report a change (no polling, idle in between) and puts back
# Colloid-Dark (dark mode) or Colloid-Light (light mode).
# Runs as: systemctl --user status icon-theme-follow.service  (part of ubuntu-frosted-glass, GPL-3.0-or-later)
# Fallback used when Rust is not installed; the Rust version (icon-theme-follow/) does the same in one ~7 MB process.
set -u
DARK=Colloid-Dark
LIGHT=Colloid-Light

fix() {
    local scheme want now
    scheme=$(gsettings get org.gnome.desktop.interface color-scheme)
    if [ "$scheme" = "'prefer-dark'" ]; then want=$DARK; else want=$LIGHT; fi
    now=$(gsettings get org.gnome.desktop.interface icon-theme)
    # Setting the same value again would fire another change event, so only write when different.
    [ "$now" = "'$want'" ] || gsettings set org.gnome.desktop.interface icon-theme "$want"
}

fix
# gsettings monitor takes one key or the whole schema: watch the schema, act only on these two keys.
gsettings monitor org.gnome.desktop.interface | while read -r line; do
    case $line in
        # Wait for GNOME to apply the change first: an immediate second change can leave GNOME Shell on Yaru icons.
        color-scheme:*|icon-theme:*) sleep 2; fix ;;
    esac
done
