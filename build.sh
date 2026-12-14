#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/modules"
export MACOSX_DEPLOYMENT_TARGET=11.0
mkdir -p .build Orbit.app/Contents/MacOS
if [ "${1:-}" = test ]; then
  swiftc -target "$(uname -m)-apple-macosx11.0" -parse-as-library Core/*.swift Tests/*.swift -o .build/check
  .build/check
fi
cp App/Info.plist Orbit.app/Contents/
mkdir -p Orbit.app/Contents/Resources
if [ "${1:-}" = icon ]; then
  mkdir -p .build/icon-output
  xcrun actool Design/Icon/orbit.icon --compile .build/icon-output --platform macosx \
    --minimum-deployment-target 11.0 --app-icon orbit --target-device mac \
    --output-partial-info-plist .build/icon-info.plist
  cp .build/icon-output/orbit.icns App/Orbit.icns
  cp .build/icon-output/Assets.car App/Assets.car
fi
cp App/Orbit.icns Orbit.app/Contents/Resources/orbit.icns
cp App/Assets.car Orbit.app/Contents/Resources/Assets.car
cp Design/Icon/Orbit.png Orbit.app/Contents/Resources/OrbitMark.png
for arch in arm64 x86_64; do
  swiftc -target "$arch-apple-macosx11.0" -O -parse-as-library Core/*.swift App/*.swift -o ".build/Orbit-$arch"
done
lipo -create .build/Orbit-arm64 .build/Orbit-x86_64 -output Orbit.app/Contents/MacOS/Orbit
codesign --force --sign - Orbit.app
codesign --verify --strict --all-architectures Orbit.app
otool -arch all -l Orbit.app/Contents/MacOS/Orbit | grep -E 'architecture|minos'
