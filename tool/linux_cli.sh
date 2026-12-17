#!/bin/bash
# Builds the zml-lab command for Linux, on Linux, for this machine's
# architecture:
#
#   tool/linux_cli.sh [version]   → build/zml-lab-cli-linux-<x64|arm64>.tar.gz
#
# It's lib/main_cli.dart on a Flutter engine that needs no display
# (linux/cli/main.cc), with everything it uses in its folder: running it takes
# glibc 2.34 and nothing else. Building it takes Flutter, clang, the headers of
# GTK and Xi (for a library of the app's, left out below) and the prebuilt
# libraries in native/linux-<arch>/ (see native/README.md).
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-}
case $(uname -m) in
  x86_64) arch=x64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) echo "No zml-lab for $(uname -m)" >&2; exit 1 ;;
esac
native=native/linux-$arch
for lib in libflutter_engine.so libzmlbench.so; do
  [ -f "$native/$lib" ] || { echo "$native/$lib is missing: see native/README.md" >&2; exit 1; }
done
flutter=$(dirname "$(dirname "$(readlink -f "$(command -v flutter)")")")

archive=build/zml-lab-cli-linux-$arch.tar.gz
rm -f "$archive"
work=build/linux_cli
out=$work/zml-lab
rm -rf "$work"
mkdir -p "$out/lib" "$out/data" "$work/include"

# The app's code, assets and native libraries, as `flutter build linux` makes
# them, without its GTK runner.
defines=()
if [ -n "$version" ]; then
  defines=("--DartDefines=$(printf 'ZML_LAB_VERSION=%s' "$version" | base64 -w0)")
fi
flutter assemble --no-version-check --output="$work/flutter" \
  -dTargetPlatform="linux-$arch" -dBuildMode=release \
  -dTargetFile=lib/main_cli.dart -dTreeShakeIcons=true \
  "${defines[@]}" "release_bundle_linux-${arch}_assets"

cp "$flutter/engine/src/flutter/shell/platform/embedder/embedder.h" \
  "$work/include/flutter_embedder.h"
# RPATH, not RUNPATH: the engine opens the native libraries, and only the
# former holds for it too.
clang++ -std=c++17 -O2 -Wall -Werror -pthread -static-libstdc++ -static-libgcc \
  -I"$work/include" linux/cli/main.cc -o "$out/zml-lab" \
  -L"$native" -lflutter_engine \
  -Wl,--disable-new-dtags -Wl,-rpath,'$ORIGIN/lib'

cp "$native/libflutter_engine.so" "$work/flutter/lib/libapp.so" "$out/lib/"
cp "$work"/flutter/native_assets/linux/*.so "$out/lib/"
cp "$flutter/bin/cache/artifacts/engine/linux-$arch/icudtl.dat" "$out/data/"
cp -r "$work/flutter/flutter_assets" "$out/data/"
# The app's terminal and window, which the command doesn't have.
rm -f "$out"/lib/lib{ghostty,cnativeapi}*.so "$out"/data/flutter_assets/assets/*.wasm
strip --strip-unneeded "$out/zml-lab" "$out"/lib/lib{flutter_engine,zmlbench}.so

# The engine and the Flutter that compiled the app must be the same version.
(HOME=$PWD/$work/home "$out/zml-lab" help >/dev/null) ||
  { echo "It doesn't run: is native/linux-$arch/libflutter_engine.so from this Flutter?" >&2; exit 1; }

tar -czf "$archive" -C "$work" --owner=0 --group=0 zml-lab
echo "Built $archive ($(du -h "$archive" | cut -f1))"
