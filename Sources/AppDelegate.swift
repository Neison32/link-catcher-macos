import AppKit

/// Main app delegate. Handles URL open events, clipboard, and dialogs.
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// Guard against extremely long URLs that could freeze the UI.
    private static let maxURLDisplayLength = 10_000

    private var statusBarController: StatusBarController?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Register default preferences (booleans only)
        UserDefaults.standard.register(defaults: [
            "autoCopyOnOpen": true,
        ])

        // Set up the menu bar status item
        statusBarController = StatusBarController()

        NSLog("LinkCatcherAgent: launched and ready.")
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Ensure we are registered as an event handler before URLs arrive
    }

    // MARK: - URL Handling

    /// Called by macOS when the app is asked to open one or more URLs.
    func application(_ application: NSApplication, open urls: [URL]) {
        handleURLs(urls)
    }

    // MARK: - Core Logic

    private func handleURLs(_ urls: [URL]) {
        let autoCopy = UserDefaults.standard.bool(forKey: "autoCopyOnOpen")

        for url in urls {
            // This app is intended to handle web links only.
            guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
                NSLog("LinkCatcherAgent: ignored non-http(s) URL scheme.")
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

            NSLog("LinkCatcherAgent: intercepted a URL.")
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
                    NSLog("LinkCatcherAgent: failed to open URL in Safari.")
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
