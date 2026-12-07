#!/usr/bin/env bash
# Builds build/keepworking.app from the SwiftPM executable and signs it ad hoc.
#   ./scripts/build-app.sh              for this Mac's chip
#   UNIVERSAL=1 ./scripts/build-app.sh  for Apple Silicon and Intel
set -euo pipefail

cd "$(dirname "$0")/.."

# UNIVERSAL=1 builds one app that runs on both Apple Silicon and Intel Macs: each architecture
# is compiled separately, then merged with lipo.
if [ "${UNIVERSAL:-0}" = "1" ]; then
    slices=()
    for arch in arm64 x86_64; do
        swift build -c release --product keepworking --arch "$arch"
        slices+=("$(swift build -c release --arch "$arch" --show-bin-path)/keepworking")
    done
    bin_dir=.build/universal
    mkdir -p "$bin_dir"
    lipo -create "${slices[@]}" -output "$bin_dir/keepworking"
else
    swift build -c release --product keepworking
    bin_dir=$(swift build -c release --show-bin-path)
fi

rm -rf build/keepworking.app
mkdir -p build/keepworking.app/Contents/MacOS build/keepworking.app/Contents/Resources

cp "$bin_dir/keepworking" build/keepworking.app/Contents/MacOS/keepworking
cp Resources/Info.plist build/keepworking.app/Contents/Info.plist
cp Resources/AppIcon.icns build/keepworking.app/Contents/Resources/AppIcon.icns

plutil -lint -s build/keepworking.app/Contents/Info.plist
codesign --force --sign - --timestamp=none build/keepworking.app
codesign --verify --strict build/keepworking.app

echo "Built build/keepworking.app"
