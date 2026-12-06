#!/usr/bin/env bash
# Builds build/Sleepless.app from the SwiftPM executable and signs it ad hoc.
#   ./scripts/build-app.sh              for this Mac's chip
#   UNIVERSAL=1 ./scripts/build-app.sh  for Apple Silicon and Intel
set -euo pipefail

cd "$(dirname "$0")/.."

# UNIVERSAL=1 builds one app that runs on both Apple Silicon and Intel Macs: each architecture
# is compiled separately, then merged with lipo.
if [ "${UNIVERSAL:-0}" = "1" ]; then
    slices=()
    for arch in arm64 x86_64; do
        swift build -c release --product Sleepless --arch "$arch"
        slices+=("$(swift build -c release --arch "$arch" --show-bin-path)/Sleepless")
    done
    bin_dir=.build/universal
    mkdir -p "$bin_dir"
    lipo -create "${slices[@]}" -output "$bin_dir/Sleepless"
else
    swift build -c release --product Sleepless
    bin_dir=$(swift build -c release --show-bin-path)
fi

rm -rf build/Sleepless.app
mkdir -p build/Sleepless.app/Contents/MacOS build/Sleepless.app/Contents/Resources

cp "$bin_dir/Sleepless" build/Sleepless.app/Contents/MacOS/Sleepless
cp Resources/Info.plist build/Sleepless.app/Contents/Info.plist
cp Resources/AppIcon.icns build/Sleepless.app/Contents/Resources/AppIcon.icns

plutil -lint -s build/Sleepless.app/Contents/Info.plist
codesign --force --sign - --timestamp=none build/Sleepless.app
codesign --verify --strict build/Sleepless.app

echo "Built build/Sleepless.app"
