# LinkCatcherAgent

A minimal macOS agent app that intercepts HTTP/HTTPS URLs — specifically OAuth authorization flows — copies them to clipboard, and shows a dialog. Non-matching URLs are forwarded to Safari (or Chrome as fallback). No network requests, no data stored on disk.

## Overview

| Feature           | Detail                                                          |
| ----------------- | --------------------------------------------------------------- |
| **App type**      | Background agent (no Dock icon) via `LSUIElement`               |
| **URL handling**  | Registers as default web browser for http/https                 |
| **OAuth filter**  | Whitelist-based: known hosts + path/query heuristics            |
| **User feedback** | Alert dialog with selectable URL text (+ optional notification) |
| **Preferences**   | Boolean toggles via status-bar menu                             |
| **Network**       | Zero network requests                                           |
| **Disk storage**  | None (only `UserDefaults` booleans)                             |

## Prerequisites

- macOS 12+ (Monterey or later)
- Xcode Command Line Tools: `xcode-select --install`

## Build

```bash
git clone https://github.com/Neison32/link-catcher-macos.git
cd link-catcher-macos
make build
```

The built app bundle appears at `build/LinkCatcherAgent.app`.

> **Note:** The build uses a `vfs-overlay.yaml` to work around a [known CLT bug](https://github.com/apple/swift/issues/64023) where `SwiftBridging` module is defined twice. If you have full Xcode installed, you can remove `-vfsoverlay vfs-overlay.yaml` from the Makefile.

## Install

```bash
make install
```

This copies the app to `/Applications/`, registers it with Launch Services, and prints a reminder to set it as the default browser.

## Set as Default Browser

1. Open **System Settings**
2. Go to **Desktop & Dock**
3. Find **Default web browser**
4. Select **LinkCatcherAgent**

> You may need to restart System Settings or log out/in for LinkCatcherAgent to appear in the list.

## Usage

Once set as default browser, **every** URL opened on your Mac flows through LinkCatcherAgent:

- **All URLs** are intercepted by default — a dialog is shown with the URL and it is auto-copied to clipboard.
- Toggle **"Only Intercept OAuth-like URLs"** in the menu bar to filter: OAuth URLs are intercepted, everything else is forwarded to Safari.

### Alert Dialog

When a URL is intercepted, a modal dialog appears with:

- A **title**: "🔗 Link Intercepted"
- A **scrollable, selectable text field** showing the full URL (monospaced font)
- Two buttons:
  - **OK** — dismisses the dialog
  - **Open in Safari** — opens the URL in Safari (or Chrome as fallback)

The app temporarily shows in the Dock while the dialog is open, then hides again.

### Test It

```bash
# Should intercept → clipboard + dialog
open "https://accounts.google.com/o/oauth2/auth?client_id=test&redirect_uri=http://localhost"

# With OAuth-only filter OFF (default): also intercepted
# With OAuth-only filter ON: forwarded to Safari
open "https://example.com"
```

### Status Bar Menu

A 🔗 icon (or SF Symbol `link.badge.plus`) in the menu bar provides toggles:

| Menu Item                           | Default | Effect                                        |
| ----------------------------------- | ------- | --------------------------------------------- |
| Only Intercept OAuth-like URLs      | ❌ OFF  | When ON, non-OAuth URLs forwarded to Safari   |
| Show Dialog Instead of Notification | ✅ ON   | Show alert dialog with selectable URL text    |
| Auto-Copy URL to Clipboard          | ✅ ON   | Copy intercepted URLs to clipboard on arrival |
| Quit LinkCatcherAgent               | —       | Terminates the agent                          |

> **Tip:** Dialog mode is the default and recommended — it works without notification permissions and provides a selectable text field. If you turn dialog mode off, the app falls back to macOS notifications (requires permission) or forces a dialog if notifications aren't granted.

## OAuth Filter

The built-in OAuth filter recognizes authorization URLs via a three-tier check:

### 1. Known OAuth Hosts

Direct match against a whitelist of common OAuth providers:

| Provider  | Host(s)                                             |
| --------- | --------------------------------------------------- |
| Google    | `accounts.google.com`, `oauth2.googleapis.com`      |
| Microsoft | `login.microsoftonline.com`, `login.live.com`       |
| GitHub    | `github.com` (with `/login/oauth` or `/oauth` path) |
| Apple     | `appleid.apple.com`                                 |
| Spotify   | `accounts.spotify.com`                              |
| Discord   | `discord.com`                                       |
| Slack     | `slack.com`                                         |
| Twitch    | `id.twitch.tv`                                      |
| Facebook  | `www.facebook.com`                                  |
| Dropbox   | `www.dropbox.com`                                   |
| Twitter/X | `api.twitter.com`, `twitter.com`, `x.com`           |

### 2. Path + Query Heuristics

If the host isn't whitelisted, the URL is matched if:

- The path contains an OAuth segment (`/oauth2/`, `/authorize`, `/auth`, `/login/oauth`, `/connect/authorize`) **AND**
- The query string contains both `client_id=` and `redirect_uri=`

### 3. Query-Only Fallback

For providers with non-standard paths, a URL matches if the query contains:

- `client_id=` **AND** `redirect_uri=` **AND** (`response_type=` **OR** `scope=`)

## Revert to Safari/Chrome

1. Open **System Settings**
2. Go to **Desktop & Dock**
3. Change **Default web browser** back to **Safari** or **Google Chrome**

To fully remove:

```bash
make uninstall
```

## File Structure

```
Sources/
├── main.swift                 # App bootstrap (NSApplication, accessory mode)
├── AppDelegate.swift          # URL handling, clipboard, notifications, dialogs
├── OAuthFilter.swift          # Whitelist-based OAuth URL matcher (3-tier)
└── StatusBarController.swift  # Menu bar status item + preference toggles
Resources/
└── Info.plist                 # Bundle config, URL schemes, LSUIElement
Makefile                       # build, install, uninstall, clean targets
vfs-overlay.yaml               # CLT module-map fix (can remove with full Xcode)
```

## Entitlements

**None required.** The app uses only public macOS APIs:

- `NSPasteboard` — clipboard
- `UNUserNotificationCenter` — notifications (best-effort, not required)
- `NSWorkspace` — open URLs in Safari/Chrome
- `NSStatusItem` — menu bar icon
- `NSAlert` — modal dialog with selectable URL text

## How It Works

```
macOS opens http/https URL
        │
        ▼
LinkCatcherAgent receives URL(s)
  via application(_:open:)
        │
        ▼
  ┌─ OAuth filter ON? ─┐
  │ Yes                 │ No
  ▼                     ▼
OAuth match?        Intercept all
  │ No    │ Yes         │
  ▼       └─────────────┤
Skip URL                ▼
(no action)     Auto-copy to clipboard
                (if enabled)
                        │
                        ▼
                ┌─ Dialog mode? ─┐
                │ Yes            │ No
                ▼                ▼
          Show alert      Notifications
          dialog with     granted?
          selectable URL  │ Yes  │ No
                          ▼      ▼
                        Post   Force
                        notif  dialog
```

## License

MIT
