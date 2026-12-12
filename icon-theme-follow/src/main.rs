// SPDX-License-Identifier: GPL-3.0-or-later
//! icon-theme-follow: keeps your icon theme when GNOME switches between light and dark.
//!
//! Ubuntu's Dark Style button and Settings > Appearance reset the icon theme to Yaru-*.
//! This waits for GNOME to report a change (no polling) and puts back DARK in dark mode
//! or LIGHT in light mode.
//!
//! Usage: icon-theme-follow [DARK_THEME] [LIGHT_THEME]   (default: Colloid-Dark Colloid-Light)

use gio::prelude::*;
use std::time::Duration;

/// How long to wait after a change before putting the icon theme back.
const SETTLE: Duration = Duration::from_secs(2);

/// The icon theme that belongs to a colour scheme.
fn wanted<'a>(color_scheme: &str, dark: &'a str, light: &'a str) -> &'a str {
    if color_scheme == "prefer-dark" { dark } else { light }
}

fn fix(s: &gio::Settings, dark: &str, light: &str) {
    let want = wanted(&s.string("color-scheme"), dark, light);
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
}
