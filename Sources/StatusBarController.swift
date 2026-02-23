import AppKit

/// Manages the menu-bar status item with preference toggles.
final class StatusBarController {

    private var statusItem: NSStatusItem!

    // Menu items that reflect preference state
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

    @objc private func toggleAutoCopy() {
        let current = UserDefaults.standard.bool(forKey: "autoCopyOnOpen")
        UserDefaults.standard.set(!current, forKey: "autoCopyOnOpen")
        autoCopyItem.state = !current ? .on : .off
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
