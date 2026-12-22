# ubuntu-frosted-glass

[![check](https://github.com/Kashyap-001/ubuntu-frosted-glass/actions/workflows/check.yml/badge.svg)](https://github.com/Kashyap-001/ubuntu-frosted-glass/actions/workflows/check.yml)
[![License: GPL-3.0](https://img.shields.io/github/license/Kashyap-001/ubuntu-frosted-glass)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/Kashyap-001/ubuntu-frosted-glass)](https://github.com/Kashyap-001/ubuntu-frosted-glass/releases/latest)
[![Awesome Rice](https://raw.githubusercontent.com/zemmsoares/awesome-rices/main/assets/awesome-rice-badge.svg)](https://github.com/zemmsoares/awesome-rices#kashyap-001)

A clean **frosted-glass** look for **Ubuntu 26.04 (GNOME 50)**, plus a few tools that make
it feel premium: Spotlight-style search, a Windows-style clipboard (Win+V) and a rotating
wallpaper slideshow. One script installs everything from its official source; one script
undoes it.

![Desktop: frosted top bar and dock](screenshots/desktop.jpg)

| | |
|---|---|
| ![Terminal glass with system info](screenshots/terminal.jpg) | ![Albert search (Super+Space) over glass apps](screenshots/search.jpg) |
| Terminal: frosted glass, readable text | Search anything: Super+Space |
| ![Text Editor and Settings side by side](screenshots/editor-settings.jpg) | ![Settings, Appearance page](screenshots/appearance.jpg) |
| Text Editor and Settings in glass | Dark style, blue accent, Colloid icons |

<p align="center"><img src="screenshots/menu.jpg" width="420" alt="Quick Settings menu in frosted glass"><br>Menus are frosted glass too</p>

Wallpapers in the screenshots are not included (they belong to their artists): use your own, or see
[where they came from](#wallpapers-in-the-screenshots).

## What you get

| | |
|---|---|
| **Frosted glass** | Top bar, dock, menus, notifications, overview and app windows (Terminal, Files, Settings, Software, Text Editor, Calculator, Resources, Clocks, Characters) get a soft frosted blur with a little grain, via [Blur my Shell](https://github.com/aunetx/blur-my-shell). The top bar uses a stronger, charcoal-tinted glass so its white text stays readable on any wallpaper, bright or black. Static blur only: it costs no GPU time while you work. |
| **Colours and type** | Dark mode, blue accent, Yaru blue dark theme, [Colloid](https://github.com/vinceliuice/Colloid-icon-theme) icons, [Bibata](https://github.com/ful1e5/Bibata_Cursor) Modern Ice cursor, [IBM Plex Sans](https://github.com/IBM/plex) 10.5. |
| **Search (Super+Space)** | [Albert](https://github.com/albertlauncher/albert) with a matching *Charcoal Glass* theme: apps, files, calculator (units and currencies), lock/log out/shut down, web search, links, Obsidian notes. A separate app, so it can never crash your desktop. |
| **Clipboard (Super+V)** | [Copyous](https://github.com/boerdereinar/copyous): Windows-style history with pinning and images (screenshots included); click pastes. The top-bar button drops the list down under the bar. |
| **Snappier desktop** | [Just Perfection](https://gitlab.gnome.org/jrahmatzadeh/just-perfection): animations ~40% faster, desktop (not overview) after login. Compact floating dock. |
| **Light and dark** | Ubuntu's Dark Style button resets icons to Yaru; a tiny watcher (Rust, ~7 MB) puts Colloid back in either mode, and makes window glass more see-through in light mode so the frost still shows. |
| **Wallpaper slideshow** | Put pictures in `~/Pictures/Wallpapers`: they rotate every 30 minutes with a 5-second fade, on the desktop and lock screen. No pictures? It rotates Ubuntu's own built-in wallpapers instead (dark and colourful ones). Added pictures later? Run `scripts/make-slideshow`. |
| **Firefox** | Optional [firefox-gnome-theme](https://github.com/rafaelmardojai/firefox-gnome-theme) so Firefox matches the rest (CSS only). |

## Install

```bash
git clone https://github.com/Kashyap-001/ubuntu-frosted-glass.git
cd ubuntu-frosted-glass
./install.sh --dry-run   # see every step first, nothing changes
./install.sh             # asks for your password once (fonts, cursor, Albert); click Install on 3 dialogs
```

Then log out and back in once.

| Option | Effect |
|---|---|
| `--no-apt` | skip everything that needs sudo (fonts, cursor, Albert) |
| `--no-albert` | no Super+Space search |
| `--no-firefox` | leave Firefox alone |
| `--no-patch` | keep Copyous's top-bar button as a popup |

**Icon watcher:** the installer downloads the ready-made Rust watcher (290 KB, ~7 MB in memory) from the
[v1.1.0 release](https://github.com/Kashyap-001/ubuntu-frosted-glass/releases/tag/v1.1.0) and only uses it if its
SHA-256 matches the one written in `install.sh`. No Rust needed. If that fails (no internet, not a 64-bit Intel/AMD
PC), it builds `icon-theme-follow/` with `cargo` when Rust is installed, else uses an equivalent shell version.

## Change the wallpapers

The slideshow rotates the pictures in `~/Pictures/Wallpapers` (Ubuntu's own wallpapers if that folder is empty).

1. Add or delete pictures (`.jpg`, `.png`, `.webp`) in `~/Pictures/Wallpapers`.
2. Rebuild the slideshow, from the cloned folder:

```bash
./scripts/make-slideshow                           # ~/Pictures/Wallpapers, 30 minutes each
./scripts/make-slideshow ~/Pictures/Wallpapers 15  # 15 minutes each
./scripts/make-slideshow ~/Pictures/Other 60       # another folder, 1 hour each
```

Each change fades over 5 seconds, on the desktop and the lock screen. One fixed picture instead:
Settings > Appearance > pick it.

## Undo

```bash
./uninstall.sh
```

Your previous settings are saved before anything changes (`~/.local/share/ubuntu-frosted-glass/backup-*`);
`uninstall.sh` puts back the ones from before your first install (running `install.sh` again is safe), switches the three extensions off and removes the watcher and
Albert's autostart. It prints the commands to remove the packages and icons too.

## Notes

- **Requirements:** Ubuntu 26.04, GNOME 50, Wayland or X11. Other GNOME 48+ systems may work; the
  installer warns first.
- **Performance:** everything that runs all the time is compiled (GNOME, Albert, the watcher) or a GNOME
  extension; together the additions use about 120 MB of RAM and 0% CPU when idle.
- **Several keyboard layouts?** Super+Space switches layouts then, so Albert uses Alt+Space.
- **Copyous updates** replace the patched files: run `./install.sh --no-apt` again, then log out and in.
- **Wallpapers are not included**: pictures belong to their artists, and the ones in the screenshots are not free to share. Use your own (respecting their copyright), or Ubuntu's built-in ones.
- Albert can't search individual GNOME Settings pages or switch windows on Wayland.

## Wallpapers in the screenshots

Not included in this repo: they belong to their artists. Where they came from, as far as known:

| Screenshot | Wallpaper | Credit |
|---|---|---|
| desktop | Blue forest temple | Artist unknown |
| terminal | Sky ships over clouds | Artist unknown |
| appearance | Cherry-blossom gate | [wallup.net](https://wallup.net) (credited in the file) |
| search, menu | Butterfly at night | [wallup.net](https://wallup.net) (credited in the file) |
| editor-settings | Night scene (behind the glass) | AI image credited to "dreamsofbooks" in the file |

Some of these, and many more in the same style, are in
[WallpaperAccess: Anime Desktop](https://wallpaperaccess.com/anime-desktop). Download the ones you like into
`~/Pictures/Wallpapers`, then run `./scripts/make-slideshow`.

## Contributing

Bug reports and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Questions and your own
screenshots go in [Discussions](https://github.com/Kashyap-001/ubuntu-frosted-glass/discussions).

## Credits and licenses

Copyright (C) 2026 Kashyap-001. This repository (scripts, settings, the Charcoal Glass theme, the
watcher and the Copyous patch) is free software under the **GNU GPL v3.0 or later** ([LICENSE](LICENSE)):
you may use, change and share it, and shared changed versions must stay under the GPL. Everything else is
downloaded from its official source and keeps its own license:

| Project | License |
|---|---|
| [Blur my Shell](https://github.com/aunetx/blur-my-shell) | GPL-3.0 |
| [Copyous](https://github.com/boerdereinar/copyous) | GPL-3.0 |
| [Just Perfection](https://gitlab.gnome.org/jrahmatzadeh/just-perfection) | GPL-3.0 |
| [Colloid icon theme](https://github.com/vinceliuice/Colloid-icon-theme) | GPL-3.0 |
| [Bibata cursor](https://github.com/ful1e5/Bibata_Cursor) | GPL-3.0 |
| [Yaru](https://github.com/ubuntu/yaru) | GPL-3.0 / CC-BY-SA |
| [IBM Plex](https://github.com/IBM/plex) | OFL-1.1 |
| [Albert](https://github.com/albertlauncher/albert) | its own license |
| [firefox-gnome-theme](https://github.com/rafaelmardojai/firefox-gnome-theme) | Unlicense |
