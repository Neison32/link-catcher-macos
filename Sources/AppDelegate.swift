import AppKit

/// Main app delegate. Handles URL open events, clipboard, and dialogs.
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// Guard against extremely long URLs that could freeze the UI.
    private static let maxURLDisplayLength = 10_000

    private var statusBarController: StatusBarController?

    /// Tracks whether a URL was received during launch.
    /// If false after the run loop settles, we show the welcome dialog.
    private var receivedURLOnLaunch = false

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Register default preferences (booleans only)
        UserDefaults.standard.register(defaults: [
            "autoCopyOnOpen": true,
        ])

        // Set up the menu bar status item
        statusBarController = StatusBarController()

        NSLog("Link Catcher: launched and ready.")

        // After the run loop settles, check if we were launched directly
        // (not via a URL). application(_:open:) fires between
        // willFinishLaunching and didFinishLaunching when a URL is involved,
        // so by the next cycle receivedURLOnLaunch is accurate.
        DispatchQueue.main.async { [weak self] in
            guard let self = self, !self.receivedURLOnLaunch else { return }
            self.showWelcomeDialog()
        }
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Ensure we are registered as an event handler before URLs arrive
    }

    /// Called when the user re-opens an already-running app (Dock click,
    /// Spotlight, `open` command, etc.). Show the welcome dialog so the
    /// app feels responsive instead of "doing nothing".
    func applicationShouldHandleReopen(_ sender: NSApplication,
                                       hasVisibleWindows flag: Bool) -> Bool {
        showWelcomeDialog()
        return false
    }

    // MARK: - URL Handling

    /// Called by macOS when the app is asked to open one or more URLs.
    func application(_ application: NSApplication, open urls: [URL]) {
        receivedURLOnLaunch = true
        handleURLs(urls)
    }

    // MARK: - Core Logic

    private func handleURLs(_ urls: [URL]) {
        let autoCopy = UserDefaults.standard.bool(forKey: "autoCopyOnOpen")

        for url in urls {
            // This app is intended to handle web links only.
            guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
                NSLog("Link Catcher: ignored non-http(s) URL scheme.")
                continue
            }

            var urlString = url.absoluteString

            // Truncate extremely long URLs to prevent UI issues
            if urlString.count > Self.maxURLDisplayLength {
                urlString = String(urlString.prefix(Self.maxURLDisplayLength)) + "… [truncated]"
            }

            // Always intercept: copy + dialog
            if autoCopy {
                copyToClipboard(urlString)
            }

            // Dialog is always used as the only user-facing output.
            showAlertDialog(urlString: urlString, wasCopied: autoCopy)

            NSLog("Link Catcher: intercepted a URL.")
        }
    }

    // MARK: - Clipboard

    private func copyToClipboard(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }

    // MARK: - Alert Dialog (primary feedback)

    private func showAlertDialog(urlString: String, wasCopied: Bool) {
        // Temporarily show in Dock so the dialog is visible and focused
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = "🔗 Link Intercepted"
        alert.informativeText = wasCopied
            ? "The URL has been copied to your clipboard."
            : "The URL is shown below. You can select and copy it."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Open in Safari")

        // Selectable text field with the full URL
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 450, height: 100))
        let textView = NSTextView(frame: scrollView.bounds)
        textView.string = urlString
        textView.isEditable = false
        textView.isSelectable = true
        textView.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.autoresizingMask = [.width, .height]
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        alert.accessoryView = scrollView

        let response = alert.runModal()

        if response == .alertSecondButtonReturn {
            if let url = URL(string: urlString) {
                forwardToSafari(url: url)
            }
        }

        // Switch back to agent mode (hide from Dock)
        NSApp.setActivationPolicy(.accessory)
    }

    // MARK: - Welcome / How-It-Works Dialog

    /// Shows an informational dialog explaining how Link Catcher works.
    /// Called on direct launch (no URL) and from the status-bar menu.
    func showWelcomeDialog() {
        // Temporarily show in Dock so the dialog is visible and focused
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = "🔗 Link Catcher is Running"
        alert.informativeText = """
            Link Catcher is a background app that intercepts every HTTP/HTTPS \
            link opened on your Mac.

            When a link is intercepted:
            • The URL is copied to your clipboard (if enabled)
            • A dialog shows the full URL so you can review it
            • You can choose to open it in Safari

            To activate, set Link Catcher as your default web browser in \
            System Settings → Desktop & Dock → Default web browser.

            Look for the 🔗 icon in your menu bar for options.
            """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Open System Settings")

        let response = alert.runModal()

        if response == .alertSecondButtonReturn {
            // Deep-link into Desktop & Dock settings where default browser is set
            if let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension") {
                NSWorkspace.shared.open(settingsURL)
            }
        }

        // Switch back to agent mode (hide from Dock)
        NSApp.setActivationPolicy(.accessory)
    }

    // MARK: - Forward to Safari

    private func forwardToSafari(url: URL) {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true

        if let safariURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") {
            NSWorkspace.shared.open(
                [url],
                withApplicationAt: safariURL,
                configuration: config
            ) { _, error in
                if error != nil {
                    NSLog("Link Catcher: failed to open URL in Safari.")
                }
            }
        } else {
            // Try Chrome as fallback
            if let chromeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") {
                NSWorkspace.shared.open(
                    [url],
                    withApplicationAt: chromeURL,
                    configuration: config
                ) { _, _ in }
            }
        }
    }
}
