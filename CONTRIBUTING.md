# Contributing

Thanks for helping! Bug reports, fixes, and ideas that keep the look clean and the system light are all welcome.

## Report a problem

Open an [issue](https://github.com/Kashyap-001/ubuntu-frosted-glass/issues) and include:

- What you did, what you expected, and what happened (a screenshot helps).
- Your system:
  ```bash
  . /etc/os-release; echo "$PRETTY_NAME"; gnome-shell --version; echo "$XDG_SESSION_TYPE"
  gnome-extensions list --enabled
  ```
- The installer's output, if the problem started during install. Run it again with `./install.sh --dry-run`
  to see what it would do without changing anything.

Remove anything personal (user name, file names, network names) from pastes and screenshots.

## Suggest a change

1. Fork the repo and create a branch: `git checkout -b my-change`.
2. Make the change and check it (below).
3. Open a pull request that says what it changes and why, with a screenshot for anything visual.

Small, focused pull requests are easiest to review.

## Check your change

```bash
bash -n install.sh uninstall.sh scripts/icon-theme-follow.sh          # syntax
shellcheck -S warning install.sh uninstall.sh scripts/icon-theme-follow.sh
./install.sh --dry-run --no-apt                                        # what the installer would do
cd icon-theme-follow && cargo test && cargo build --release            # the Rust watcher
```

The same checks run automatically on every push and pull request (`.github/workflows/check.yml`).
For changes to the look, test on a spare user account if you can, not your everyday one.

## House rules

- **Keep it light.** Nothing that polls or keeps the GPU busy. Anything that runs all the time is written in Rust
  (like `icon-theme-follow/`); scripts that only run commands once can stay in bash.
- **Install from the official source** (Ubuntu archive, extensions.gnome.org, the project's own repository), and
  pin any new apt key by its fingerprint, as `install.sh` does for Albert.
- **Every setting must be undoable.** If you change a new dconf path, add it to `DCONF_PATHS` in `install.sh` so it
  gets backed up and `./uninstall.sh` can restore it.
- **No pictures you don't have the rights to.** No wallpapers or artwork without a free licence, and no personal
  data in configs or screenshots.
- **License:** contributions are GPL-3.0-or-later, like the rest of the repo. New source files start with
  `SPDX-License-Identifier: GPL-3.0-or-later`.

## Releasing the watcher (maintainer)

1. Bump `version` in `icon-theme-follow/Cargo.toml`, then `cargo build --release`.
2. Create a release with the binary named `icon-theme-follow-x86_64-linux` and its `SHA256SUMS`.
3. Update `REL` and `SHA` in `install.sh` to the new release and its SHA-256.
