# Link Catcher – Makefile
# Builds a macOS .app bundle from Swift sources.

APP_NAME     = LinkCatcher
BUNDLE       = build/$(APP_NAME).app
CONTENTS     = $(BUNDLE)/Contents
MACOS_DIR    = $(CONTENTS)/MacOS
RESOURCES    = $(CONTENTS)/Resources
EXECUTABLE   = $(MACOS_DIR)/$(APP_NAME)
ICON_ICNS    = Resources/AppIcon.icns
ICONSET_DIR  = build/AppIcon.iconset
ICON_STYLE_SWIFT = Scripts/style_icon.swift
ICON_STYLER   = build/style_icon
ICON_STYLED_PNG = build/AppIcon.styled.png
ICON         ?=
ICON_CANVAS  ?= 1024
ICON_PLATE   ?= 824
ICON_CORNER  ?= 0.225

SOURCES      = $(wildcard Sources/*.swift)
SWIFTC       = xcrun swiftc
# VFS overlay fixes SwiftBridging module redefinition in Xcode CLT.
# If you have full Xcode installed, you can remove -vfsoverlay.
SWIFT_FLAGS  = -swift-version 5 -vfsoverlay vfs-overlay.yaml
FRAMEWORKS   = -framework AppKit

.PHONY: all build clean install uninstall icon

all: build

build: $(EXECUTABLE)
	@echo "✅ Built $(BUNDLE)"

$(EXECUTABLE): $(SOURCES) Resources/Info.plist vfs-overlay.yaml
	@mkdir -p $(MACOS_DIR)
	@mkdir -p $(RESOURCES)
	$(SWIFTC) $(SWIFT_FLAGS) $(FRAMEWORKS) $(SOURCES) -o $(EXECUTABLE)
	@cp Resources/Info.plist $(CONTENTS)/Info.plist
	@if [ -f "$(ICON_ICNS)" ]; then cp "$(ICON_ICNS)" "$(RESOURCES)/AppIcon.icns"; fi
	@echo "📦 Bundle created at $(BUNDLE)"

icon:
	@if [ -z "$(ICON)" ]; then \
		echo "❌ Provide a JPEG/PNG path: make icon ICON=/absolute/path/to/icon.jpeg"; \
		exit 1; \
	fi
	@if [ ! -f "$(ICON)" ]; then \
		echo "❌ Icon file not found: $(ICON)"; \
		exit 1; \
	fi
	@$(SWIFTC) $(SWIFT_FLAGS) $(FRAMEWORKS) "$(ICON_STYLE_SWIFT)" -o "$(ICON_STYLER)"
	@"$(ICON_STYLER)" "$(ICON)" "$(ICON_STYLED_PNG)" "$(ICON_CANVAS)" "$(ICON_PLATE)" "$(ICON_CORNER)"
	@rm -rf "$(ICONSET_DIR)"
	@mkdir -p "$(ICONSET_DIR)"
	@sips -z 16 16 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_16x16.png" >/dev/null
	@sips -z 32 32 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_16x16@2x.png" >/dev/null
	@sips -z 32 32 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_32x32.png" >/dev/null
	@sips -z 64 64 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_32x32@2x.png" >/dev/null
	@sips -z 128 128 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_128x128.png" >/dev/null
	@sips -z 256 256 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_128x128@2x.png" >/dev/null
	@sips -z 256 256 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_256x256.png" >/dev/null
	@sips -z 512 512 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_256x256@2x.png" >/dev/null
	@sips -z 512 512 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_512x512.png" >/dev/null
	@sips -z 1024 1024 "$(ICON_STYLED_PNG)" --out "$(ICONSET_DIR)/icon_512x512@2x.png" >/dev/null
	@iconutil -c icns "$(ICONSET_DIR)" -o "$(ICON_ICNS)"
	@rm -rf "$(ICONSET_DIR)"
	@rm -f "$(ICON_STYLED_PNG)"
	@echo "✅ Generated $(ICON_ICNS)"

install: build
	@if [ -f "$(ICON_ICNS)" ]; then cp "$(ICON_ICNS)" "$(RESOURCES)/AppIcon.icns"; fi
	@echo "📲 Installing to /Applications/$(APP_NAME).app ..."
	@rm -rf "/Applications/$(APP_NAME).app"
	@cp -R $(BUNDLE) "/Applications/$(APP_NAME).app"
	@# Reset Launch Services so macOS picks up the new app
	@/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
		-f "/Applications/$(APP_NAME).app" 2>/dev/null || true
	@echo "✅ Installed. Now set it as default browser:"
	@echo "   System Settings → Desktop & Dock → Default web browser → Link Catcher"

uninstall:
	@echo "🗑  Removing /Applications/$(APP_NAME).app ..."
	@rm -rf "/Applications/$(APP_NAME).app"
	@echo "✅ Removed. Remember to set your default browser back to Safari or Chrome."

clean:
	@rm -rf build
	@echo "🧹 Cleaned."
