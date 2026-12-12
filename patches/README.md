# Patches

`copyous-panel-dropdown.patch` changes [Copyous](https://github.com/boerdereinar/copyous) so its
top-bar button drops the clipboard list down under the bar, while the Win+V shortcut keeps the
popup at the cursor. Like the rest of this repository (and Copyous itself) it is GPL-3.0-or-later.

Made for Copyous 2.1.2 (extension version 12). `install.sh` skips it when it does not fit. A
Copyous update replaces the patched files: run `./install.sh --no-apt` again, then log out and in.
