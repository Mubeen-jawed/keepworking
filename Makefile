# The Command Line Tools ship the Swift Testing macro plugin outside the default search path.
TESTING_PLUGINS := $(abspath $(dir $(shell xcrun --find swift))../lib/swift/host/plugins/testing)
TEST_FLAGS := $(if $(wildcard $(TESTING_PLUGINS)),-Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS))

.PHONY: build test run install uninstall icon clean xcode-project build-widgets install-widgets

build:
	./scripts/build-app.sh

test:
	swift test $(TEST_FLAGS)

run: build
	-pkill -x keepworking
	open build/keepworking.app

install: build
	-pkill -x keepworking
	rm -rf /Applications/keepworking.app
	ditto build/keepworking.app /Applications/keepworking.app
	open /Applications/keepworking.app

# The build with the desktop widget and Control Center control. Needs full Xcode, XcodeGen
# and a development team; see "Widget and Control Center" in the README.
xcode-project:
	xcodegen generate

build-widgets:
	./scripts/build-xcode.sh

# Also stops the old widget extension, which widget hosts otherwise keep using.
install-widgets: build-widgets
	-pkill -x keepworking
	-pkill -x SleeplessWidgets
	rm -rf /Applications/keepworking.app
	ditto build/Widgets/keepworking.app /Applications/keepworking.app
	open /Applications/keepworking.app

# Removes the app, but only once keepworking has quit and its password-free sudoers rule is
# gone, so nothing is left behind that the app could have revoked. Revoke the rule from the
# app's menu, which checks the file is exactly what it wrote. Sleep is left as it is.
RULE := /private/etc/sudoers.d/sleepless

uninstall:
	@if pgrep -x keepworking > /dev/null; then \
		echo "keepworking is running. Turn off \"Don't Ask for Password\" in its menu if it's on, quit it, then run make uninstall again."; \
		exit 1; \
	fi
	@if [ -e $(RULE) ] || [ -L $(RULE) ]; then \
		echo "$(RULE) still exists. Open keepworking and turn off \"Don't Ask for Password\", or remove the file yourself, then run make uninstall again."; \
		exit 1; \
	fi
	rm -rf /Applications/keepworking.app
	@pmset -g | awk '$$1 == "SleepDisabled" { print "Saved sleep setting: " ($$2 == 1 ? "disabled. Run sudo pmset -a disablesleep 0 to allow sleep." : "sleep allowed.") }'

icon:
	swift scripts/make-icon.swift Resources/AppIcon.icns

clean:
	rm -rf .build build Sleepless.xcodeproj
