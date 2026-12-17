#!/bin/bash
# Builds the app for Linux, on Linux, for this machine's architecture:
#
#   tool/linux_app.sh [version]   → build/zml-lab-linux-<x64|arm64>.tar.gz
#
# The archive is to unpack and run, and what the app updates itself from once
# it's signed (tool/update_signing.dart). It runs on glibc 2.35 and GTK 3.
# Building it takes Flutter, clang, cmake, ninja, the headers of GTK and Xi,
# and native/linux-<arch>/libzmlbench.so (see native/README.md).
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-}
case $(uname -m) in
  x86_64) arch=x64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) echo "No ZML-Lab for $(uname -m)" >&2; exit 1 ;;
esac
bench=native/linux-$arch/libzmlbench.so
[ -f "$bench" ] || { echo "$bench is missing: see native/README.md" >&2; exit 1; }

archive=build/zml-lab-linux-$arch.tar.gz
rm -f "$archive"
flutter build linux --release ${version:+--dart-define=ZML_LAB_VERSION="$version"}

work=build/linux_app
rm -rf "$work"
mkdir -p "$work"
cp -r "build/linux/$arch/release/bundle" "$work/ZML-Lab"
cp macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png "$work/ZML-Lab/icon.png"

tar -czf "$archive" -C "$work" --owner=0 --group=0 ZML-Lab
echo "Built $archive ($(du -h "$archive" | cut -f1))"
