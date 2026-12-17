#!/bin/sh
# The prebuilt libraries releases are made with (native/README.md), which the
# release workflow can't build. They're assets of this repo's `zmlbench`
# pre-release, each pinned by the .sha256 file beside it.
#
#   tool/native_libs.sh publish            uploads and pins the ones in native/
#                                          that aren't; commit the .sha256 files
#   tool/native_libs.sh fetch <platform>   downloads the pinned ones for macos,
#                                          linux-x64 or linux-arm64
#
# Pre-releases are invisible to the updater, which only reads the latest full
# release.
set -eu
cd "$(dirname "$0")/.."

libs() {
  case $1 in
    macos) echo native/libzmlbench.dylib ;;
    linux-x64 | linux-arm64)
      echo "native/$1/libzmlbench.so" "native/$1/libflutter_engine.so" ;;
    *) echo "No such platform: $1" >&2; exit 64 ;;
  esac
}

# asset <platform> <library> <sha>: e.g. libzmlbench-linux-x64-0123456789ab.so
asset() {
  name=$(basename "$2")
  [ "$1" = macos ] && on= || on=-$1
  echo "${name%.*}$on-$(echo "$3" | cut -c1-12).${name##*.}"
}

case ${1:-} in
  fetch)
    for lib in $(libs "${2:?which platform?}"); do
      sha=$(cat "$lib.sha256")
      gh release download zmlbench --clobber --output "$lib" \
        --pattern "$(asset "$2" "$lib" "$sha")"
      echo "$sha  $lib" | shasum -a 256 -c
    done
    ;;
  publish)
    if ! gh release view zmlbench >/dev/null 2>&1; then
      gh release create zmlbench --prerelease --title 'zmlbench (build input)' \
        --notes 'Prebuilt libraries release builds bundle. Not an app release.'
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    for platform in macos linux-x64 linux-arm64; do
      for lib in $(libs $platform); do
        [ -f "$lib" ] || continue
        sha=$(shasum -a 256 "$lib" | cut -d' ' -f1)
        [ "$sha" != "$(cat "$lib.sha256" 2>/dev/null)" ] || continue
        if file "$lib" | grep -q 'not stripped'; then
          echo "$lib has its debug info, paths included: strip it first" >&2
          exit 1
        fi
        asset=$(asset $platform "$lib" "$sha")
        cp "$lib" "$tmp/$asset"
        gh release upload zmlbench "$tmp/$asset" --clobber
        echo "$sha" >"$lib.sha256"
        echo "Uploaded $asset. Commit $lib.sha256."
      done
    done
    ;;
  *) sed -n '2,/^set/s/^# \{0,1\}//p' "$0" | sed '$d'; exit 64 ;;
esac
