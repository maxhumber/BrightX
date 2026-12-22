.PHONY: format check build run package release

SWIFT_SOURCES := App Control Shared
APP := /Applications/BrightX.app
ARCHIVE := build/BrightX.xcarchive
EXPORT_DIR := build/distribution
EXPORTED_APP := $(EXPORT_DIR)/BrightX.app
DMG := build/BrightX.dmg
NOTARY_PROFILE ?= BrightX

format:
	xcrun swift-format format --in-place --recursive $(SWIFT_SOURCES)

check:
	xcrun swift-format lint --strict --recursive $(SWIFT_SOURCES)

build:
	xcodebuild -project BrightX.xcodeproj -scheme BrightX -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath build -allowProvisioningUpdates build

run: build
	open "$(APP)"

package:
	xcodebuild -project BrightX.xcodeproj -scheme BrightX -configuration Release \
		-destination 'platform=macOS,arch=arm64' -derivedDataPath build \
		-archivePath "$(ARCHIVE)" -allowProvisioningUpdates ENABLE_HARDENED_RUNTIME=YES archive
	xcodebuild -exportArchive -archivePath "$(ARCHIVE)" -exportPath "$(EXPORT_DIR)" \
		-exportOptionsPlist ExportOptions.plist -allowProvisioningUpdates
	/usr/bin/codesign --verify --deep --strict "$(EXPORTED_APP)"
	set -e; \
		stage=$$(/usr/bin/mktemp -d "build/dmg.XXXXXXXX"); \
		trap '/bin/rm -rf "$$stage" "$(EXPORT_DIR)" build/Build' EXIT; \
		/bin/mkdir "$$stage/volume"; \
		/usr/bin/ditto "$(EXPORTED_APP)" "$$stage/volume/BrightX.app"; \
		/bin/ln -s /Applications "$$stage/volume/Applications"; \
		/usr/bin/hdiutil create -srcfolder "$$stage/volume" -volname BrightX -format UDZO "$$stage/BrightX.dmg"; \
		/usr/bin/codesign --sign "Developer ID Application" --timestamp --identifier ltd.bracket.BrightX.dmg "$$stage/BrightX.dmg"; \
		xcrun notarytool submit "$$stage/BrightX.dmg" --keychain-profile "$(NOTARY_PROFILE)" --wait; \
		xcrun stapler staple "$$stage/BrightX.dmg"; \
		xcrun stapler validate "$$stage/BrightX.dmg"; \
		/bin/mv -f "$$stage/BrightX.dmg" "$(DMG)"

release:
	@/usr/bin/awk -v tag="$(TAG)" 'BEGIN { exit !(tag ~ /^[0-9]+\.[0-9]+(\.[0-9]+)?$$/) }' \
		|| { echo 'Usage: make release TAG=1.0 (or TAG=1.1.2)' >&2; exit 1; }
	git diff --exit-code "refs/tags/$(TAG)" --
	git ls-remote --exit-code origin "refs/tags/$(TAG)"
	$(MAKE) package
	gh release create "$(TAG)" "$(DMG)" --title "$(TAG)" --verify-tag --draft --generate-notes
