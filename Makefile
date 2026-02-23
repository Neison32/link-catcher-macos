# LinkCatcherAgent – Makefile
# Builds a macOS .app bundle from Swift sources.

APP_NAME     = LinkCatcherAgent
BUNDLE       = build/$(APP_NAME).app
CONTENTS     = $(BUNDLE)/Contents
MACOS_DIR    = $(CONTENTS)/MacOS
RESOURCES    = $(CONTENTS)/Resources
EXECUTABLE   = $(MACOS_DIR)/$(APP_NAME)

SOURCES      = $(wildcard Sources/*.swift)
SWIFTC       = xcrun swiftc
# VFS overlay fixes SwiftBridging module redefinition in Xcode CLT.
# If you have full Xcode installed, you can remove -vfsoverlay.
SWIFT_FLAGS  = -swift-version 5 -vfsoverlay vfs-overlay.yaml
FRAMEWORKS   = -framework AppKit -framework UserNotifications

.PHONY: all build clean install uninstall

all: build

build: $(EXECUTABLE)
	@echo "✅ Built $(BUNDLE)"

$(EXECUTABLE): $(SOURCES) Resources/Info.plist vfs-overlay.yaml
	@mkdir -p $(MACOS_DIR)
	@mkdir -p $(RESOURCES)
	$(SWIFTC) $(SWIFT_FLAGS) $(FRAMEWORKS) $(SOURCES) -o $(EXECUTABLE)
	@cp Resources/Info.plist $(CONTENTS)/Info.plist
	@echo "📦 Bundle created at $(BUNDLE)"

install: build
	@echo "📲 Installing to /Applications/$(APP_NAME).app ..."
	@rm -rf "/Applications/$(APP_NAME).app"
	@cp -R $(BUNDLE) "/Applications/$(APP_NAME).app"
	@# Reset Launch Services so macOS picks up the new app
	@/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
		-f "/Applications/$(APP_NAME).app" 2>/dev/null || true
	@echo "✅ Installed. Now set it as default browser:"
	@echo "   System Settings → Desktop & Dock → Default web browser → $(APP_NAME)"

uninstall:
	@echo "🗑  Removing /Applications/$(APP_NAME).app ..."
	@rm -rf "/Applications/$(APP_NAME).app"
	@echo "✅ Removed. Remember to set your default browser back to Safari or Chrome."

clean:
	@rm -rf build
	@echo "🧹 Cleaned."
