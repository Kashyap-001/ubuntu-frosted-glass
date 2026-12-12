// SPDX-License-Identifier: GPL-3.0-or-later
//! icon-theme-follow: keeps your icon theme when GNOME switches between light and dark.
//!
//! Ubuntu's Dark Style button and Settings > Appearance reset the icon theme to Yaru-*.
//! This waits for GNOME to report a change (no polling) and puts back DARK in dark mode
//! or LIGHT in light mode. It also sets Blur my Shell's window glass for the mode: light
//! windows need more see-through glass, or the frost hardly shows.
//!
//! Usage: icon-theme-follow [DARK_THEME] [LIGHT_THEME]   (default: Colloid-Dark Colloid-Light)

use gio::prelude::*;
use std::process::Command;
use std::time::Duration;

/// Blur my Shell window glass (dconf key, dark-mode value, light-mode value).
const GLASS: [(&str, &str, &str); 2] = [
    ("/org/gnome/shell/extensions/blur-my-shell/applications/opacity", "225", "170"),
    ("/org/gnome/shell/extensions/blur-my-shell/applications/pipeline", "'pipeline_frosted'", "'pipeline_frosted_light'"),
];

/// How long to wait after a change before putting the icon theme back.
const SETTLE: Duration = Duration::from_secs(2);

/// The icon theme that belongs to a colour scheme.
fn wanted<'a>(color_scheme: &str, dark: &'a str, light: &'a str) -> &'a str {
    if color_scheme == "prefer-dark" { dark } else { light }
}

/// Sets the window glass for the mode. dconf, not GSettings: Blur my Shell's schema is not installed
/// system-wide, and without the extension there is nothing to set.
fn set_glass(color_scheme: &str) {
    let installed = |p: &str| std::path::Path::new(p).join("blur-my-shell@aunetx").is_dir();
    let home = std::env::var("HOME").unwrap_or_default();
    if !installed(&format!("{home}/.local/share/gnome-shell/extensions"))
        && !installed("/usr/share/gnome-shell/extensions")
    {
        return;
    }
    for (key, dark, light) in GLASS {
        let want = wanted(color_scheme, dark, light);
        let now = Command::new("dconf").args(["read", key]).output();
        if now.map(|o| String::from_utf8_lossy(&o.stdout).trim() == want).unwrap_or(false) {
            continue;
        }
        if let Err(e) = Command::new("dconf").args(["write", key, want]).status() {
            eprintln!("icon-theme-follow: cannot set {key}: {e}");
        }
    }
}

fn fix(s: &gio::Settings, dark: &str, light: &str) {
    let scheme = s.string("color-scheme");
    set_glass(&scheme);
    let want = wanted(&scheme, dark, light);
    // Writing the same value again would fire another change event: only write when different.
    if s.string("icon-theme") != want {
        if let Err(e) = s.set_string("icon-theme", want) {
            eprintln!("icon-theme-follow: cannot set icon-theme to {want}: {e}");
        }
    }
}

fn main() {
    if std::env::args().nth(1).as_deref() == Some("--version") {
        // Lets the installer check that a downloaded binary runs on this system.
        println!("icon-theme-follow {}", env!("CARGO_PKG_VERSION"));
        return;
    }
    let mut args = std::env::args().skip(1);
    // Leaked once at start-up: the strings live for the whole (endless) run.
    let dark: &'static str = args.next().unwrap_or_else(|| "Colloid-Dark".into()).leak();
    let light: &'static str = args.next().unwrap_or_else(|| "Colloid-Light".into()).leak();

    let s = gio::Settings::new("org.gnome.desktop.interface");
    for key in ["color-scheme", "icon-theme"] {
        s.connect_changed(Some(key), move |s, _| {
            // Answer only after GNOME has applied the change: a second theme change within a fraction
            // of a second can leave GNOME Shell drawing the first theme (Yaru icons) for good.
            let s = s.clone();
            gio::glib::timeout_add_local_once(SETTLE, move || fix(&s, dark, light));
        });
    }
    // Read the keys after connecting: GSettings only reports changes of keys read while a handler is attached.
    fix(&s, dark, light);
    gio::glib::MainLoop::new(None, false).run();
}

#[cfg(test)]
mod tests {
    use super::wanted;

    #[test]
    fn picks_theme_by_scheme() {
        assert_eq!(wanted("prefer-dark", "D", "L"), "D");
        assert_eq!(wanted("default", "D", "L"), "L");
        assert_eq!(wanted("prefer-light", "D", "L"), "L");
    }

    #[test]
    fn light_glass_is_more_see_through() {
        let (_, dark, light) = super::GLASS[0];
        assert!(light.parse::<u8>().unwrap() < dark.parse::<u8>().unwrap());
    }
}
