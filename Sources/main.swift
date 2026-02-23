import AppKit

// --- LinkCatcherAgent Bootstrap ---
// Agent app: no Dock icon, no window. Only a status-bar item.
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let delegate = AppDelegate()
app.delegate = delegate

app.run()
