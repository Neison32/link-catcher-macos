import AppKit
import UserNotifications

/// Main app delegate. Handles URL open events, clipboard, and notifications.
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {

    private var statusBarController: StatusBarController?
    private var notificationsGranted = false

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Register default preferences (booleans only)
        UserDefaults.standard.register(defaults: [
            "autoCopyOnOpen": true,
            "onlyInterceptOAuth": false,
            "showDialog": true,   // Dialog ON by default — works without notification permission
        ])

        // Request notification permission (best-effort, not required)
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, error in
            self?.notificationsGranted = granted
            if !granted {
                NSLog("LinkCatcherAgent: notifications not granted — using dialog mode.")
            }
        }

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
        let showDialog = UserDefaults.standard.bool(forKey: "showDialog")
        let filterOn = UserDefaults.standard.bool(forKey: "onlyInterceptOAuth")

        for url in urls {
            let urlString = url.absoluteString

            // If OAuth-only filtering is ON and URL doesn't match, skip silently
            if filterOn && !OAuthFilter.matches(url: url) {
                NSLog("LinkCatcherAgent: skipped non-OAuth URL: \(urlString.prefix(100))")
                continue
            }

            // Always intercept: copy + notify
            if autoCopy {
                copyToClipboard(urlString)
            }

            // Always show the dialog — it's the most reliable feedback
            if showDialog {
                showAlertDialog(urlString: urlString, wasCopied: autoCopy)
            } else if notificationsGranted {
                postNotification(urlString: urlString)
            } else {
                // Notifications not available and dialog off → force dialog anyway
                showAlertDialog(urlString: urlString, wasCopied: autoCopy)
            }

            NSLog("LinkCatcherAgent: intercepted URL: \(urlString.prefix(200))")
        }
    }

    // MARK: - Clipboard

    private func copyToClipboard(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }

    // MARK: - User Notification (best-effort)

    private func postNotification(urlString: String) {
        let content = UNMutableNotificationContent()
        content.title = "Link Intercepted"
        content.body = String(urlString.prefix(200))
        content.sound = .default
        content.subtitle = "URL copied to clipboard"

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                NSLog("LinkCatcherAgent: notification error: \(error)")
            }
        }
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
                if let error = error {
                    NSLog("LinkCatcherAgent: Safari open error: \(error)")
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

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
