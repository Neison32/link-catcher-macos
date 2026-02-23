import AppKit

/// Manages the menu-bar status item with preference toggles.
final class StatusBarController {

    private var statusItem: NSStatusItem!

    // Menu items that reflect preference state
    private var oauthOnlyItem: NSMenuItem!
    private var showDialogItem: NSMenuItem!
    private var autoCopyItem: NSMenuItem!

    init() {
        setupStatusItem()
    }

    // MARK: - Setup

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "link.badge.plus", accessibilityDescription: "LinkCatcher")
            // Fallback for older macOS without SF Symbols
            if button.image == nil {
                button.title = "🔗"
            }
        }

        let menu = NSMenu()

        // --- Preference toggles ---

        oauthOnlyItem = NSMenuItem(
            title: "Only Intercept OAuth-like URLs",
            action: #selector(toggleOAuthOnly),
            keyEquivalent: ""
        )
        oauthOnlyItem.target = self
        oauthOnlyItem.state = UserDefaults.standard.bool(forKey: "onlyInterceptOAuth") ? .on : .off
        menu.addItem(oauthOnlyItem)

        showDialogItem = NSMenuItem(
            title: "Show Dialog Instead of Notification",
            action: #selector(toggleShowDialog),
            keyEquivalent: ""
        )
        showDialogItem.target = self
        showDialogItem.state = UserDefaults.standard.bool(forKey: "showDialog") ? .on : .off
        menu.addItem(showDialogItem)

        autoCopyItem = NSMenuItem(
            title: "Auto-Copy URL to Clipboard",
            action: #selector(toggleAutoCopy),
            keyEquivalent: ""
        )
        autoCopyItem.target = self
        autoCopyItem.state = UserDefaults.standard.bool(forKey: "autoCopyOnOpen") ? .on : .off
        menu.addItem(autoCopyItem)

        menu.addItem(NSMenuItem.separator())

        // --- Actions ---

        let quitItem = NSMenuItem(
            title: "Quit LinkCatcherAgent",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - Toggle Actions

    @objc private func toggleOAuthOnly() {
        let current = UserDefaults.standard.bool(forKey: "onlyInterceptOAuth")
        UserDefaults.standard.set(!current, forKey: "onlyInterceptOAuth")
        oauthOnlyItem.state = !current ? .on : .off
    }

    @objc private func toggleShowDialog() {
        let current = UserDefaults.standard.bool(forKey: "showDialog")
        UserDefaults.standard.set(!current, forKey: "showDialog")
        showDialogItem.state = !current ? .on : .off
    }

    @objc private func toggleAutoCopy() {
        let current = UserDefaults.standard.bool(forKey: "autoCopyOnOpen")
        UserDefaults.standard.set(!current, forKey: "autoCopyOnOpen")
        autoCopyItem.state = !current ? .on : .off
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
