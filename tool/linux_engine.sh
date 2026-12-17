#!/bin/bash
# Builds Flutter's engine for the zml-lab command on Linux: the embedder
# library, in release mode, for x64 and arm64. Flutter publishes that library
# in debug mode only.
#
#   tool/linux_engine.sh <work folder>
#
# Run it on x64 Linux, with Docker and some 40 GB free, whenever the Flutter
# version changes: the engine and the Flutter that compiles the app must be
# the same one. It leaves native/linux-<arch>/libflutter_engine.so; publish
# and pin them with tool/publish_native.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -n 's/^ *flutter-version: *//p' .github/workflows/release.yml | head -1)
mkdir -p "$1"
work=$(cd "$1" && pwd)
echo "Flutter $version's engine, in $work"

cat >"$work/build.sh" <<'BUILD'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive DEPOT_TOOLS_METRICS=0
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
  ca-certificates curl file git lsb-release pkg-config procps python3 unzip xz-utils >/dev/null
git config --global --add safe.directory '*'
cd /work
[ -d depot_tools ] || git clone -q --depth 1 \
  https://chromium.googlesource.com/chromium/tools/depot_tools.git
export PATH=/work/depot_tools:$PATH
rm -rf flutter
git clone -q --depth 1 -b "$1" https://github.com/flutter/flutter.git
cd flutter
cat >.gclient <<'GCLIENT'
solutions = [{
  "name": ".", "deps_file": "DEPS", "managed": False,
  "url": "https://github.com/flutter/flutter.git",
  "custom_vars": {
    "download_android_deps": False,
    "download_fuchsia_deps": False,
    "setup_githooks": False,
  },
}]
GCLIENT
gclient sync -D --no-history --shallow
cd engine/src
for arch in x64 arm64; do
  target=()
  [ $arch = x64 ] || target=(--linux --linux-cpu $arch --embedder-for-target)
  ./flutter/tools/gn --runtime-mode release --no-rbe --no-goma \
    --prebuilt-dart-sdk --no-enable-unittests --disable-desktop-embeddings \
    --no-build-embedder-examples --target-dir zml_$arch "${target[@]}"
  ninja -C out/zml_$arch flutter/shell/platform/embedder:flutter_engine
  mkdir -p /work/out/linux-$arch
  cp out/zml_$arch/libflutter_engine.so /work/out/linux-$arch/
done
BUILD

docker run --rm -v "$work:/work" public.ecr.aws/ubuntu/ubuntu:22.04 \
  bash /work/build.sh "$version"
for arch in x64 arm64; do
  mkdir -p "native/linux-$arch"
  cp "$work/out/linux-$arch/libflutter_engine.so" "native/linux-$arch/"
done
